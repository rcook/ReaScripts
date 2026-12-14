local ROOT = debug.getinfo(1, "S").source:match("^@?(.*[/\\])") .. "../../"
package.path = ROOT .. "tests/?.lua;" .. ROOT .. "shared/?.lua;" .. ROOT .. "Tempo Mapping/?.lua;" .. package.path

local FakeReaper = require("test_lib.fake_reaper")
local ReaperTest = require("test_lib.reaper_test")
local lu = require("luaunit")

TestMark = ReaperTest.class({ unload_packages = true })

local MODULE = "rcook_Tempo_Mapping_Mark"
local INPUT_KEY = "Mark Measure|2|Time signature numerator,Time signature denominator|4,4"
local MB_CANCEL = 2

function TestMark:setUp()
  ReaperTest.setUp(self)

  reaper = FakeReaper.make({
    script_path = "/path/to/Tempo Mapping/rcook_Tempo_Mapping_Mark.lua",
    sws_installed = true
  })
  self.state = reaper._getState()
  self.project = self.state.projects[1]
  self.project.sws_config["itemtimelock"] = 0
  self.project.sws_config["tempoenvtimelock"] = 0
  self.project.time_selection = { 100.0, 102.0 }
  self.project.tempo_markers = {}
end

function TestMark:respond(...)
  self.state.user_inputs = { [INPUT_KEY] = { called = 0, responses = { ... } } }
end

