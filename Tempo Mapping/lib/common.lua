-- @noindex
-- @description Tempo Mapping: Shared Functions
-- @author Richard Cook
-- @version 0.0

local SRC = debug.getinfo(1, "S").source
package.path = package.path .. ";" .. SRC:match([[^@?(.*[/\])[^/\]+$]]) .. "?.lua"
package.path = package.path .. ";" .. (SRC:match([[^@?(.*[/\])[^/\]+[/\][^/\]+$]]) or "") .. "shared/?.lua"

local Maths = require("lib/maths")

local Common = {}

local is_integer = Maths.is_integer
local is_number = Maths.is_number
local to_integer = Maths.to_integer

local EXIT_MARKER = "[EXIT]"
-- Returned by the xpcall handler for Common.exit. Not nil: Lua 5.5 replaces a nil error object with "<no error object>"
local EXIT_SENTINEL = {}
local SCRIPT_TITLE = nil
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
  local function on_terminated(e)
    local s = tostring(e)
    if s:sub(-#EXIT_MARKER) == EXIT_MARKER then
      return EXIT_SENTINEL
    else
      return e
    end
  end

  -- Dependency checks run inside xpcall so that Common.exit is handled like any other exit
  local function checked_main(ctx)
    if not reaper.APIExists("SNM_GetIntConfigVarEx") then
      Common.exit("Please install a recent version of SWS/S&M (https://www.sws-extension.org)")
    end

    if not reaper.APIExists("JS_Dialog_BrowseForSaveFile") then
      Common.exit("Please install a recent version of js_ReaScriptAPI (https://github.com/ReaTeam/Extensions/raw/master/index.xml)")
    end

    return main(ctx)
  end

  SCRIPT_TITLE = title

  local ctx = {
    project_id = 0,
    script_path = (({reaper.get_action_context()})[2]) or reaper.__SCRIPT_PATH,
    script_title = SCRIPT_TITLE
  }

  local status, result = xpcall(checked_main, on_terminated, ctx)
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

function Common.check_project_configured_for_tempo_mapping(project_id)
  assert(is_integer(project_id))

  local function is_midi_media_item(media_item)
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

  local function media_item_ignores_project_tempo(media_item)
    if not is_midi_media_item(media_item) then
      return true
    end

    local status, chunk = reaper.GetItemStateChunk(media_item, "", true)
    assert(status)
    -- Each MIDI source has a line such as "IGNTEMPO 1 120 4 4". Without one, assume the item follows project tempo
    local found = false
    for m in chunk:gmatch("IGNTEMPO (%S*)") do
      if m ~= "1" then
        return false
      end
      found = true
    end
    return found
  end

  local function all_media_items_ignore_project_tempo(proj)
    local media_item_count = reaper.CountMediaItems(proj)
    for i = 0, media_item_count - 1 do
      local media_item = reaper.GetMediaItem(proj, i)
      if not media_item_ignores_project_tempo(media_item) then
        return false
      end
    end
    return true
  end

  local INSTRUCTIONS = "Please run the \"Tempo Mapping: Set project and media item timebases\" action to configure your project and media items properly."

  if reaper.SNM_GetIntConfigVarEx(project_id, "itemtimelock", -100) ~= 0 then
    Common.exit("Timebase for items/envelopes/markers must be set to \"Time\". " .. INSTRUCTIONS)
  end

  if reaper.SNM_GetIntConfigVarEx(project_id, "tempoenvtimelock", -100) ~=0 then
    Common.exit("Timebase for tempo/time signature envelope must be set to \"Time\". " .. INSTRUCTIONS)
  end

  if not all_media_items_ignore_project_tempo(project_id) then
    Common.exit("One or more MIDI media items does not ignore project tempo. " .. INSTRUCTIONS)
  end
end

function Common.format_time(pos)
  return reaper.format_timestr_pos(pos, "", -1)
end

function Common.is_time_sig_num(value)
  return is_integer(value) and value >= 1
end

function Common.is_time_sig_denom(value)
  return is_integer(value) and VALID_TIME_SIG_DENOMS[value] ~= nil
end

function Common.to_time_sig_num(obj)
  local value = to_integer(obj)
  assert(Common.is_time_sig_num(value))
  return value
end

function Common.to_time_sig_denom(obj)
  local value = to_integer(obj)
  assert(Common.is_time_sig_denom(value))
  return value
end

function Common.get_user_inputs(inputs)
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

function Common.run_action_command(project_id, command_name)
  local command_id = reaper.NamedCommandLookup(command_name, 0, project_id)
  if command_id == 0 then
    Common.abort("NamedCommandLookup failed for command " .. command_name)
  end

  reaper.Main_OnCommandEx(command_id, 0, project_id)
end

function Common.parse_user_integer(s, label, validator)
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

function Common.delete_all_tempo_time_sig_markers(project_id)
  assert(is_integer(project_id))

  for i = reaper.CountTempoTimeSigMarkers(project_id) - 1, 0, -1 do
    local status, _, _, _, _, _, _, _ = reaper.GetTempoTimeSigMarker(project_id, i)
    assert(status)
    assert(reaper.DeleteTempoTimeSigMarker(project_id, i))
  end
end

function Common.get_tempo_time_sig_marker(project_id, time)
  assert(is_integer(project_id))
  assert(is_number(time))

  for i = 0, reaper.CountTempoTimeSigMarkers(project_id) - 1 do
    local status, marker_time, _, _, _, _, _, _ = reaper.GetTempoTimeSigMarker(project_id, i)
    assert(status)

    if marker_time == time then
      return { marker_id = i, is_fuzzy = false }
    end

    if Common.format_time(marker_time) == Common.format_time(time) then
      return { marker_id = i, is_fuzzy = true }
    end

  end
  return nil
end

function Common.create_measure_tempo_time_sig_marker(project_id, start_time, end_time, time_sig_num, time_sig_denom)
  assert(is_integer(project_id))
  assert(is_number(start_time))
  assert(is_number(end_time))
  assert(Common.is_time_sig_num(time_sig_num))
  assert(Common.is_time_sig_denom(time_sig_denom))
  assert(end_time > start_time)

  Common.check_project_configured_for_tempo_mapping(project_id)

  local len = end_time - start_time
  local tempo = 240.0 / len / (time_sig_denom / time_sig_num)

  local result = Common.get_tempo_time_sig_marker(project_id, start_time)
  if result ~= nil then
    if result.is_fuzzy then
      if not Common.confirm("There is a tempo/time signature marker nearby: continue?") then
        Common.exit()
      end
    end

    assert(reaper.DeleteTempoTimeSigMarker(project_id, result.marker_id))
  end

  assert(reaper.SetTempoTimeSigMarker(project_id, -1, start_time, -1, -1, tempo, time_sig_num, time_sig_denom, 0))
end

function Common.mark_measure_action(ctx, time_sig_num, time_sig_denom)
  assert(time_sig_num == nil or Common.is_time_sig_num(time_sig_num))
  assert(time_sig_denom == nil or Common.is_time_sig_denom(time_sig_denom))

  -- Only the filename suffix counts, e.g. "rcook_Tempo_Mapping_Mark_6_8.lua", not digits in directory names
  local time_sig_num_str, time_sig_denom_str = ctx.script_path:match("_(%d+)_(%d+)%.lua$")

  if time_sig_num == nil then
    time_sig_num = Common.to_time_sig_num(time_sig_num_str)
  end
  if time_sig_denom == nil then
    time_sig_denom = Common.to_time_sig_denom(time_sig_denom_str)
  end

  local start_time, end_time = reaper.GetSet_LoopTimeRange2(ctx.project_id, false, false, 0, 0, false)
  local len = end_time - start_time
  if len == 0 then
    Common.exit("Selected time range is empty")
  end

  Common.create_measure_tempo_time_sig_marker(
    ctx.project_id,
    start_time,
    end_time,
    time_sig_num,
    time_sig_denom)

  reaper.UpdateTimeline()
end

return Common
