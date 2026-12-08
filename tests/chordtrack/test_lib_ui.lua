local ROOT = debug.getinfo(1, "S").source:match("^@?(.*[/\\])") .. "../../"
package.path = ROOT .. "tests/?.lua;" .. ROOT .. "shared/?.lua;" .. ROOT .. "ChordTrack/?.lua;" .. package.path

local ReaperTest = require("test_lib.reaper_test")
local lu = require("luaunit")

TestUi = ReaperTest.class()

function TestUi:testModuleLoad()
  -- Do nothing: just check that module loads properly
  reaper = { ImGui_GetVersion = {} }
  local Ui = require("lib.ui")
  lu.assertNotIsNil(Ui)
end

os.exit(lu.LuaUnit.run())
