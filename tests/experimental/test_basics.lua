local ROOT = debug.getinfo(1, "S").source:match("^@?(.*[/\\])") .. "../../"
package.path = ROOT .. "tests/?.lua;" .. ROOT .. "shared/?.lua;" .. ROOT .. "Experimental/?.lua;" .. package.path

local FakeReaper = require("test_lib.fake_reaper")
local ReaperTest = require("test_lib.reaper_test")
local lu = require("luaunit")

TestBasics = ReaperTest.class({ unload_packages = true })

local MODULES = {
  "Experimental/rcook_Experimental_Demo"
}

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
    ok, e = pcall(function() module = require(p:match("[^/]+$")) end)
    lu.assertNotIsNil(module, string.format("Failed to load module %s (%s)", p, e))
    lu.assertTrue(ok, string.format("Failed to load module %s (%s)", p, e))
    lu.assertNil(e, string.format("Failed to load module %s (%s)", p, e))
  end
end

os.exit(lu.LuaUnit.run())
