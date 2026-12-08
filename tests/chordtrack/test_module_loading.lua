local ROOT = debug.getinfo(1, "S").source:match("^@?(.*[/\\])") .. "../../"
package.path = ROOT .. "tests/?.lua;" .. ROOT .. "shared/?.lua;" .. ROOT .. "ChordTrack/?.lua;" .. package.path

local ReaperTest = require("test_lib.reaper_test")
local lu = require("luaunit")

TestModuleLoading = ReaperTest.class()

local LIBS = {
  "config", "maths", "prelude", "str_util",
  "constants", "music", "project_props", "reaper_util", "ui",
}

-- Libraries used to extend package.path and require siblings by bare name
-- (e.g. "constants"), loading a second copy alongside "lib.constants"
function TestModuleLoading:testEachLibLoadsOnceUnderCanonicalName()
  reaper = { ImGui_GetVersion = {} }
  local path = package.path

  for _, name in ipairs(LIBS) do
    lu.assertNotIsNil(require("lib." .. name), name)
  end

  lu.assertEquals(package.path, path)
  for _, name in ipairs(LIBS) do
    lu.assertNil(package.loaded[name], name)
  end
end

os.exit(lu.LuaUnit.run())
