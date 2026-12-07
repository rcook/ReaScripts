local SRC = debug.getinfo(1, "S").source
package.path = package.path .. ";" .. SRC:match([[^@?(.*[/\])[^/\]+$]]) .. "?.lua"
package.path = package.path .. ";" .. (SRC:match([[^@?(.*[/\])[^/\]+[/\][^/\]+$]]) or "") .. "shared/?.lua"

local lu = require("luaunit")

local MODULES = {
  --"ChordTrack/rcook_ChordTrack_Add",
  --"ChordTrack/rcook_ChordTrack_Dump",
  --"ChordTrack/rcook_ChordTrack_Project",
  --"ChordTrack/rcook_ChordTrack_Render",
  "Experimental/rcook_Experimental_Demo",
  "Tempo Mapping/rcook_Tempo_Mapping_Delete_Tempo_Time_Sig_Markers",
  "Tempo Mapping/rcook_Tempo_Mapping_Mark_1_4",
  "Tempo Mapping/rcook_Tempo_Mapping_Mark_2_4",
  "Tempo Mapping/rcook_Tempo_Mapping_Mark_3_4",
  "Tempo Mapping/rcook_Tempo_Mapping_Mark_4_4",
  "Tempo Mapping/rcook_Tempo_Mapping_Mark_5_4",
  "Tempo Mapping/rcook_Tempo_Mapping_Mark_6_8",
  "Tempo Mapping/rcook_Tempo_Mapping_Mark",
  "Tempo Mapping/rcook_Tempo_Mapping_Set_Timebases"
}

TestBasics = {}

function TestBasics:testModulesLoad()
  -- Do nothing: just check that module loads properly
  local module
  local ok
  local e
  for _, p in ipairs(MODULES) do
    ok, e = pcall(function() module = require(string.format("../%s", p)) end)
    lu.assertNotIsNil(module, string.format("Failed to load module %s (%s)", p, e))
    lu.assertTrue(ok, string.format("Failed to load module %s (%s)", p, e))
    lu.assertNil(e, string.format("Failed to load module %s (%s)", p, e))
  end
end

os.exit(lu.LuaUnit.run())
