local SRC = debug.getinfo(1, "S").source
package.path = package.path .. ";" .. SRC:match([[^@?(.*[/\])[^/\]+$]]) .. "?.lua"
package.path = package.path .. ";" .. (SRC:match([[^@?(.*[/\])[^/\]+[/\][^/\]+$]]) or "") .. "shared/?.lua"

local Constants = require("../ChordTrack/lib/constants")
local lu = require("luaunit")

TestConstants = {}

function TestConstants:testBasics()
  -- Do nothing: just check that module loads properly
  lu.assertNotIsNil(Constants)
end

os.exit(lu.LuaUnit.run())
