local ROOT = debug.getinfo(1, "S").source:match("^@?(.*[/\\])") .. "../../"
package.path = ROOT .. "tests/?.lua;" .. ROOT .. "shared/?.lua;" .. ROOT .. "Tempo Mapping/?.lua;" .. package.path

local FakeReaper = require("test_lib.fake_reaper")
local ReaperTest = require("test_lib.reaper_test")
local lu = require("luaunit")

TestDeleteTempoTimeSigMarkers = ReaperTest.class({ unload_packages = true })

function TestDeleteTempoTimeSigMarkers:testNoMarkers()
  reaper = FakeReaper.make({ sws_installed = true })
  local module = require("rcook_Tempo_Mapping_Delete_Tempo_Time_Sig_Markers")
  lu.assertNotIsNil(module)

  local state = reaper._getState()
  lu.assertEquals(state.alert_messages, {
    "There are no tempo or time signature markers to delete|Delete All Project Tempo and Time Signature Markers|0"
  })
  lu.assertEquals(#state.console_messages, 0)
  lu.assertEquals(#state.error_messages, 0)
  lu.assertEquals(#state.undo_blocks, 0)
end

function TestDeleteTempoTimeSigMarkers:testDeletesAllMarkers()
  reaper = FakeReaper.make({ sws_installed = true })
  local state = reaper._getState()
  for _, t in ipairs({ 0.0, 4.0, 8.0 }) do
    assert(reaper.SetTempoTimeSigMarker(0, -1, t, -1, -1, 120, 4, 4, false))
  end
  lu.assertEquals(reaper.CountTempoTimeSigMarkers(0), 3)

  require("rcook_Tempo_Mapping_Delete_Tempo_Time_Sig_Markers")

  lu.assertEquals(reaper.CountTempoTimeSigMarkers(0), 0)
  lu.assertEquals(state.alert_messages, {
    "Delete all 3 tempo and time signature marker(s)?|Delete All Project Tempo and Time Signature Markers|1",
    "All project tempo and time signature markers successfully deleted|Delete All Project Tempo and Time Signature Markers|0"
  })
  lu.assertEquals(#state.error_messages, 0)
  lu.assertEquals(state.undo_blocks, { { descchange = "Delete all tempo and time signature markers", extraflags = -1 } })
  FakeReaper.assertUndoBalanced(state)
end

-- ISS-031: the action used to delete every marker without asking
function TestDeleteTempoTimeSigMarkers:testCancelKeepsMarkers()
  reaper = FakeReaper.make({ sws_installed = true })
  local state = reaper._getState()
  for _, t in ipairs({ 0.0, 4.0 }) do
    assert(reaper.SetTempoTimeSigMarker(0, -1, t, -1, -1, 120, 4, 4, false))
  end
  state.message_box_responses = { 2 }

  local ok, e = pcall(function() require("rcook_Tempo_Mapping_Delete_Tempo_Time_Sig_Markers") end)

  lu.assertTrue(ok, tostring(e))
  lu.assertEquals(reaper.CountTempoTimeSigMarkers(0), 2)
  lu.assertEquals(state.alert_messages, {
    "Delete all 2 tempo and time signature marker(s)?|Delete All Project Tempo and Time Signature Markers|1"
  })
  lu.assertEquals(#state.error_messages, 0)
  lu.assertEquals(#state.undo_blocks, 0)
end

-- ISS-031: a failure part-way through must still close the undo block
function TestDeleteTempoTimeSigMarkers:testFailureClosesUndoBlock()
  reaper = FakeReaper.make({ sws_installed = true })
  local state = reaper._getState()
  assert(reaper.SetTempoTimeSigMarker(0, -1, 0.0, -1, -1, 120, 4, 4, false))
  state.failures["DeleteTempoTimeSigMarker"] = true

  pcall(function() require("rcook_Tempo_Mapping_Delete_Tempo_Time_Sig_Markers") end)

  lu.assertEquals(#state.error_messages, 1)
  lu.assertEquals(#state.undo_blocks, 1)
  FakeReaper.assertUndoBalanced(state)
end

local MODULE = "rcook_Tempo_Mapping_Delete_Tempo_Time_Sig_Markers"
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
    { sws_installed = false },
    "Please install a recent version of SWS/S&M (https://www.sws-extension.org)")
end

-- ISS-030: every action used to require js_ReaScriptAPI, which nothing uses
function TestDeleteTempoTimeSigMarkers:testRunsWithoutJsReaScriptApi()
  reaper = FakeReaper.make({ sws_installed = true })
  local state = reaper._getState()
  assert(reaper.SetTempoTimeSigMarker(0, -1, 0.0, -1, -1, 120, 4, 4, false))

  local ok, e = pcall(function() require(MODULE) end)

  lu.assertTrue(ok, tostring(e))
  lu.assertEquals(#state.error_messages, 0)
  lu.assertEquals(reaper.CountTempoTimeSigMarkers(0), 0)
  FakeReaper.assertUndoBalanced(state)
end

function TestDeleteTempoTimeSigMarkers:testRestoresTimebases()
  reaper = FakeReaper.make({ sws_installed = true })
  local state = reaper._getState()
  local project = state.projects[1]
  project.sws_config["itemtimelock"] = 1
  local midi = { params = { C_BEATATTACHMODE = 2, D_LENGTH = 10.0 }, rppxml_state = "IGNTEMPO 0 120 4 4", takes = { { type = "midi" } } }
  project.tracks = { { items = { midi } } }
  assert(reaper.SetTempoTimeSigMarker(0, -1, 4.0, -1, -1, 120, 4, 4, false))

  require(MODULE)

  lu.assertEquals(reaper.CountTempoTimeSigMarkers(0), 0)
  lu.assertEquals(project.sws_config["itemtimelock"], 1)
  lu.assertEquals(midi.params["C_BEATATTACHMODE"], 2)
  lu.assertEquals(#state.commands, 2)
  lu.assertEquals(state.commands[1].name, "_BR_MIDI_PROJ_TEMPO_ENB_TIME")
  lu.assertEquals(state.commands[2].name, "_BR_MIDI_PROJ_TEMPO_DIS")
  FakeReaper.assertUndoBalanced(state)
end

os.exit(lu.LuaUnit.run())
