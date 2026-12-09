local ROOT = debug.getinfo(1, "S").source:match("^@?(.*[/\\])") .. "../../"
package.path = ROOT .. "tests/?.lua;" .. ROOT .. "shared/?.lua;" .. ROOT .. "ChordTrack/?.lua;" .. package.path

local FakeReaper = require("test_lib.fake_reaper")
local ReaperTest = require("test_lib.reaper_test")
local lu = require("luaunit")

TestAdd = ReaperTest.class({ unload_packages = true })

function TestAdd:testBasics()
  reaper = FakeReaper.make()
  local state = reaper._getState()
  state.projects = {
    {
      ext_state = {
        ["rcook_ChordTrack"] = {
          ["ChordTrackName"] = "CHORD_TRACK",
          ["MidiTrackName"] = "MIDI_TRACK",
          ["AlwaysPromptToOverwrite"] = "##false##"
        }
      },
      tracks = {}
    }
  }
  local user_input = {
    called = 0,
    responses = {"D Bm G A,OTHER_CHORD_TRACK"}
  }
  state.user_inputs = {
    ["Add Chords to Chord Track|2|Chords,Chord track|C Am F G,CHORD_TRACK"] = user_input
  }

  local module = require("rcook_ChordTrack_Add")

  lu.assertNotIsNil(module)
  lu.assertEquals(user_input.called, 1)
  lu.assertEquals(#state.projects, 1)
  local project = state.projects[1]
  lu.assertEquals(#project.tracks, 1)
  local track = project.tracks[1]
  lu.assertEquals(track.params["P_NAME"], "OTHER_CHORD_TRACK")
  lu.assertEquals(track.flags, 1)
  lu.assertEquals(#track.items, 4)
  local item
  item = track.items[1]
  lu.assertEquals(item.params["D_POSITION"], 0)
  lu.assertEquals(item.params["D_LENGTH"], 2.0)
  lu.assertEquals(item.params["P_NOTES"], "D")
  item = track.items[2]
  lu.assertEquals(item.params["D_POSITION"], 2.0)
  lu.assertEquals(item.params["D_LENGTH"], 2.0)
  lu.assertEquals(item.params["P_NOTES"], "Bm")
  item = track.items[3]
  lu.assertEquals(item.params["D_POSITION"], 4.0)
  lu.assertEquals(item.params["D_LENGTH"], 2.0)
  lu.assertEquals(item.params["P_NOTES"], "G")
  item = track.items[4]
  lu.assertEquals(item.params["D_POSITION"], 6.0)
  lu.assertEquals(item.params["D_LENGTH"], 2.0)
  lu.assertEquals(item.params["P_NOTES"], "A")
  FakeReaper.assertUndoBalanced(state)
  lu.assertEquals(#state.undo_blocks, 1)
end

function TestAdd:testCancel()
  reaper = FakeReaper.make()
  local state = reaper._getState()
  state.projects = { { tracks = {} } }
  local user_input = { called = 0, responses = { false } }
  state.user_inputs = {
    ["Add Chords to Chord Track|2|Chords,Chord track|C Am F G,Chords"] = user_input
  }

  require("rcook_ChordTrack_Add")

  lu.assertEquals(user_input.called, 1)
  lu.assertEquals(#state.projects[1].tracks, 0)
  lu.assertEquals(#state.undo_blocks, 0)
end

local ADD_KEY = "Add Chords to Chord Track|2|Chords,Chord track|C Am F G,Chords"

local function runAdd(response)
  reaper = FakeReaper.make()
  local state = reaper._getState()
  state.projects = { { tracks = {} } }
  state.user_inputs = { [ADD_KEY] = { called = 0, responses = { response } } }
  local ok, e = pcall(require, "rcook_ChordTrack_Add")
  lu.assertTrue(ok, tostring(e))
  lu.assertEquals(#state.error_messages, 0)
  FakeReaper.assertUndoBalanced(state)
  return state
end

-- ISS-008: an empty field used to fail assert(#values == 2)
function TestAdd:testEmptyTrackName()
  local state = runAdd("C Am,")
  lu.assertEquals(state.alert_messages, { "Please enter a chord track name.|Add Chords to Chord Track|0" })
  lu.assertEquals(#state.projects[1].tracks, 0)
end

function TestAdd:testBlankTrackName()
  local state = runAdd("C Am,   ")
  lu.assertEquals(state.alert_messages, { "Please enter a chord track name.|Add Chords to Chord Track|0" })
  lu.assertEquals(#state.projects[1].tracks, 0)
end

function TestAdd:testEmptyChords()
  local state = runAdd(",Chords")
  lu.assertEquals(state.alert_messages, { "Please enter one or more chords.|Add Chords to Chord Track|0" })
  lu.assertEquals(#state.projects[1].tracks, 0)
end

function TestAdd:testTrackNameIsTrimmed()
  local state = runAdd("C Am, My Chords ")
  lu.assertEquals(#state.alert_messages, 0)
  lu.assertEquals(state.projects[1].tracks[1].params["P_NAME"], "My Chords")
  lu.assertEquals(#state.projects[1].tracks[1].items, 2)
end

-- ISS-009: repeated spaces used to create empty chord items
function TestAdd:testRepeatedWhitespaceBetweenChords()
  local state = runAdd("  C  Am\tF   G ,Chords")
  lu.assertEquals(#state.alert_messages, 0)
  local items = state.projects[1].tracks[1].items
  lu.assertEquals(#items, 4)
  for i, name in ipairs({ "C", "Am", "F", "G" }) do
    lu.assertEquals(items[i].params["P_NOTES"], name)
    lu.assertEquals(items[i].params["D_POSITION"], (i - 1) * 2.0)
  end
end

local function savedProps(pin_value)
  return {
    ["rcook_ChordTrack"] = {
      ["ChordTrackName"] = "Chords",
      ["MidiTrackName"] = "ChordMidi",
      ["AlwaysPromptToOverwrite"] = "##false##",
      ["PinTracks"] = pin_value
    }
  }
end

local function runAddWithProps(ext_state, tracks)
  reaper = FakeReaper.make()
  local state = reaper._getState()
  state.projects = { { ext_state = ext_state, tracks = tracks or {} } }
  state.user_inputs = { [ADD_KEY] = { called = 0, responses = { "C Am,Chords" } } }
  require("rcook_ChordTrack_Add")
  FakeReaper.assertUndoBalanced(state)
  lu.assertEquals(#state.projects[1].tracks, 1)
  return state, state.projects[1].tracks[1]
end

function TestAdd:testPinTracksPinsNewChordTrack()
  local state, track = runAddWithProps(savedProps("##true##"))
  lu.assertEquals(track.params["B_TCPPIN"], 1)
  lu.assertEquals(state.adjust_windows_calls, { false })
end

function TestAdd:testNoPinTracksDoesNotPinNewChordTrack()
  local state, track = runAddWithProps(savedProps("##false##"))
  lu.assertNil(track.params["B_TCPPIN"])
  lu.assertEquals(state.adjust_windows_calls, { false })
end

function TestAdd:testMissingPinTracksPinsNewChordTrack()
  local _, track = runAddWithProps(savedProps(nil))
  lu.assertEquals(track.params["B_TCPPIN"], 1)
end

function TestAdd:testNoSettingsPinsNewChordTrack()
  local _, track = runAddWithProps({})
  lu.assertEquals(track.params["B_TCPPIN"], 1)
end

function TestAdd:testPinTracksDoesNotPinExistingChordTrack()
  local existing = { flags = 1, items = {}, params = { ["P_NAME"] = "Chords", ["B_TCPPIN"] = 0 } }
  local _, track = runAddWithProps(savedProps("##true##"), { existing })
  lu.assertIs(track, existing)
  lu.assertEquals(track.params["B_TCPPIN"], 0)
  lu.assertEquals(#track.items, 2)
end

os.exit(lu.LuaUnit.run())
