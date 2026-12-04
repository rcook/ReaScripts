local p = arg and arg[0] and arg[0]:match("(.*[/\\])") or "./"
package.path = p .. "/../Tempo and Time Signature/?.lua;" .. p .. "?.lua;" .. package.path
local lu = require("luaunit")
local ModuleUnderTest = require("../Tempo and Time Signature/rcook_Delete_All_Project_Tempo_Time_Sig_Markers")

Test_rcook_Delete_All_Project_Tempo_Time_Sig_Markers = {}

function Test_rcook_Delete_All_Project_Tempo_Time_Sig_Markers:testBasics()
  -- Do nothing: just check that module loads properly
  lu.assertNotIsNil(ModuleUnderTest)
end

os.exit(lu.LuaUnit.run())
