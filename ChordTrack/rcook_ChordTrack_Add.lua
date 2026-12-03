-- @noindex
-- @description ChordTrack: Add chords to chord track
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
local ProjectProps = require("lib/project_props")
local ReaperUtil = require("lib/reaper_util")
local Util = require("lib/util")

local appendEmptyItems = ReaperUtil.appendEmptyItems
local getTrackByName = ReaperUtil.getTrackByName
local split = Util.split

local TITLE = "Add Chords to Chord Track"

local function prompt()
  local props = ProjectProps.getProps() or Constants.DEFAULT_PROJECT_PROPS
  local is_ok, s = reaper.GetUserInputs(
    TITLE,
    2,
    "Chords,Chord track",
    string.format("%s,%s", Constants.DEFAULT_CHORDS, props.chord_track_name),
    0)
  if not is_ok then
    return nil
  end

  local values = split(s, ",")
  assert(#values == 2)
  return {
    chord_track_name = values[2],
    chords = split(values[1])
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
    reaper.InsertTrackAtIndex(0, true)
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
