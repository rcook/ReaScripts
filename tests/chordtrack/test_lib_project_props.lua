local BASE = debug.getinfo(1, "S").source:match([[^@?(.*[/\])[^/\]+$]])
package.path = package.path .. ";" .. BASE .. "../?.lua"
package.path = package.path .. ";" .. BASE .. "../../shared/?.lua"

local ProjectProps = require("../ChordTrack/lib/project_props")
local lu = require("luaunit")

TestProjectProps = {}

function TestProjectProps:testBasics()
  -- Do nothing: just check that module loads properly
  lu.assertNotIsNil(ProjectProps)
end

os.exit(lu.LuaUnit.run())
