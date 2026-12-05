local p = arg and arg[0] and arg[0]:match("(.*[/\\])") or "./"
package.path = p .. "/../ChordTrack/?.lua;" .. p .. "?.lua;" .. package.path
local lu = require("luaunit")

Test_Ui = {}

function Test_Ui:setUp()
  self.had_reaper = rawget(_G, "reaper") ~= nil
  self.saved_reaper = rawget(_G, "reaper")
end

function Test_Ui:testModuleLoad()
  -- Do nothing: just check that module loads properly
  reaper = { ImGui_GetVersion = {} }
  local Ui = require("../ChordTrack/lib/ui")
  lu.assertNotIsNil(Ui)
end

function Test_Ui:tearDown()
  if self.had_reaper then
    rawset(_G, "reaper", self.saved_reaper)
  else
    rawset(_G, "reaper", nil)
  end
end

os.exit(lu.LuaUnit.run())
