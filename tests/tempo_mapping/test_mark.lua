local BASE = debug.getinfo(1, "S").source:match([[^@?(.*[/\])[^/\]+$]])
package.path = package.path .. ";" .. BASE .. "../?.lua"
package.path = package.path .. ";" .. BASE .. "../../shared/?.lua"

local FakeReaper = require("test_lib/fake_reaper")
local Project = require("test_lib/project")
local lu = require("luaunit")

TestMark = {}

local MODULE = "../Tempo Mapping/rcook_Tempo_Mapping_Mark"
local INPUT_KEY = "Mark Measure|2|Time signature numerator,Time signature denominator|4,4"
local MB_CANCEL = 2

function TestMark:setUp()
  self.had_reaper = rawget(_G, "reaper") ~= nil
  self.saved_reaper = rawget(_G, "reaper")
  Project.unloadPackages()

  reaper = FakeReaper.make({ sws_installed = true, js_reascript_api_installed = true })
  reaper.__SCRIPT_PATH = "/path/to/Tempo Mapping/rcook_Tempo_Mapping_Mark.lua"
  self.state = reaper._getState()
  self.project = self.state.projects[1]
  self.project.sws_config["itemtimelock"] = 0
  self.project.sws_config["tempoenvtimelock"] = 0
  self.project.time_selection = { 100.0, 102.0 }
  self.project.tempo_markers = {}
end

function TestMark:tearDown()
  if self.had_reaper then
    rawset(_G, "reaper", self.saved_reaper)
  else
    rawset(_G, "reaper", nil)
  end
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

-- ISS-001: an existing marker elsewhere used to crash with "attempt to call a nil value (global 'format_time')"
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

os.exit(lu.LuaUnit.run())
