-- @noindex
-- @description ChordTrack: Constants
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
