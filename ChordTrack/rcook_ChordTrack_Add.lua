-- @noindex
-- @description ChordTrack: Add chords to chord track
-- @author Richard Cook
-- @version 0.0

local SRC = debug.getinfo(1, "S").source
package.path = package.path .. ";" .. SRC:match([[^@?(.*[/\])[^/\]+$]]) .. "?.lua"
package.path = package.path .. ";" .. (SRC:match([[^@?(.*[/\])[^/\]+[/\][^/\]+$]]) or "") .. "shared/?.lua"

local Constants = require("lib/constants")
local ProjectProps = require("lib/project_props")
local ReaperUtil = require("lib/reaper_util")
local StrUtil = require("lib/str_util")

local appendEmptyItems = ReaperUtil.appendEmptyItems
local getTrackByName = ReaperUtil.getTrackByName
local trim = StrUtil.trim

local TITLE = "Add Chords to Chord Track"

local function prompt()
  local props = ProjectProps.getProps() or Constants.DEFAULT_PROJECT_PROPS
  local is_ok, s = reaper.GetUserInputs(
    TITLE,
    2,
    "Chords,Chord track",
    string.format("%s,%s", Constants.DEFAULT_CHORDS, props.chord_track_name))
  if not is_ok then
    return nil
  end

  -- GetUserInputs joins the fields with commas; the track name is the last field
  local chords_str, track_name = s:match("^(.*),(.-)$")
  chords_str = trim(chords_str or "")
  track_name = trim(track_name or "")
  if track_name == "" then
    reaper.ShowMessageBox("Please enter a chord track name.", TITLE, 0)
    return nil
  end
  if chords_str == "" then
    reaper.ShowMessageBox("Please enter one or more chords.", TITLE, 0)
    return nil
  end

  -- Chords are separated by any run of whitespace
  local chords = {}
  for chord in chords_str:gmatch("%S+") do
    table.insert(chords, chord)
  end

  return {
    chord_track_name = track_name,
    chords = chords
  }
end

local function addReaperMain()
  local props = prompt()
  if not props then
    return
  end

  reaper.Undo_BeginBlock()

  local chord_track = getTrackByName(props.chord_track_name)
  if not chord_track then
    reaper.InsertTrackInProject(Constants.DEFAULT_PROJECT, 0, 1)
    chord_track = reaper.GetTrack(0, 0)
    reaper.GetSetMediaTrackInfo_String(chord_track, "P_NAME", props.chord_track_name, 1)
    --reaper.SetMediaTrackInfo_Value(chord_track, "B_TCPPIN", 1)
  end

  appendEmptyItems(chord_track, props.chords)

  reaper.Undo_EndBlock("Add chords to chord track", -1)

  reaper.UpdateArrange()
  reaper.UpdateTimeline()
end

if reaper then
  addReaperMain()
end
