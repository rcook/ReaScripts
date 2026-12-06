local p = arg and arg[0] and arg[0]:match("(.*[/\\])") or "./"
package.path = p .. "?.lua;" .. package.path
local lu = require("luaunit")
local TempoMapping = require("../Tempo and Time Signature/rcook_Tempo_Mapping")
local FakeReaper = require("fake_reaper")

TestTempoMapping = {}

function TestTempoMapping:setUp()
  self.had_reaper = rawget(_G, "reaper") ~= nil
  self.saved_reaper = rawget(_G, "reaper")
end

function TestTempoMapping:tearDown()
  if self.had_reaper then
    rawset(_G, "reaper", self.saved_reaper)
  else
    rawset(_G, "reaper", nil)
  end
end

function TestTempoMapping:test_check_project_configured_for_tempo_mapping_ok()
  reaper = FakeReaper.make()

  -- TBD: Add some media items
  local state = reaper._getState()
  state.projects[1].sws_config["itemtimelock"] = 0
  state.projects[1].sws_config["tempoenvtimelock"] = 0

  check_project_configured_for_tempo_mapping(0)

  lu.assertEquals(#state.console_messages, 0)
  lu.assertEquals(#state.message_box_messages, 0)
end

function TestTempoMapping:test_check_project_configured_for_tempo_mapping_fails()
  reaper = FakeReaper.make()
  local state = reaper._getState()

  local ok, e = pcall(function()
    check_project_configured_for_tempo_mapping(0)
  end)

  lu.assertFalse(ok)
  lu.assertStrContains(e, "Timebase for items/envelopes/markers must be set to \"Time\"")
  lu.assertEquals(#state.console_messages, 0)
  lu.assertEquals(#state.message_box_messages, 1)
end

os.exit(lu.LuaUnit.run())
