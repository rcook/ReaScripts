local p = arg and arg[0] and arg[0]:match("(.*[/\\])") or "./"
package.path = p .. "/../ChordTrack/?.lua;" .. p .. "?.lua;" .. package.path
local lu = require("luaunit")

function string.startsWith(s, prefix)
   return string.sub(s, 1, string.len(prefix)) == prefix
end

Test_chordTrack_Project = {}

function Test_chordTrack_Project:setUp()
  self.had_reaper = rawget(_G, "reaper") ~= nil
  self.saved_reaper = rawget(_G, "reaper")
end

function Test_chordTrack_Project:testReaImGuiInstalled()
  local module = nil
  local path = "../ChordTrack/rcook_ChordTrack_Project"

  reaper = {}

  for p in pairs(package.loaded) do
    if string.startsWith(p, "lib/") then
      package.loaded[p] = nil
    end
  end

  local ok, e = pcall(function()
    module = require(path)
  end)

  lu.assertFalse(ok)
  lu.assertStrContains(tostring(e), "Missing dependency")
  lu.assertStrContains(tostring(e), "ReaImGui")
  lu.assertIsNil(module)
end

function Test_chordTrack_Project:testReaImGuiNotInstalled()
  local module = nil
  local path = "../ChordTrack/rcook_ChordTrack_Project"

  reaper = { ImGui_GetVersion = {} }

  for p in pairs(package.loaded) do
    if string.startsWith(p, "lib/") then
      package.loaded[p] = nil
    end
  end

  local ok, e = pcall(function()
    module = require(path)
  end)

  lu.assertFalse(ok)
  lu.assertNotStrContains(tostring(e), "Missing dependency")
  lu.assertNotStrContains(tostring(e), "ReaImGui")
  lu.assertIsNil(module)
end

function Test_chordTrack_Project:tearDown()
  if self.had_reaper then
    rawset(_G, "reaper", self.saved_reaper)
  else
    rawset(_G, "reaper", nil)
  end
end

os.exit(lu.LuaUnit.run())
