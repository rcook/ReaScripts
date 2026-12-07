local SRC = debug.getinfo(1, "S").source
package.path = package.path .. ";" .. SRC:match([[^@?(.*[/\])[^/\]+$]]) .. "?.lua"
package.path = package.path .. ";" .. (SRC:match([[^@?(.*[/\])[^/\]+[/\][^/\]+$]]) or "") .. "shared/?.lua"

local FakeReaper = require("test_lib/fake_reaper")
local lu = require("luaunit")

TestChordTrackRender = {}

function TestChordTrackRender:setUp()
  self.had_reaper = rawget(_G, "reaper") ~= nil
  self.saved_reaper = rawget(_G, "reaper")
end

function TestChordTrackRender:tearDown()
  if self.had_reaper then
    rawset(_G, "reaper", self.saved_reaper)
  else
    rawset(_G, "reaper", nil)
  end
end

function TestChordTrackRender:testBasics()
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
      tracks = {
        {
          ["flags"] = 1,
          ["items"] = {
            { ["params"] = { ["D_LENGTH"] = 2.0, ["D_POSITION"] = 0, ["P_NOTES"] = "D" } },
            { ["params"] = { ["D_LENGTH"] = 2.0, ["D_POSITION"] = 2.0, ["P_NOTES"] = "Bm" } },
            { ["params"] = { ["D_LENGTH"] = 2.0, ["D_POSITION"] = 4.0, ["P_NOTES"] = "G" } },
            { ["params"] = { ["D_LENGTH"] = 2.0, ["D_POSITION"] = 6.0, ["P_NOTES"] = "A" } }
          },
          ["params"] = {
            ["P_NAME"] = "CHORD_TRACK"
          }
        }
      }
    }
  }

  local module = require("../ChordTrack/rcook_ChordTrack_Render")

  lu.assertNotIsNil(module)
  lu.assertEquals(#state.projects[1].tracks, 2)
  local midi_track = state.projects[1].tracks[2]
  lu.assertEquals(midi_track.flags, 1)
  lu.assertEquals(midi_track.params["P_NAME"], "MIDI_TRACK")
  lu.assertEquals(#midi_track.items, 1)
  local item = midi_track.items[1]
  lu.assertEquals(item.type, "midi")
  lu.assertEquals(item.starttime, 0)
  lu.assertEquals(item.endtime, 8.0)
  local take = item.active_take
  lu.assertEquals(take.params["P_NAME"], "ChordTrack Take")
  lu.assertEquals(take.type, "midi")
  local notes = take.notes
  lu.assertEquals(#notes, 12)
  lu.assertEquals(notes[1].pitch, 62)
  lu.assertEquals(notes[1].startppqpos, 0)
  lu.assertEquals(notes[1].endppqpos, 3840.0)
  lu.assertEquals(notes[2].pitch, 66)
  lu.assertEquals(notes[2].startppqpos, 0)
  lu.assertEquals(notes[2].endppqpos, 3840.0)
  lu.assertEquals(notes[3].pitch, 69)
  lu.assertEquals(notes[3].startppqpos, 0)
  lu.assertEquals(notes[3].endppqpos, 3840.0)
  lu.assertEquals(notes[4].pitch, 71)
  lu.assertEquals(notes[4].startppqpos, 3840.0)
  lu.assertEquals(notes[4].endppqpos, 7680.0)
  lu.assertEquals(notes[5].pitch, 74)
  lu.assertEquals(notes[5].startppqpos, 3840.0)
  lu.assertEquals(notes[5].endppqpos, 7680.0)
  lu.assertEquals(notes[6].pitch, 78)
  lu.assertEquals(notes[6].startppqpos, 3840.0)
  lu.assertEquals(notes[6].endppqpos, 7680.0)
  lu.assertEquals(notes[7].pitch, 67)
  lu.assertEquals(notes[7].startppqpos, 7680.0)
  lu.assertEquals(notes[7].endppqpos, 11520.0)
  lu.assertEquals(notes[8].pitch, 71)
  lu.assertEquals(notes[8].startppqpos, 7680.0)
  lu.assertEquals(notes[8].endppqpos, 11520.0)
  lu.assertEquals(notes[9].pitch, 74)
  lu.assertEquals(notes[9].startppqpos, 7680.0)
  lu.assertEquals(notes[9].endppqpos, 11520.0)
  lu.assertEquals(notes[10].pitch, 69)
  lu.assertEquals(notes[10].startppqpos, 11520.0)
  lu.assertEquals(notes[10].endppqpos, 15360.0)
  lu.assertEquals(notes[11].pitch, 73)
  lu.assertEquals(notes[11].startppqpos, 11520.0)
  lu.assertEquals(notes[11].endppqpos, 15360.0)
  lu.assertEquals(notes[12].pitch, 76)
  lu.assertEquals(notes[12].startppqpos, 11520.0)
  lu.assertEquals(notes[12].endppqpos, 15360.0)
end

os.exit(lu.LuaUnit.run())
