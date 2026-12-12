-- @noindex
-- @description ChordTrack: Render chords in chord track to MIDI track
-- @author Richard Cook
-- @version 0.0

local DIR = debug.getinfo(1, "S").source:match("^@?(.*[/\\])")
package.path = DIR .. "?.lua;" .. DIR .. "../shared/?.lua;" .. package.path

local Constants = require("lib.constants")
local Music = require("lib.music")
local Prelude = require("lib.prelude")
local ProjectProps = require("lib.project_props")
local ReaperUtil = require("lib.reaper_util")
local StrUtil = require("lib.str_util")

local debugLog = Prelude.debugLog
local getTrackByName = ReaperUtil.getTrackByName
local trim = StrUtil.trim

local PROJECT = Constants.DEFAULT_PROJECT
local TITLE = "Render Chords to MIDI Track"

local function promptForPropsImmediate()
  local is_ok, s = reaper.GetUserInputs(
    TITLE,
    2,
    "Chord track,MIDI track",
    string.format("%s,%s", Constants.DEFAULT_PROJECT_PROPS.chord_track_name, Constants.DEFAULT_PROJECT_PROPS.midi_track_name),
    0)
  if not is_ok then
    return nil
  end

  -- GetUserInputs joins the fields with commas
  local chord_track_name, midi_track_name = s:match("^(.-),(.*)$")
  chord_track_name = trim(chord_track_name or "")
  midi_track_name = trim(midi_track_name or "")
  if chord_track_name == "" or midi_track_name == "" then
    reaper.ShowMessageBox("Please enter both a chord track name and a MIDI track name.", TITLE, 0)
    return nil
  end

  return {
    chord_track_name = chord_track_name,
    midi_track_name = midi_track_name,
    always_prompt_to_overwrite = true,
    pin_tracks = Constants.DEFAULT_PROJECT_PROPS.pin_tracks
  }
end

local function getTrackExtent(track)
  debugLog("getTrackExtent")

  local n = reaper.CountTrackMediaItems(track)
  local all_start_pos = nil
  local all_end_pos = nil
  for i = 0, n - 1 do
    local item = assert(reaper.GetTrackMediaItem(track, i))
    local start_pos = reaper.GetMediaItemInfo_Value(item, "D_POSITION")
    local len = reaper.GetMediaItemInfo_Value(item, "D_LENGTH")
    local end_pos = start_pos + len
    if not all_start_pos or start_pos < all_start_pos then
      all_start_pos = start_pos
    end
    if not all_end_pos or end_pos > all_end_pos then
      all_end_pos = end_pos
    end
  end
  return all_start_pos, all_end_pos
end

local function insertNote(take, start_pos, end_pos, midi_note)
  debugLog("insertNote")

  local start_ppq = reaper.MIDI_GetPPQPosFromProjTime(take, start_pos)
  local end_ppq = reaper.MIDI_GetPPQPosFromProjTime(take, end_pos)
  if not reaper.MIDI_InsertNote(
    take,             -- take
    false,            -- selected
    false,            -- muted
    start_ppq,        -- startppqpos
    end_ppq,          -- endppqpos
    0,                -- chan
    midi_note,        -- pitch
    100,              -- vel
    true)             -- noSortInOptional
  then
    debugLog("MIDI_InsertNote failed")
  end
end

-- Reads and parses every chord item up front, so that nothing can fail on bad input once the project is being changed.
-- Also returns the chord items whose names don't parse.
local function readChords(chord_track)
  local chords = {}
  local invalid_chords = {}
  local chord_item_count = reaper.CountTrackMediaItems(chord_track)
  for i = 0, chord_item_count - 1 do
    local chord_item = assert(reaper.GetTrackMediaItem(chord_track, i))
    local start_pos = reaper.GetMediaItemInfo_Value(chord_item, "D_POSITION")
    local item_len = reaper.GetMediaItemInfo_Value(chord_item, "D_LENGTH")
    local is_ok, notes = reaper.GetSetMediaItemInfo_String(chord_item, "P_NOTES", "", false)
    assert(is_ok and notes)
    local midi_notes = Music.parseChord(notes)
    if midi_notes then
      table.insert(chords, { start_pos = start_pos, end_pos = start_pos + item_len, midi_notes = midi_notes })
    else
      debugLog(string.format("invalid chord name %s", notes))
      table.insert(invalid_chords, { start_pos = start_pos, name = notes })
    end
  end
  return chords, invalid_chords
end

local MAX_INVALID_CHORDS_LISTED = 10

