local p = arg and arg[0] and arg[0]:match("(.*[/\\])") or "./"
package.path = p .. "/../ChordTrack/?.lua;" .. p .. "?.lua;" .. package.path
local lu = require("luaunit")
local ProjectProps = require("../ChordTrack/lib/project_props")

Test_ProjectProps = {}

function Test_ProjectProps:testBasics()
  -- Do nothing: just check that module loads properly
  lu.assertNotIsNil(ProjectProps)
end

os.exit(lu.LuaUnit.run())
