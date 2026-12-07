local SRC = debug.getinfo(1, "S").source
package.path = package.path .. ";" .. SRC:match([[^@?(.*[/\])[^/\]+$]]) .. "?.lua"
package.path = package.path .. ";" .. (SRC:match([[^@?(.*[/\])[^/\]+[/\][^/\]+$]]) or "") .. "shared/?.lua"

local FakeReaper = require("test_lib/fake_reaper")
local Project = require("test_lib/project")
local lu = require("luaunit")

TestTempoMappingMark = {}

function TestTempoMappingMark:setUp()
  self.had_reaper = rawget(_G, "reaper") ~= nil
  self.saved_reaper = rawget(_G, "reaper")
  Project.unloadPackages()
end

function TestTempoMappingMark:tearDown()
  if self.had_reaper then
    rawset(_G, "reaper", self.saved_reaper)
  else
    rawset(_G, "reaper", nil)
  end
end

function TestTempoMappingMark:testModulesLoad()
  reaper = FakeReaper.make({ reaimgui_installed = true, sws_installed = true, js_reascript_api_installed = true })
  reaper.__SCRIPT_PATH = "/path/to/Tempo Mapping/rcook_Tempo_Mapping_Mark.lua"
  local state = reaper._getState()
  local project = state.projects[1]
  project.sws_config["itemtimelock"] = 0
  project.sws_config["tempoenvtimelock"] = 0
  local user_input = {
    called = 0,
    responses = {"7,8"}
  }
  state.user_inputs = {
    ["Mark Measure|2|Time signature numerator,Time signature denominator|4,4"] = user_input
  }

  local module = require("../Tempo Mapping/rcook_Tempo_Mapping_Mark")
  lu.assertNotIsNil(module)
  lu.assertEquals(#state.alert_messages, 0)
  lu.assertEquals(#state.error_messages, 0)
  lu.assertEquals(#state.console_messages, 0)
end

os.exit(lu.LuaUnit.run())