local function confirmInvalidChords(invalid_chords)
  if #invalid_chords == 0 then
    return true
  end

  local lines = {}
  for i = 1, math.min(#invalid_chords, MAX_INVALID_CHORDS_LISTED) do
    local chord = invalid_chords[i]
    table.insert(lines, string.format("\"%s\" at %s", chord.name, reaper.format_timestr_pos(chord.start_pos, "", -1)))
  end
  if #invalid_chords > MAX_INVALID_CHORDS_LISTED then
    table.insert(lines, string.format("... and %d more", #invalid_chords - MAX_INVALID_CHORDS_LISTED))
  end

  return reaper.ShowMessageBox(
    string.format(
      "%d chord item(s) have invalid chord names and will be skipped:\n\n%s\n\nRender anyway?",
      #invalid_chords,
      table.concat(lines, "\n")),
    TITLE,
    1) == 1
end

-- Inserts the MIDI track directly below the chord track
local function insertMidiTrack(chord_track, name, pin_tracks)
  local idx = assert(math.tointeger(reaper.GetMediaTrackInfo_Value(chord_track, "IP_TRACKNUMBER")))
  reaper.InsertTrackInProject(PROJECT, idx, 1)
  local midi_track = assert(reaper.GetTrack(PROJECT, idx))
  reaper.GetSetMediaTrackInfo_String(midi_track, "P_NAME", name, 1)
  if pin_tracks then
    reaper.SetMediaTrackInfo_Value(midi_track, "B_TCPPIN", 1)
  end
  return midi_track
end

local function render(chord_track, midi_track, midi_track_name, pin_tracks, midi_start_pos, midi_end_pos, chords)
  if not midi_track then
    midi_track = insertMidiTrack(chord_track, midi_track_name, pin_tracks)
  end

  -- Create the new item before deleting the old ones, so that a failure doesn't lose them
  local old_items = {}
  for i = 0, reaper.CountTrackMediaItems(midi_track) - 1 do
    table.insert(old_items, assert(reaper.GetTrackMediaItem(midi_track, i)))
  end

  local item = assert(
    reaper.CreateNewMIDIItemInProj(midi_track, midi_start_pos, midi_end_pos, false),
    "CreateNewMIDIItemInProj failed")
  local take = assert(reaper.GetActiveTake(item), "GetActiveTake failed")
  assert(reaper.TakeIsMIDI(take), "New take is not MIDI")

  for _, old_item in ipairs(old_items) do
    reaper.DeleteTrackMediaItem(midi_track, old_item)
  end

  if not reaper.GetSetMediaItemTakeInfo_String(take, "P_NAME", "ChordTrack Take", true) then
    debugLog("GetSetMediaItemTakeInfo_String failed")
  end

  for _, chord in ipairs(chords) do
    for _, midi_note in ipairs(chord.midi_notes) do
      insertNote(take, chord.start_pos, chord.end_pos, midi_note)
    end
  end

  reaper.MIDI_Sort(take)
end

local function renderReaperMain()
  debugLog("renderReaperMain")

  local props = ProjectProps.getProps() or promptForPropsImmediate()
  if not props then
    return
  end

  -- Otherwise the chord track is also found as the MIDI track, and its chord items are replaced
  if props.chord_track_name == props.midi_track_name then
    reaper.ShowMessageBox("The chord track and the MIDI track must have different names.", TITLE, 0)
    return
  end

  local chord_track = getTrackByName(props.chord_track_name)
  if not chord_track then
    reaper.ShowMessageBox(
      string.format("Chord track \"%s\" not found.", props.chord_track_name),
      TITLE,
      0)
    return
  end

  local midi_start_pos, midi_end_pos = getTrackExtent(chord_track)
  if not midi_start_pos then
    reaper.ShowMessageBox(
      string.format("Chord track \"%s\" contains no chords.", props.chord_track_name),
      TITLE,
      0)
    return
  end

  local chords, invalid_chords = readChords(chord_track)
  if not confirmInvalidChords(invalid_chords) then
    return
  end

  local midi_track = getTrackByName(props.midi_track_name)
  local midi_item_count = midi_track and reaper.CountTrackMediaItems(midi_track) or 0
  if props.always_prompt_to_overwrite and midi_item_count > 0 then
    if reaper.ShowMessageBox(
        string.format("Replace existing %d item(s) on track \"%s\"?", midi_item_count, props.midi_track_name),
        TITLE,
        1) ~= 1 then
      return
    end
  end

  -- Always close the undo block, even on failure, so that the user can undo any partial changes
  reaper.Undo_BeginBlock()
  local is_ok, e = pcall(render, chord_track, midi_track, props.midi_track_name, props.pin_tracks, midi_start_pos, midi_end_pos, chords)
  reaper.Undo_EndBlock("Render chords to MIDI track", -1)
  if not is_ok then
    error(e, 0)
  end

  -- Without this, REAPER doesn't relayout pinned tracks and items on them may not be drawn
  reaper.TrackList_AdjustWindows(false)
  reaper.UpdateArrange()
  reaper.UpdateTimeline()
end

if reaper then
  renderReaperMain()
end
