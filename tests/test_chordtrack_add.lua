local SRC = debug.getinfo(1, "S").source
package.path = package.path .. ";" .. SRC:match([[^@?(.*[/\])[^/\]+$]]) .. "?.lua"
package.path = package.path .. ";" .. (SRC:match([[^@?(.*[/\])[^/\]+[/\][^/\]+$]]) or "") .. "shared/?.lua"

local FakeReaper = require("test_lib/fake_reaper")
local lu = require("luaunit")

TestChordTrackAdd = {}

function TestChordTrackAdd:setUp()
  self.had_reaper = rawget(_G, "reaper") ~= nil
  self.saved_reaper = rawget(_G, "reaper")
end

function TestChordTrackAdd:tearDown()
  if self.had_reaper then
    rawset(_G, "reaper", self.saved_reaper)
  else
    rawset(_G, "reaper", nil)
  end
end

function TestChordTrackAdd:testBasics()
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

  local module = require("../ChordTrack/rcook_ChordTrack_Add")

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
end

os.exit(lu.LuaUnit.run())
