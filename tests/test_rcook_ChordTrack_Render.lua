local p = arg and arg[0] and arg[0]:match("(.*[/\\])") or "./"
package.path = p .. "/../ChordTrack/?.lua;" .. p .. "?.lua;" .. package.path
local lu = require("luaunit")
local Render = require("../ChordTrack/rcook_ChordTrack_Render")

Test_rcook_ChordTrack_Render = {}

function Test_rcook_ChordTrack_Render:testDefaults()
  -- Do nothing: just check that module loads properly
  lu.assertNotIsNil(Render)
end

os.exit(lu.LuaUnit.run())
