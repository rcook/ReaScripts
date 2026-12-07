local SRC = debug.getinfo(1, "S").source
package.path = package.path .. ";" .. SRC:match([[^@?(.*[/\])[^/\]+$]]) .. "?.lua"
package.path = package.path .. ";" .. (SRC:match([[^@?(.*[/\])[^/\]+[/\][^/\]+$]]) or "") .. "shared/?.lua"

local FakeReaper = require("test_lib/fake_reaper")
local lu = require("luaunit")

TestChordTrackDump = {}

function TestChordTrackDump:setUp()
  self.had_reaper = rawget(_G, "reaper") ~= nil
  self.saved_reaper = rawget(_G, "reaper")
end

function TestChordTrackDump:tearDown()
  if self.had_reaper then
    rawset(_G, "reaper", self.saved_reaper)
  else
    rawset(_G, "reaper", nil)
  end
end

function TestChordTrackDump:testBasics()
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

  local module = require("../ChordTrack/rcook_ChordTrack_Dump")

  lu.assertNotIsNil(module)
  local s = table.concat(state.console_messages, ", ")
  lu.assertStrContains(s, "CHORD_TRACK")
  lu.assertStrContains(s, "D")
  lu.assertStrContains(s, "Bm")
  lu.assertStrContains(s, "G")
  lu.assertStrContains(s, "A")
end

os.exit(lu.LuaUnit.run())
