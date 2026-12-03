local p = arg and arg[0] and arg[0]:match("(.*[/\\])") or "./"
package.path = p .. "/../ChordTrack/?.lua;" .. p .. "?.lua;" .. package.path
local lu = require("luaunit")
local Ui = require("../ChordTrack/lib/ui")

Test_Ui = {}

function Test_Ui:testBasics()
  -- Do nothing: just check that module loads properly
  lu.assertNotIsNil(Ui)
end

os.exit(lu.LuaUnit.run())
