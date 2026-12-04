local p = arg and arg[0] and arg[0]:match("(.*[/\\])") or "./"
package.path = p .. "/../ChordTrack/?.lua;" .. p .. "?.lua;" .. package.path
local lu = require("luaunit")
local ModuleUnderTest = require("../ChordTrack/rcook_ChordTrack_Render")

Test_rcook_ChordTrack_Render = {}

function Test_rcook_ChordTrack_Render:testBasics()
  -- Do nothing: just check that module loads properly
  lu.assertNotIsNil(ModuleUnderTest)
end

os.exit(lu.LuaUnit.run())
