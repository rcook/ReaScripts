local ROOT = debug.getinfo(1, "S").source:match("^@?(.*[/\\])") .. "../../"
package.path = ROOT .. "tests/?.lua;" .. ROOT .. "shared/?.lua;" .. ROOT .. "ChordTrack/?.lua;" .. package.path

local ProjectProps = require("lib.project_props")
local lu = require("luaunit")

TestProjectProps = {}

function TestProjectProps:testBasics()
  -- Do nothing: just check that module loads properly
  lu.assertNotIsNil(ProjectProps)
end

os.exit(lu.LuaUnit.run())
