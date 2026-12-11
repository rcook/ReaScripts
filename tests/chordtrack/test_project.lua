local ROOT = debug.getinfo(1, "S").source:match("^@?(.*[/\\])") .. "../../"
package.path = ROOT .. "tests/?.lua;" .. ROOT .. "shared/?.lua;" .. ROOT .. "ChordTrack/?.lua;" .. package.path

local FakeReaper = require("test_lib.fake_reaper")
local ReaperTest = require("test_lib.reaper_test")
local lu = require("luaunit")

TestProject = ReaperTest.class({ unload_packages = true })

local MODULE = "rcook_ChordTrack_Project"
local EXT_NAME = "rcook_ChordTrack"

local function makeReaper(frames, ext_state)
  reaper = FakeReaper.make({ reaimgui_installed = true, sws_installed = true })
  local state = reaper._getState()
  state.imgui.frames = frames
  state.projects[1].ext_state = ext_state or {}
  return state
end

local function savedProps()
  return {
    [EXT_NAME] = {
      ["ChordTrackName"] = "SavedChords",
      ["MidiTrackName"] = "SavedMidi",
      ["AlwaysPromptToOverwrite"] = "##false##",
      ["PinTracks"] = "##false##"
    }
  }
end

function TestProject:testOk()
  reaper = FakeReaper.make({ reaimgui_installed = true, sws_installed = true })
  local module = require(MODULE)
  lu.assertNotIsNil(module)
end

function TestProject:testReaImGuiNotInstalled()
  reaper = FakeReaper.make()
  local module = nil
  local ok, e = pcall(function()
    module = require(MODULE)
  end)
  lu.assertIsNil(module)
  lu.assertFalse(ok)
  lu.assertStrContains(tostring(e), "Missing dependency")
  lu.assertStrContains(tostring(e), "ReaImGui")
end

