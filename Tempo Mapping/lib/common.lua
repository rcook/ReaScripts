-- @noindex
-- @description Tempo Mapping: Shared Functions
-- @author Richard Cook
-- @version 0.0

local Maths = require("lib.maths")

local Common = {}

local isInteger = Maths.isInteger
local isNumber = Maths.isNumber
local toInteger = Maths.toInteger

local EXIT_MARKER = "[EXIT]"
-- Returned by the xpcall handler for Common.exit. Not nil: Lua 5.5 replaces a nil error object with "<no error object>"
local EXIT_SENTINEL = {}
local SCRIPT_TITLE = nil
-- SWS actions that convert the selected MIDI items, preserving the time position of their events
local IGNORE_TEMPO_COMMAND = "_BR_MIDI_PROJ_TEMPO_ENB_TIME"
local FOLLOW_TEMPO_COMMAND = "_BR_MIDI_PROJ_TEMPO_DIS"
-- Timebase for items/envelopes/markers, and for the tempo/time signature envelope: 0 = time
local TIMEBASE_CONFIG_VARS = { "itemtimelock", "tempoenvtimelock" }
local CONFIG_VAR_ERROR = -100
local VALID_TIME_SIG_DENOMS = {
  [1] = true,
  [2] = true,
  [4] = true,
  [8] = true,
  [16] = true,
  [32] = true,
  [64] = true
}