function TestMark:run()
  local module = require(MODULE)
  lu.assertNotIsNil(module)
  lu.assertEquals(#self.state.error_messages, 0)
  lu.assertEquals(#self.state.console_messages, 0)
  FakeReaper.assertUndoBalanced(self.state)
end

local function marker(timepos, bpm, num, denom)
  return {
    timepos = timepos,
    measurepos = -1,
    beatpos = -1,
    bpm = bpm,
    timesig_num = num,
    timesig_denom = denom,
    lineartempo = 0
  }
end

local function summary(m)
  return { m.timepos, m.bpm, m.timesig_num, m.timesig_denom }
end

function TestMark:testMarksMeasure()
  self:respond("4,4")
  self:run()
  lu.assertEquals(#self.state.alert_messages, 0)
  lu.assertEquals(#self.project.tempo_markers, 1)
  lu.assertEquals(summary(self.project.tempo_markers[1]), { 100.0, 120.0, 4, 4 })
end

function TestMark:testTempoFormulaCompoundMeter()
  -- 7/8 over 2 s: 3.5 quarter notes in 2 s = 105 BPM
  self:respond("7,8")
  self:run()
  lu.assertEquals(summary(self.project.tempo_markers[1]), { 100.0, 105.0, 7, 8 })
end

-- ISS-001: an existing marker elsewhere used to crash with "attempt to call a nil value (global 'formatTime')"
function TestMark:testExistingMarkerElsewhere()
  self.project.tempo_markers = { marker(50.0, 90, 3, 4) }
  self:respond("4,4")
  self:run()
  lu.assertEquals(#self.state.alert_messages, 0)
  lu.assertEquals(#self.project.tempo_markers, 2)
  lu.assertEquals(summary(self.project.tempo_markers[1]), { 50.0, 90, 3, 4 })
  lu.assertEquals(summary(self.project.tempo_markers[2]), { 100.0, 120.0, 4, 4 })
end

function TestMark:testExistingMarkerAtStartIsReplaced()
  self.project.tempo_markers = { marker(100.0, 90, 3, 4) }
  self:respond("4,4")
  self:run()
  lu.assertEquals(#self.state.alert_messages, 0)
  lu.assertEquals(#self.project.tempo_markers, 1)
  lu.assertEquals(summary(self.project.tempo_markers[1]), { 100.0, 120.0, 4, 4 })
end

-- ISS-002: a nearby marker used to crash on the undefined globals confirm/exit
function TestMark:testNearbyMarkerConfirmed()
  self.project.tempo_markers = { marker(100.0001, 90, 3, 4) }
  self:respond("4,4")
  self:run()
  lu.assertEquals(self.state.alert_messages, {
    "There is a tempo/time signature marker nearby: continue?|Mark Measure|1"
  })
  lu.assertEquals(#self.project.tempo_markers, 1)
  lu.assertEquals(summary(self.project.tempo_markers[1]), { 100.0, 120.0, 4, 4 })
end

function TestMark:testNearbyMarkerCancelled()
  self.project.tempo_markers = { marker(100.0001, 90, 3, 4) }
  self.state.message_box_responses = { MB_CANCEL }
  self:respond("4,4")
  self:run()
  lu.assertEquals(#self.state.alert_messages, 1)
  lu.assertEquals(#self.project.tempo_markers, 1)
  lu.assertEquals(summary(self.project.tempo_markers[1]), { 100.0001, 90, 3, 4 })
end

-- ISS-003: an empty selection used to crash on the undefined global exit
function TestMark:testEmptyTimeSelection()
  self.project.time_selection = { 0, 0 }
  self:respond("4,4")
  self:run()
  lu.assertEquals(self.state.alert_messages, { "Selected time range is empty|Mark Measure|0" })
  lu.assertEquals(#self.project.tempo_markers, 0)
end

-- ISS-004: invalid values used to skip validation and fail an assert later
function TestMark:testInvalidDenominator()
  self:respond("4,3")
  self:run()
  lu.assertEquals(self.state.alert_messages, { "Time signature denominator \"3\" is not valid|Mark Measure|0" })
  lu.assertEquals(#self.project.tempo_markers, 0)
end

function TestMark:testInvalidNumerator()
  self:respond("0,4")
  self:run()
  lu.assertEquals(self.state.alert_messages, { "Time signature numerator \"0\" is not valid|Mark Measure|0" })
  lu.assertEquals(#self.project.tempo_markers, 0)
end

function TestMark:testNonIntegerInput()
  self:respond("x,4")
  self:run()
  lu.assertEquals(self.state.alert_messages, { "Time signature numerator \"x\" must be an integer|Mark Measure|0" })
  lu.assertEquals(#self.project.tempo_markers, 0)
end

-- ISS-013: an empty field used to crash with "attempt to concatenate a nil value"
function TestMark:testEmptyNumerator()
  self:respond(",4")
  self:run()
  lu.assertEquals(self.state.alert_messages, { "Time signature numerator must not be empty|Mark Measure|0" })
  lu.assertEquals(#self.project.tempo_markers, 0)
end

function TestMark:testEmptyDenominator()
  self:respond("4,")
  self:run()
  lu.assertEquals(self.state.alert_messages, { "Time signature denominator must not be empty|Mark Measure|0" })
  lu.assertEquals(#self.project.tempo_markers, 0)
end

function TestMark:testCommaInField()
  self:respond("4,4,4")
  self:run()
  lu.assertEquals(self.state.alert_messages, { "Values must not contain commas|Mark Measure|0" })
  lu.assertEquals(#self.project.tempo_markers, 0)
end

function TestMark:testCancelInput()
  self:respond(false)
  self:run()
  lu.assertEquals(#self.state.alert_messages, 0)
  lu.assertEquals(#self.project.tempo_markers, 0)
end

function TestMark:testMarksMeasureInBeatsProject()
  self.project.sws_config["itemtimelock"] = 1
  self.project.sws_config["tempoenvtimelock"] = 1
  local audio = { params = { C_BEATATTACHMODE = 1 }, takes = { { type = "audio" } }, selected = true }
  local midi = {
    params = { C_BEATATTACHMODE = 2, D_POSITION = 90.0, D_LENGTH = 20.0 },
    rppxml_state = "IGNTEMPO 0 120 4 4",
    takes = { { type = "midi" } }
  }
  self.project.tracks = { { items = { audio, midi } } }
  self:respond("4,4")
  self:run()
  lu.assertEquals(#self.state.alert_messages, 0)
  lu.assertEquals(summary(self.project.tempo_markers[1]), { 100.0, 120.0, 4, 4 })
  lu.assertEquals(self.project.sws_config["itemtimelock"], 1)
  lu.assertEquals(self.project.sws_config["tempoenvtimelock"], 1)
  lu.assertEquals(audio.params["C_BEATATTACHMODE"], 1)
  lu.assertEquals(midi.params["C_BEATATTACHMODE"], 2)
  lu.assertTrue(audio.selected)
  lu.assertFalse(midi.selected)
  lu.assertEquals(#self.state.commands, 2)
  lu.assertEquals(self.state.commands[1].name, "_BR_MIDI_PROJ_TEMPO_ENB_TIME")
  lu.assertEquals(self.state.commands[1].items, { midi })
  lu.assertEquals(self.state.commands[2].name, "_BR_MIDI_PROJ_TEMPO_DIS")
  lu.assertEquals(self.state.undo_blocks, { { descchange = "Mark measure 4/4", extraflags = -1 } })
end

function TestMark:testNearbyMarkerCancelledChangesNothing()
  self.project.sws_config["itemtimelock"] = 1
  local midi = { params = { D_LENGTH = 200.0 }, rppxml_state = "IGNTEMPO 0 120 4 4", takes = { { type = "midi" } } }
  self.project.tracks = { { items = { midi } } }
  self.project.tempo_markers = { marker(100.0001, 90, 3, 4) }
  self.state.message_box_responses = { MB_CANCEL }
  self:respond("4,4")
  self:run()
  lu.assertEquals(self.project.sws_config["itemtimelock"], 1)
  lu.assertEquals(#self.state.commands, 0)
  lu.assertEquals(#self.state.undo_blocks, 0)
end

function TestMark:testFailureRestoresTimebases()
  self.project.sws_config["itemtimelock"] = 1
  local audio = { params = { C_BEATATTACHMODE = 1 }, takes = { { type = "audio" } } }
  self.project.tracks = { { items = { audio } } }
  self.state.failures["SetTempoTimeSigMarker"] = true
  self:respond("4,4")
  local ok = pcall(require, MODULE)
  lu.assertFalse(ok)
  lu.assertEquals(#self.state.error_messages, 1)
  lu.assertEquals(self.project.sws_config["itemtimelock"], 1)
  lu.assertEquals(audio.params["C_BEATATTACHMODE"], 1)
  lu.assertEquals(#self.state.undo_blocks, 1)
  FakeReaper.assertUndoBalanced(self.state)
end

os.exit(lu.LuaUnit.run())
