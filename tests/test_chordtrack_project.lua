local SRC = debug.getinfo(1, "S").source
package.path = package.path .. ";" .. SRC:match([[^@?(.*[/\])[^/\]+$]]) .. "?.lua"
package.path = package.path .. ";" .. (SRC:match([[^@?(.*[/\])[^/\]+[/\][^/\]+$]]) or "") .. "shared/?.lua"

local FakeReaper = require("test_lib/fake_reaper")
local Project = require("test_lib/project")
local StrUtil = require("lib/str_util")
local lu = require("luaunit")

TestChordTrackProject = {}

function TestChordTrackProject:setUp()
  self.had_reaper = rawget(_G, "reaper") ~= nil
  self.saved_reaper = rawget(_G, "reaper")
  Project.unloadPackages()
end

function TestChordTrackProject:tearDown()
  if self.had_reaper then
    rawset(_G, "reaper", self.saved_reaper)
  else
    rawset(_G, "reaper", nil)
  end
end

function TestChordTrackProject:testOk()
  reaper = FakeReaper.make({ reaimgui_installed = true, sws_installed = true })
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
