-- @noindex
-- @description ChordTrack: Render chords in chord track as MIDI in MIDI track
-- @author Richard Cook
-- @version 0.0
-- @about
--  Lorem ipsum dolor sit amet, consectetur adipiscing elit. Nullam enim ante, condimentum in
--  maximus sed, pellentesque non est. Suspendisse sagittis justo eu tortor dignissim, non laoreet
--  lacus dictum. Aenean sodales ligula ante, id dapibus diam dapibus ac. Donec at dui consequat,
--  congue neque et, viverra ex. Integer eu massa quis sapien laoreet consequat ultrices quis
--  tortor. Fusce vel semper felis, at maximus mi. Nunc tellus elit, congue sed rhoncus vitae,
--  vestibulum vel sapien. Proin sapien est, commodo at commodo in, volutpat vitae leo. Maecenas
--  facilisis, quam sagittis pretium fringilla, mauris ex interdum dolor, sit amet ultrices dolor
--  odio vel tortor. Curabitur vestibulum lectus tincidunt felis fermentum malesuada. Aenean
--  commodo magna ac est fringilla, tempus ullamcorper eros mollis. Etiam sit amet mi arcu. Fusce
--  nec convallis metus. Nulla at tempus nisi, non varius mauris.

package.path = package.path .. ";" .. debug.getinfo(1, "S").source:match[[^@?(.*[\/])[^\/]-$]] .. "?.lua"
local Constants = require("lib/constants")
local Music = require("lib/music")
local ProjectProps = require("lib/project_props")
local ReaperUtil = require("lib/reaper_util")
local Util = require("lib/util")

local dump = Util.dump
local debugLog = Util.debugLog
local getTrackByName = ReaperUtil.getTrackByName
local split = Util.split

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

  local values = split(s, ",")
  assert(#values == 2)
  return {
    chord_track_name = values[1],
    midi_track_name = values[2],
    always_prompt_to_overwrite = true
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

local function renderReaperMain(track)
  debugLog("renderReaperMain")

  local props = ProjectProps.getProps() or promptForPropsImmediate()
  if not props then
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

  local midi_track = getTrackByName(props.midi_track_name)
  if not midi_track then
    reaper.InsertTrackAtIndex(1, true)
    midi_track = reaper.GetTrack(0, 1)
    reaper.GetSetMediaTrackInfo_String(midi_track, "P_NAME", props.midi_track_name, 1)
    --reaper.SetMediaTrackInfo_Value(midi_track, "B_TCPPIN", 1)
  end

  local midi_start_pos, midi_end_pos = getTrackExtent(chord_track)
  if not midi_start_pos then
    reaper.ShowMessageBox(
      string.format("Chord track \"%s\" contains no chords.", props.chord_track_name),
      TITLE,
      0)
    return
  end

  local midi_len = midi_end_pos - midi_start_pos

  local midi_item_count = reaper.CountTrackMediaItems(midi_track)
  if props.always_prompt_to_overwrite and midi_item_count > 0 then
    if reaper.ShowMessageBox(
        string.format("Replace existing %d item(s) on track \"%s\"?", midi_item_count, props.midi_track_name),
        TITLE,
        1) ~= 1 then
      return
    end
  end

  reaper.Undo_BeginBlock()

  ReaperUtil.clearTrackItems(midi_track)
  local item = assert(reaper.CreateNewMIDIItemInProj(midi_track, midi_start_pos, midi_end_pos, false))

  local take = assert(reaper.GetActiveTake(item))
  assert(reaper.TakeIsMIDI(take))

  if not reaper.GetSetMediaItemTakeInfo_String(take, "P_NAME", "ChordTrack Take", true) then
    debugLog("GetSetMediaItemTakeInfo_String failed")
  end

  local chord_item_count = reaper.CountTrackMediaItems(chord_track)
  for i = 0, chord_item_count - 1 do
    local item = assert(reaper.GetTrackMediaItem(chord_track, i))
    local start_pos = reaper.GetMediaItemInfo_Value(item, "D_POSITION")
    local item_len = reaper.GetMediaItemInfo_Value(item, "D_LENGTH")
    local is_ok, notes = reaper.GetSetMediaItemInfo_String(item, "P_NOTES", "", false)
    assert(is_ok and notes)
    local midi_notes = Music.parseChord(notes)
    if midi_notes then
      for _, midi_note in ipairs(midi_notes) do
        insertNote(take, start_pos, start_pos + item_len, midi_note)
      end
    else
      debugLog(string.format("invalid chord name %s", notes))
    end
  end

  reaper.MIDI_Sort(take)

  reaper.Undo_EndBlock("Render chords to MIDI track", -1)

  reaper.UpdateArrange()
  reaper.UpdateTimeline()
end

if reaper then
  renderReaperMain()
end
