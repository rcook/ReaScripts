local SRC = debug.getinfo(1, "S").source
package.path = package.path .. ";" .. SRC:match([[^@?(.*[/\])[^/\]+$]]) .. "?.lua"
package.path = package.path .. ";" .. (SRC:match([[^@?(.*[/\])[^/\]+[/\][^/\]+$]]) or "") .. "shared/?.lua"

local lu = require("luaunit")

local MODULES = {
  --"ChordTrack/rcook_ChordTrack_Add",
  --"ChordTrack/rcook_ChordTrack_Dump",
  --"ChordTrack/rcook_ChordTrack_Project",
  --"ChordTrack/rcook_ChordTrack_Render",
  "Tempo and Time Signature/rcook_Delete_All_Project_Tempo_Time_Sig_Markers",
  "Tempo and Time Signature/rcook_Mark_Measure_1_4",
  "Tempo and Time Signature/rcook_Mark_Measure_2_4",
  "Tempo and Time Signature/rcook_Mark_Measure_3_4",
  "Tempo and Time Signature/rcook_Mark_Measure_4_4",
  "Tempo and Time Signature/rcook_Mark_Measure_5_4",
  "Tempo and Time Signature/rcook_Mark_Measure_6_8",
  "Tempo and Time Signature/rcook_Mark_Measure",
  "Tempo and Time Signature/rcook_Set_Project_Media_Item_Timebases",
  "Tempo and Time Signature/rcook_Tempo_Mapping",
}

TestBasics = {}

function TestBasics:testModulesLoad()
  -- Do nothing: just check that module loads properly
  local module
  for _, p in ipairs(MODULES) do
    module = require(string.format("../%s", p))
    lu.assertNotIsNil(module)
  end
end

os.exit(lu.LuaUnit.run())
