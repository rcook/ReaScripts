local BASE = debug.getinfo(1, "S").source:match([[^@?(.*[/\])[^/\]+$]])
package.path = package.path .. ";" .. BASE .. "../?.lua"
package.path = package.path .. ";" .. BASE .. "../../shared/?.lua"

local Constants = require("../ChordTrack/lib/constants")
local lu = require("luaunit")

TestConstants = {}

function TestConstants:testBasics()
  -- Do nothing: just check that module loads properly
  lu.assertNotIsNil(Constants)
end

os.exit(lu.LuaUnit.run())