function TestProject:testEditAndAccept()
  local state = makeReaper({
    {},
    { inputs = { ["##chord-track-name"] = "MyChords", ["##always-prompt-to-overwrite"] = false } },
    { clicks = { "OK" } }
  })

  require(MODULE)
  reaper._runDeferred(10)

  lu.assertEquals(state.projects[1].ext_state[EXT_NAME], {
    ["ChordTrackName"] = "MyChords",
    ["MidiTrackName"] = "ChordMidi",
    ["AlwaysPromptToOverwrite"] = "##false##",
    ["PinTracks"] = "##true##"
  })
  lu.assertEquals(#state.deferred, 0)
end

-- ISS-026: OK on the defaults used to save nothing, so Render asked for the track names again
function TestProject:testAcceptDefaultsSavesThem()
  local state = makeReaper({
    { clicks = { "OK" } }
  })

  require(MODULE)
  reaper._runDeferred(10)

  lu.assertEquals(state.projects[1].ext_state[EXT_NAME], {
    ["ChordTrackName"] = "Chords",
    ["MidiTrackName"] = "ChordMidi",
    ["AlwaysPromptToOverwrite"] = "##true##",
    ["PinTracks"] = "##true##"
  })
end

function TestProject:testAcceptSavedPropsUnchanged()
  local state = makeReaper({
    { clicks = { "OK" } }
  }, savedProps())

  require(MODULE)
  reaper._runDeferred(10)

  lu.assertEquals(state.projects[1].ext_state, savedProps())
end

function TestProject:testUncheckPinTracks()
  local state = makeReaper({
    { inputs = { ["##pin-tracks"] = false } },
    { clicks = { "OK" } }
  })

  require(MODULE)
  reaper._runDeferred(10)

  lu.assertEquals(state.projects[1].ext_state[EXT_NAME]["PinTracks"], "##false##")
end

function TestProject:testCheckPinTracks()
  local state = makeReaper({
    { inputs = { ["##pin-tracks"] = true } },
    { clicks = { "OK" } }
  }, savedProps())

  require(MODULE)
  reaper._runDeferred(10)

  lu.assertEquals(state.projects[1].ext_state[EXT_NAME]["PinTracks"], "##true##")
  lu.assertEquals(state.projects[1].ext_state[EXT_NAME]["ChordTrackName"], "SavedChords")
end

-- Projects saved before the setting existed have no PinTracks key
function TestProject:testLegacyPropsWithoutPinTracks()
  local legacy = savedProps()
  legacy[EXT_NAME]["PinTracks"] = nil
  local state = makeReaper({
    { inputs = { ["##chord-track-name"] = "MyChords" } },
    { clicks = { "OK" } }
  }, legacy)

  require(MODULE)
  reaper._runDeferred(10)

  lu.assertEquals(state.projects[1].ext_state[EXT_NAME], {
    ["ChordTrackName"] = "MyChords",
    ["MidiTrackName"] = "SavedMidi",
    ["AlwaysPromptToOverwrite"] = "##false##",
    ["PinTracks"] = "##true##"
  })
end

function TestProject:testClear()
  local state = makeReaper({ { clicks = { "Clear" } } }, savedProps())

  require(MODULE)
  reaper._runDeferred(10)

  lu.assertEquals(state.projects[1].ext_state[EXT_NAME], {})
end

function TestProject:testCloseWindowCancels()
  local state = makeReaper({
    { inputs = { ["##chord-track-name"] = "Ignored" } },
    { close = true }
  }, savedProps())

  require(MODULE)
  reaper._runDeferred(10)

  lu.assertEquals(state.projects[1].ext_state, savedProps())
end

-- ISS-015: ImGui_End used to be called even when ImGui_Begin returned false (collapsed window),
-- which ReaImGui >= 0.9 rejects
function TestProject:testCollapsedWindow()
  local state = makeReaper({
    { collapsed = true },
    { inputs = { ["##chord-track-name"] = "MyChords" } },
    { collapsed = true },
    { clicks = { "OK" } }
  })

  local ok, e = pcall(function()
    require(MODULE)
    reaper._runDeferred(10)
  end)

  lu.assertTrue(ok, tostring(e))
  lu.assertEquals(state.projects[1].ext_state[EXT_NAME]["ChordTrackName"], "MyChords")
  lu.assertEquals(#state.deferred, 0)
end

-- ISS-027: an empty name used to be saved, which deletes its key, so getProps() then discarded all the settings
local EMPTY_NAME_MESSAGE = "Please enter both a chord track name and a MIDI track name."

local function shownTexts(state)
  local shown = {}
  for _, text in ipairs(state.imgui.texts) do shown[text] = true end
  return shown
end

function TestProject:testEmptyChordTrackNameIsRejected()
  local state = makeReaper({
    { inputs = { ["##chord-track-name"] = "" } },
    { clicks = { "OK" } },
    { close = true }
  }, savedProps())

  require(MODULE)
  reaper._runDeferred(10)

  lu.assertEquals(state.projects[1].ext_state, savedProps())
  lu.assertTrue(shownTexts(state)[EMPTY_NAME_MESSAGE])
end

function TestProject:testBlankMidiTrackNameIsRejected()
  local state = makeReaper({
    { inputs = { ["##midi-track-name"] = "   " } },
    { clicks = { "OK" } },
    { close = true }
  }, savedProps())

  require(MODULE)
  reaper._runDeferred(10)

  lu.assertEquals(state.projects[1].ext_state, savedProps())
  lu.assertTrue(shownTexts(state)[EMPTY_NAME_MESSAGE])
end

function TestProject:testEmptyNameCanBeCorrected()
  local state = makeReaper({
    { inputs = { ["##chord-track-name"] = "" } },
    { clicks = { "OK" } },
    { inputs = { ["##chord-track-name"] = " Fixed " } },
    { clicks = { "OK" } }
  }, savedProps())

  require(MODULE)
  reaper._runDeferred(10)

  lu.assertEquals(state.projects[1].ext_state[EXT_NAME], {
    ["ChordTrackName"] = "Fixed",
    ["MidiTrackName"] = "SavedMidi",
    ["AlwaysPromptToOverwrite"] = "##false##",
    ["PinTracks"] = "##false##"
  })
  lu.assertEquals(#state.deferred, 0)
end

-- ISS-024: Render deletes the chord items when the chord track and MIDI track have the same name
function TestProject:testSameTrackNamesAreRejected()
  local state = makeReaper({
    { inputs = { ["##midi-track-name"] = " SavedChords " } },
    { clicks = { "OK" } },
    { close = true }
  }, savedProps())

  require(MODULE)
  reaper._runDeferred(10)

  lu.assertEquals(state.projects[1].ext_state, savedProps())
  lu.assertTrue(shownTexts(state)["The chord track and the MIDI track must have different names."])
end

os.exit(lu.LuaUnit.run())
