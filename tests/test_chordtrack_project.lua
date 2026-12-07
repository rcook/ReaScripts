local SRC = debug.getinfo(1, "S").source
package.path = package.path .. ";" .. SRC:match([[^@?(.*[/\])[^/\]+$]]) .. "?.lua"
package.path = package.path .. ";" .. (SRC:match([[^@?(.*[/\])[^/\]+[/\][^/\]+$]]) or "") .. "shared/?.lua"

local lu = require("luaunit")

function string.startsWith(s, prefix)
   return string.sub(s, 1, string.len(prefix)) == prefix
end

TestChordTrackProject = {}

function TestChordTrackProject:setUp()
  self.had_reaper = rawget(_G, "reaper") ~= nil
  self.saved_reaper = rawget(_G, "reaper")
end

function TestChordTrackProject:tearDown()
  if self.had_reaper then
    rawset(_G, "reaper", self.saved_reaper)
  else
    rawset(_G, "reaper", nil)
  end
end

function TestChordTrackProject:testReaImGuiInstalled()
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

function TestChordTrackProject:testReaImGuiNotInstalled()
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

os.exit(lu.LuaUnit.run())
