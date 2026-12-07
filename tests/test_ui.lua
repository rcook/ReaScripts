local SRC = debug.getinfo(1, "S").source
package.path = package.path .. ";" .. SRC:match([[^@?(.*[/\])[^/\]+$]]) .. "?.lua"
package.path = package.path .. ";" .. (SRC:match([[^@?(.*[/\])[^/\]+[/\][^/\]+$]]) or "") .. "shared/?.lua"

local lu = require("luaunit")

TestUi = {}

function TestUi:setUp()
  self.had_reaper = rawget(_G, "reaper") ~= nil
  self.saved_reaper = rawget(_G, "reaper")
end

function TestUi:tearDown()
  if self.had_reaper then
    rawset(_G, "reaper", self.saved_reaper)
  else
    rawset(_G, "reaper", nil)
  end
end

function TestUi:testModuleLoad()
  -- Do nothing: just check that module loads properly
  reaper = { ImGui_GetVersion = {} }
  local Ui = require("../ChordTrack/lib/ui")
  lu.assertNotIsNil(Ui)
end

os.exit(lu.LuaUnit.run())
