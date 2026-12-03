local p = arg and arg[0] and arg[0]:match("(.*[/\\])") or "./"
package.path = p .. "/../ChordTrack/?.lua;" .. p .. "?.lua;" .. package.path
local lu = require("luaunit")
local Add = require("../ChordTrack/rcook_ChordTrack_Add")

Test_rcook_ChordTrack_Add = {}

function Test_rcook_ChordTrack_Add:testDefaults()
  -- Do nothing: just check that module loads properly
  lu.assertNotIsNil(Add)
end

os.exit(lu.LuaUnit.run())
