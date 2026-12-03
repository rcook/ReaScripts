local p = arg and arg[0] and arg[0]:match("(.*[/\\])") or "./"
package.path = p .. "/../ChordTrack/?.lua;" .. p .. "?.lua;" .. package.path
local lu = require("luaunit")
local Dump = require("../ChordTrack/rcook_ChordTrack_Dump")

Test_rcook_ChordTrack_Dump = {}

function Test_rcook_ChordTrack_Dump:testDefaults()
  -- Do nothing: just check that module loads properly
  lu.assertNotIsNil(Dump)
end

os.exit(lu.LuaUnit.run())
