-- @noindex
-- @description ChordTrack: Constants
-- @author Richard Cook
-- @version 0.0

local SRC = debug.getinfo(1, "S").source
package.path = package.path .. ";" .. SRC:match([[^@?(.*[/\])[^/\]+$]]) .. "?.lua"
package.path = package.path .. ";" .. (SRC:match([[^@?(.*[/\])[^/\]+[/\][^/\]+$]]) or "") .. "shared/?.lua"

local Constants = {}

Constants.EXT_SCRIPT_NAME = "rcook_ChordTrack"
Constants.EXT_CHORD_TRACK_NAME = "ChordTrackName"
Constants.EXT_MIDI_TRACK_NAME = "MidiTrackName"
Constants.EXT_ALWAYS_PROMPT_TO_OVERWRITE = "AlwaysPromptToOverwrite"
Constants.FALSE_PROP_VALUE = "##false##"
Constants.TRUE_PROP_VALUE = "##true##"
Constants.DEBUG_MODE = false
Constants.DEFAULT_PROJECT = 0
Constants.DEFAULT_PROJECT_PROPS = {
  chord_track_name = "Chords",
  midi_track_name = "ChordMidi",
  always_prompt_to_overwrite = true
}
Constants.DEFAULT_CHORDS = "C Am F G"

return Constants
