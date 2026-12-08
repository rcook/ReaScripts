local ROOT = debug.getinfo(1, "S").source:match("^@?(.*[/\\])") .. "../../"
package.path = ROOT .. "tests/?.lua;" .. ROOT .. "shared/?.lua;" .. ROOT .. "ChordTrack/?.lua;" .. package.path

local Constants = require("lib.constants")
local lu = require("luaunit")

TestConstants = {}

function TestConstants:testBasics()
  -- Do nothing: just check that module loads properly
  lu.assertNotIsNil(Constants)
end

os.exit(lu.LuaUnit.run())
