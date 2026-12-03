local p = arg and arg[0] and arg[0]:match("(.*[/\\])") or "./"
package.path = p .. "/../ChordTrack/?.lua;" .. p .. "?.lua;" .. package.path
local lu = require("luaunit")
local Constants = require("../ChordTrack/lib/constants")

Test_Constants = {}

function Test_Constants:testBasics()
  -- Do nothing: just check that module loads properly
  lu.assertNotIsNil(Constants)
end

os.exit(lu.LuaUnit.run())
