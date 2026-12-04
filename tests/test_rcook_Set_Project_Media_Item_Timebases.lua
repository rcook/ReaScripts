local p = arg and arg[0] and arg[0]:match("(.*[/\\])") or "./"
package.path = p .. "/../Tempo and Time Signature/?.lua;" .. p .. "?.lua;" .. package.path
local lu = require("luaunit")
local ModuleUnderTest = require("../Tempo and Time Signature/rcook_Set_Project_Media_Item_Timebases")

Test_Set_Project_Media_Item_Timebases = {}

function Test_Set_Project_Media_Item_Timebases:testBasics()
  -- Do nothing: just check that module loads properly
  lu.assertNotIsNil(ModuleUnderTest)
end

os.exit(lu.LuaUnit.run())
