local p = arg and arg[0] and arg[0]:match("(.*[/\\])") or "./"
package.path = p .. "/../Tempo and Time Signature/?.lua;" .. p .. "?.lua;" .. package.path
local lu = require("luaunit")
local ModuleUnderTest = require("../Tempo and Time Signature/rcook_Tempo_Mapping")

Test_rcook_Tempo_Mapping = {}

function Test_rcook_Tempo_Mapping:testBasics()
  -- Do nothing: just check that module loads properly
  lu.assertNotIsNil(ModuleUnderTest)
end

os.exit(lu.LuaUnit.run())
