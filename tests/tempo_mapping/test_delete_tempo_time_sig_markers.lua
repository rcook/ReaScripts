local BASE = debug.getinfo(1, "S").source:match([[^@?(.*[/\])[^/\]+$]])
package.path = package.path .. ";" .. BASE .. "../?.lua"
package.path = package.path .. ";" .. BASE .. "../../shared/?.lua"

local FakeReaper = require("test_lib/fake_reaper")
local Project = require("test_lib/project")
local lu = require("luaunit")

TestDeleteTempoTimeSigMarkers = {}

function TestDeleteTempoTimeSigMarkers:setUp()
  self.had_reaper = rawget(_G, "reaper") ~= nil
  self.saved_reaper = rawget(_G, "reaper")
  Project.unloadPackages()
end

function TestDeleteTempoTimeSigMarkers:tearDown()
  if self.had_reaper then
    rawset(_G, "reaper", self.saved_reaper)
  else
    rawset(_G, "reaper", nil)
  end
end

function TestDeleteTempoTimeSigMarkers:testOk()
  reaper = FakeReaper.make({ sws_installed = true, js_reascript_api_installed = true })
  local module = require("../Tempo Mapping/rcook_Tempo_Mapping_Delete_Tempo_Time_Sig_Markers")
  lu.assertNotIsNil(module)

  local state = reaper._getState()
  lu.assertEquals(#state.alert_messages, 1)
  lu.assertEquals(state.alert_messages[1], "All project tempo and time signature markers successfully deleted|Delete All Project Tempo and Time Signature Markers|0")
  lu.assertEquals(#state.console_messages, 0)
  lu.assertEquals(#state.error_messages, 0)
end

function TestDeleteTempoTimeSigMarkers:testDeletesAllMarkers()
  reaper = FakeReaper.make({ sws_installed = true, js_reascript_api_installed = true })
  local state = reaper._getState()
  for _, t in ipairs({ 0.0, 4.0, 8.0 }) do
    assert(reaper.SetTempoTimeSigMarker(0, -1, t, -1, -1, 120, 4, 4, false))
  end
  lu.assertEquals(reaper.CountTempoTimeSigMarkers(0), 3)

  require("../Tempo Mapping/rcook_Tempo_Mapping_Delete_Tempo_Time_Sig_Markers")

  lu.assertEquals(reaper.CountTempoTimeSigMarkers(0), 0)
  lu.assertEquals(#state.alert_messages, 1)
  lu.assertEquals(#state.error_messages, 0)
end

local MODULE = "../Tempo Mapping/rcook_Tempo_Mapping_Delete_Tempo_Time_Sig_Markers"
local TITLE = "Delete All Project Tempo and Time Signature Markers"

-- ISS-007: a missing extension used to raise a second "[EXIT]" script error after the message
local function assertCleanDependencyExit(opts, message)
  reaper = FakeReaper.make(opts)
  assert(reaper.SetTempoTimeSigMarker(0, -1, 0.0, -1, -1, 120, 4, 4, false))
  local module = nil
  local ok, e = pcall(function() module = require(MODULE) end)
  lu.assertTrue(ok, tostring(e))
  lu.assertNotIsNil(module)
  local state = reaper._getState()
  lu.assertEquals(state.alert_messages, { message .. "|" .. TITLE .. "|0" })
  lu.assertEquals(#state.console_messages, 0)
  lu.assertEquals(#state.error_messages, 0)
  -- The action itself must not run
  lu.assertEquals(reaper.CountTempoTimeSigMarkers(0), 1)
end

function TestDeleteTempoTimeSigMarkers:testNoSws()
  assertCleanDependencyExit(
    { sws_installed = false, js_reascript_api_installed = true },
    "Please install a recent version of SWS/S&M (https://www.sws-extension.org)")
end

function TestDeleteTempoTimeSigMarkers:testNoJsReaScriptApi()
  assertCleanDependencyExit(
    { sws_installed = true, js_reascript_api_installed = false },
    "Please install a recent version of js_ReaScriptAPI (https://github.com/ReaTeam/Extensions/raw/master/index.xml)")
end

os.exit(lu.LuaUnit.run())
