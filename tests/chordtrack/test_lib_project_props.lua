local ROOT = debug.getinfo(1, "S").source:match("^@?(.*[/\\])") .. "../../"
package.path = ROOT .. "tests/?.lua;" .. ROOT .. "shared/?.lua;" .. ROOT .. "ChordTrack/?.lua;" .. package.path

local FakeReaper = require("test_lib.fake_reaper")
local ProjectProps = require("lib.project_props")
local ReaperTest = require("test_lib.reaper_test")
local lu = require("luaunit")

TestProjectProps = ReaperTest.class()

local EXT_NAME = "rcook_ChordTrack"

function TestProjectProps:testBasics()
  -- Do nothing: just check that module loads properly
  lu.assertNotIsNil(ProjectProps)
end

function TestProjectProps:testRoundTripPinTracks()
  for _, pin_tracks in ipairs({ true, false }) do
    reaper = FakeReaper.make()
    local props = {
      chord_track_name = "Chords",
      midi_track_name = "ChordMidi",
      always_prompt_to_overwrite = true,
      pin_tracks = pin_tracks
    }
    ProjectProps.setProps(props)
    lu.assertEquals(ProjectProps.getProps(), props)
  end
end

function TestProjectProps:testClearRemovesPinTracks()
  reaper = FakeReaper.make()
  ProjectProps.setProps({
    chord_track_name = "Chords",
    midi_track_name = "ChordMidi",
    always_prompt_to_overwrite = true,
    pin_tracks = false
  })
  ProjectProps.clearProps()
  lu.assertEquals(reaper._getState().projects[1].ext_state[EXT_NAME], {})
  lu.assertNil(ProjectProps.getProps())
end

-- Projects saved before the setting existed have no PinTracks key, and shouldn't lose their other settings
function TestProjectProps:testMissingPinTracksDefaultsToTrue()
  reaper = FakeReaper.make()
  reaper._getState().projects[1].ext_state = {
    [EXT_NAME] = {
      ["ChordTrackName"] = "Chords",
      ["MidiTrackName"] = "ChordMidi",
      ["AlwaysPromptToOverwrite"] = "##false##"
    }
  }
  lu.assertEquals(ProjectProps.getProps(), {
    chord_track_name = "Chords",
    midi_track_name = "ChordMidi",
    always_prompt_to_overwrite = false,
    pin_tracks = true
  })
end

os.exit(lu.LuaUnit.run())
