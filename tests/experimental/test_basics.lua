local BASE = debug.getinfo(1, "S").source:match([[^@?(.*[/\])[^/\]+$]])
package.path = package.path .. ";" .. BASE .. "../?.lua"
package.path = package.path .. ";" .. BASE .. "../../shared/?.lua"

local FakeReaper = require("test_lib/fake_reaper")
local Project = require("test_lib/project")
local lu = require("luaunit")

TestBasics = {}

local MODULES = {
  "Experimental/rcook_Experimental_Demo"
}

function TestBasics:setUp()
  self.had_reaper = rawget(_G, "reaper") ~= nil
  self.saved_reaper = rawget(_G, "reaper")
  Project.unloadPackages()
end

function TestBasics:tearDown()
  if self.had_reaper then
    rawset(_G, "reaper", self.saved_reaper)
  else
    rawset(_G, "reaper", nil)
  end
end

function TestBasics:testModulesLoad()
  reaper = FakeReaper.make({ reaimgui_installed = true, sws_installed = true, js_reascript_api_installed = true })
  local state = reaper._getState()
  local project = state.projects[1]
  project.sws_config["itemtimelock"] = 0
  project.sws_config["tempoenvtimelock"] = 0

  local module
  local ok
  local e
  for _, p in ipairs(MODULES) do
    reaper.__SCRIPT_PATH = string.format("/path/to/%s", p)
    ok, e = pcall(function() module = require(string.format("../%s", p)) end)
    lu.assertNotIsNil(module, string.format("Failed to load module %s (%s)", p, e))
    lu.assertTrue(ok, string.format("Failed to load module %s (%s)", p, e))
    lu.assertNil(e, string.format("Failed to load module %s (%s)", p, e))
  end
end

os.exit(lu.LuaUnit.run())
