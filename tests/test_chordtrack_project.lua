local SRC = debug.getinfo(1, "S").source
package.path = package.path .. ";" .. SRC:match([[^@?(.*[/\])[^/\]+$]]) .. "?.lua"
package.path = package.path .. ";" .. (SRC:match([[^@?(.*[/\])[^/\]+[/\][^/\]+$]]) or "") .. "shared/?.lua"

local FakeReaper = require("test_lib/fake_reaper")
local StrUtil = require("lib/str_util")
local lu = require("luaunit")

TestChordTrackProject = {}

local startsWith = StrUtil.startsWith

local function isUserPackage(p)
  if startsWith(p, "lib/") then return true end
  if startsWith(p, "test_lib/") then return true end
  if string.find(p, "rcook") then return true end
  return false
end

local function unloadPackages()
  for p in pairs(package.loaded) do
    if isUserPackage(p) then
      package.loaded[p] = nil
    end
  end
end

function TestChordTrackProject:setUp()
  self.had_reaper = rawget(_G, "reaper") ~= nil
  self.saved_reaper = rawget(_G, "reaper")
  unloadPackages()
end

function TestChordTrackProject:tearDown()
  if self.had_reaper then
    rawset(_G, "reaper", self.saved_reaper)
  else
    rawset(_G, "reaper", nil)
  end
end

function TestChordTrackProject:testOk()
  reaper = FakeReaper.make(true)
  local module = require("ChordTrack/rcook_ChordTrack_Project")
  lu.assertNotIsNil(module)
end

function TestChordTrackProject:testReaImGuiNotInstalled()
  reaper = FakeReaper.make()
  local module = nil
  local ok, e = pcall(function()
    module = require("ChordTrack/rcook_ChordTrack_Project")
  end)
  lu.assertIsNil(module)
  lu.assertFalse(ok)
  lu.assertStrContains(tostring(e), "Missing dependency")
  lu.assertStrContains(tostring(e), "ReaImGui")
end

os.exit(lu.LuaUnit.run())
