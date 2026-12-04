local p = arg and arg[0] and arg[0]:match("(.*[/\\])") or "./"
package.path = p .. "/../Tempo and Time Signature/?.lua;" .. p .. "?.lua;" .. package.path
local lu = require("luaunit")
local ModuleUnderTest = require("../Tempo and Time Signature/rcook_Mark_Measure")

Test_rcook_Mark_Measure = {}

function Test_rcook_Mark_Measure:testBasics()
  -- Do nothing: just check that module loads properly
  lu.assertNotIsNil(ModuleUnderTest)
end

function Test_rcook_Mark_Measure:testSpecializations()
  -- Do nothing: just check that module loads properly
  local module
  for _, v in ipairs({"1_4", "2_4", "3_4", "4_4", "5_4", "6_8"}) do
    module = require(string.format("../Tempo and Time Signature/rcook_Mark_Measure_%s", v))
    lu.assertNotIsNil(module)
  end
end

os.exit(lu.LuaUnit.run())
