local BASE = debug.getinfo(1, "S").source:match([[^@?(.*[/\])[^/\]+$]])
package.path = package.path .. ";" .. BASE .. "../?.lua"
package.path = package.path .. ";" .. BASE .. "../../shared/?.lua"

local FakeReaper = require("test_lib/fake_reaper")
local Project = require("test_lib/project")
local lu = require("luaunit")

TestProject = {}

local MODULE = "ChordTrack/rcook_ChordTrack_Project"
local EXT_NAME = "rcook_ChordTrack"

function TestProject:setUp()
  self.had_reaper = rawget(_G, "reaper") ~= nil
  self.saved_reaper = rawget(_G, "reaper")
  Project.unloadPackages()
end

function TestProject:tearDown()
  if self.had_reaper then
    rawset(_G, "reaper", self.saved_reaper)
  else
    rawset(_G, "reaper", nil)
  end
end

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
      ["AlwaysPromptToOverwrite"] = "##false##"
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
    ["AlwaysPromptToOverwrite"] = "##false##"
  })
  lu.assertEquals(#state.deferred, 0)
end

function TestProject:testAcceptUnchangedDoesNotWrite()
  local state = makeReaper({ { clicks = { "OK" } } })

  require(MODULE)
  reaper._runDeferred(10)

  lu.assertNil(state.projects[1].ext_state[EXT_NAME])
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

os.exit(lu.LuaUnit.run())