function Common.run(title, main)
  local function onTerminated(e)
    local s = tostring(e)
    if s:sub(-#EXIT_MARKER) == EXIT_MARKER then
      return EXIT_SENTINEL
    else
      return e
    end
  end

  -- Dependency checks run inside xpcall so that Common.exit is handled like any other exit
  local function checkedMain(ctx)
    if not reaper.APIExists("SNM_GetIntConfigVarEx") then
      Common.exit("Please install a recent version of SWS/S&M (https://www.sws-extension.org)")
    end

    return main(ctx)
  end

  SCRIPT_TITLE = title

  local ctx = {
    project_id = 0,
    script_path = ({reaper.get_action_context()})[2],
    script_title = SCRIPT_TITLE
  }

  local status, result = xpcall(checkedMain, onTerminated, ctx)
  if status then
    return result
  end
  if result ~= EXIT_SENTINEL then
    local s = tostring(result)
    Common.trace("[ERROR] " .. s)
    reaper.ReaScriptError("!" .. s)
  end
end

function Common.message(obj)
  reaper.ShowMessageBox(tostring(obj), SCRIPT_TITLE, 0)
end

function Common.trace(obj)
  reaper.ShowConsoleMsg("[" .. tostring(reaper.time_precise()) .. "] " .. tostring(obj) .. "\n")
end

function Common.exit(obj)
  if obj == nil then
    error(EXIT_MARKER)
  else
    local s = tostring(obj)
    Common.message(s)
    error(s .. EXIT_MARKER)
  end
end

function Common.abort(obj)
  error(tostring(obj))
end

-- C_BEATATTACHMODE: -1 = project default, 0 = time, 1 = beats (position, length, rate), 2 = beats (position only)
function Common.mediaItemTimebaseIsTime(media_item)
  local mode = reaper.GetMediaItemInfo_Value(media_item, "C_BEATATTACHMODE")
  return mode == -1 or mode == 0
end

local function isMidiMediaItem(media_item)
  local take_count = reaper.CountTakes(media_item)
  for i = 0, take_count - 1 do
    -- reaper.GetMediaItemTake will return nil if take is empty
    local take = reaper.GetMediaItemTake(media_item, i)
    if take ~= nil and reaper.TakeIsMIDI(take) then
      return true
    end
  end
  return false
end

-- True if the item has MIDI whose events move when the project tempo changes
function Common.midiItemFollowsProjectTempo(media_item)
  if not isMidiMediaItem(media_item) then
    return false
  end

  local status, chunk = reaper.GetItemStateChunk(media_item, "", true)
  assert(status)
  -- Each MIDI source has a line such as "IGNTEMPO 1 120 4 4". Without one, assume the item follows project tempo
  local found = false
  for m in chunk:gmatch("IGNTEMPO (%S*)") do
    if m ~= "1" then
      return true
    end
    found = true
  end
  return not found
end

local function setConfigVar(project_id, name, value)
  if not reaper.SNM_SetIntConfigVarEx(project_id, name, value) then
    Common.abort("SNM_SetIntConfigVarEx failed")
  end
end

local function selectOnly(project_id, media_items)
  reaper.SelectAllMediaItems(project_id, false)
  for _, media_item in ipairs(media_items) do
    reaper.SetMediaItemSelected(media_item, true)
  end
end

-- Runs fn with the project, its media items and the tempo envelope temporarily in Time timebase, and with MIDI
-- that extends past from_time temporarily ignoring project tempo, so that tempo changes at or after from_time
-- move nothing. Restores the previous timebases, MIDI tempo handling and item selection afterwards, even if fn fails
function Common.withTimeTimebases(project_id, from_time, fn)
  assert(isInteger(project_id))
  assert(isNumber(from_time))
  assert(type(fn) == "function")

  local config = {}
  for _, name in ipairs(TIMEBASE_CONFIG_VARS) do
    local value = reaper.SNM_GetIntConfigVarEx(project_id, name, CONFIG_VAR_ERROR)
    if value == CONFIG_VAR_ERROR then
      Common.abort("SNM_GetIntConfigVarEx failed for " .. name)
    end
    config[name] = value
  end

  local media_items = {}
  local selected = {}
  local beats_items = {}
  local midi_items = {}
  for i = 0, reaper.CountMediaItems(project_id) - 1 do
    local media_item = reaper.GetMediaItem(project_id, i)
    table.insert(media_items, media_item)
    selected[media_item] = reaper.IsMediaItemSelected(media_item)
    if not Common.mediaItemTimebaseIsTime(media_item) then
      table.insert(beats_items, {
        media_item = media_item,
        mode = reaper.GetMediaItemInfo_Value(media_item, "C_BEATATTACHMODE")
      })
    end
    local end_time = reaper.GetMediaItemInfo_Value(media_item, "D_POSITION")
      + reaper.GetMediaItemInfo_Value(media_item, "D_LENGTH")
    if end_time > from_time and Common.midiItemFollowsProjectTempo(media_item) then
      table.insert(midi_items, media_item)
    end
  end

  local midi_converted = false

  local function apply()
    for _, name in ipairs(TIMEBASE_CONFIG_VARS) do
      setConfigVar(project_id, name, 0)
    end
    for _, b in ipairs(beats_items) do
      reaper.SetMediaItemInfo_Value(b.media_item, "C_BEATATTACHMODE", 0)
    end
    if #midi_items > 0 then
      selectOnly(project_id, midi_items)
      Common.runActionCommand(project_id, IGNORE_TEMPO_COMMAND)
      midi_converted = true
    end
    return fn()
  end

  -- Reverse order of apply: convert MIDI back while its items are still in Time timebase
  local function restore()
    if midi_converted then
      selectOnly(project_id, midi_items)
      Common.runActionCommand(project_id, FOLLOW_TEMPO_COMMAND)
    end
    for _, b in ipairs(beats_items) do
      reaper.SetMediaItemInfo_Value(b.media_item, "C_BEATATTACHMODE", b.mode)
    end
    for _, name in ipairs(TIMEBASE_CONFIG_VARS) do
      setConfigVar(project_id, name, config[name])
    end
    for _, media_item in ipairs(media_items) do
      reaper.SetMediaItemSelected(media_item, selected[media_item])
    end
  end

  reaper.PreventUIRefresh(1)
  local is_ok, result = pcall(apply)
  local is_restored, restore_e = pcall(restore)
  reaper.PreventUIRefresh(-1)
  if not is_ok then
    error(result, 0)
  end
  if not is_restored then
    error(restore_e, 0)
  end
  return result
end

-- Always closes the undo block, even on failure, so that the user can undo any partial changes
function Common.withUndoBlock(description, fn)
  reaper.Undo_BeginBlock()
  local is_ok, result = pcall(fn)
  reaper.Undo_EndBlock(description, -1)
  if not is_ok then
    error(result, 0)
  end
  return result
end

function Common.formatTime(pos)
  return reaper.format_timestr_pos(pos, "", -1)
end

function Common.isTimeSigNum(value)
  return isInteger(value) and value >= 1
end

function Common.isTimeSigDenom(value)
  return isInteger(value) and VALID_TIME_SIG_DENOMS[value] ~= nil
end

function Common.toTimeSigNum(obj)
  local value = toInteger(obj)
  assert(Common.isTimeSigNum(value))
  return value
end

function Common.toTimeSigDenom(obj)
  local value = toInteger(obj)
  assert(Common.isTimeSigDenom(value))
  return value
end

function Common.getUserInputs(inputs)
  local captions_csv = ""
  local values_csv = ""
  local results_regex = "^"
  for i, p in ipairs(inputs) do
    if i > 1 then
      captions_csv = captions_csv .. ","
      values_csv = values_csv .. ","
      results_regex = results_regex .. ","
    end
    captions_csv = captions_csv .. p[1]
    values_csv = values_csv .. p[2]
    results_regex = results_regex .. "([^,]*)"
  end
  results_regex = results_regex .. "$"

  local status, results_csv = reaper.GetUserInputs(SCRIPT_TITLE, #inputs, captions_csv, values_csv)
  if status then
    -- GetUserInputs joins the fields with commas, so a comma typed into a field adds an extra field
    local results = { results_csv:match(results_regex) }
    if #results ~= #inputs then
      Common.exit("Values must not contain commas")
    end
    return true, table.unpack(results)
  else
    return false, nil
  end
end

function Common.runActionCommand(project_id, command_name)
  local command_id = reaper.NamedCommandLookup(command_name, 0, project_id)
  if command_id == 0 then
    Common.abort("NamedCommandLookup failed for command " .. command_name)
  end

  reaper.Main_OnCommandEx(command_id, 0, project_id)
end

function Common.parseUserInteger(s, label, validator)
  label = label or "Value"

  if s == "" then
    Common.exit(label .. " must not be empty")
  end

  local value = math.tointeger(s)
  if value == nil then
    Common.exit(label .. " \"" .. s .. "\" must be an integer")
  end

  if validator == nil then
    return value
  end

  if validator(value) then
    return value
  end

  Common.exit(label .. " \"" .. s .. "\" is not valid")
end

function Common.confirm(s)
  return reaper.ShowMessageBox(s, SCRIPT_TITLE, 1) == 1
end

function Common.deleteTempoTimeSigMarkers(project_id)
  assert(isInteger(project_id))

  for i = reaper.CountTempoTimeSigMarkers(project_id) - 1, 0, -1 do
    local status, _, _, _, _, _, _, _ = reaper.GetTempoTimeSigMarker(project_id, i)
    assert(status)
    assert(reaper.DeleteTempoTimeSigMarker(project_id, i))
  end
end

function Common.getTempoTimeSigMarker(project_id, time)
  assert(isInteger(project_id))
  assert(isNumber(time))

  for i = 0, reaper.CountTempoTimeSigMarkers(project_id) - 1 do
    local status, marker_time, _, _, _, _, _, _ = reaper.GetTempoTimeSigMarker(project_id, i)
    assert(status)

    if marker_time == time then
      return { marker_id = i, is_fuzzy = false }
    end

    if Common.formatTime(marker_time) == Common.formatTime(time) then
      return { marker_id = i, is_fuzzy = true }
    end

  end
  return nil
end

function Common.createMeasureTempoTimeSigMarker(project_id, start_time, end_time, time_sig_num, time_sig_denom)
  assert(isInteger(project_id))
  assert(isNumber(start_time))
  assert(isNumber(end_time))
  assert(Common.isTimeSigNum(time_sig_num))
  assert(Common.isTimeSigDenom(time_sig_denom))
  assert(end_time > start_time)

  local len = end_time - start_time
  local tempo = 240.0 / len / (time_sig_denom / time_sig_num)

  -- Ask before changing anything, so that cancelling leaves the project untouched
  local existing = Common.getTempoTimeSigMarker(project_id, start_time)
  if existing ~= nil and existing.is_fuzzy then
    if not Common.confirm("There is a tempo/time signature marker nearby: continue?") then
      Common.exit()
    end
  end

  local description = string.format("Mark measure %d/%d", time_sig_num, time_sig_denom)
  Common.withUndoBlock(description, function()
    Common.withTimeTimebases(project_id, start_time, function()
      if existing ~= nil then
        assert(reaper.DeleteTempoTimeSigMarker(project_id, existing.marker_id))
      end
      assert(reaper.SetTempoTimeSigMarker(project_id, -1, start_time, -1, -1, tempo, time_sig_num, time_sig_denom, 0))
    end)
  end)
end

function Common.markMeasureAction(ctx, time_sig_num, time_sig_denom)
  assert(time_sig_num == nil or Common.isTimeSigNum(time_sig_num))
  assert(time_sig_denom == nil or Common.isTimeSigDenom(time_sig_denom))

  -- Only the filename suffix counts, e.g. "rcook_Tempo_Mapping_Mark_6_8.lua", not digits in directory names
  local time_sig_num_str, time_sig_denom_str = ctx.script_path:match("_(%d+)_(%d+)%.lua$")

  if time_sig_num == nil then
    time_sig_num = Common.toTimeSigNum(time_sig_num_str)
  end
  if time_sig_denom == nil then
    time_sig_denom = Common.toTimeSigDenom(time_sig_denom_str)
  end

  local start_time, end_time = reaper.GetSet_LoopTimeRange2(ctx.project_id, false, false, 0, 0, false)
  local len = end_time - start_time
  if len == 0 then
    Common.exit("Selected time range is empty")
  end

  Common.createMeasureTempoTimeSigMarker(
    ctx.project_id,
    start_time,
    end_time,
    time_sig_num,
    time_sig_denom)

  reaper.UpdateTimeline()
end

return Common
