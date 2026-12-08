local ROOT = debug.getinfo(1, "S").source:match("^@?(.*[/\\])") .. "../../"
package.path = ROOT .. "tests/?.lua;" .. ROOT .. "shared/?.lua;" .. ROOT .. "ChordTrack/?.lua;" .. package.path

local ReaperTest = require("test_lib.reaper_test")
local ReaperUtil = require("lib.reaper_util")
local lu = require("luaunit")

TestReaperUtil_getTrackByName = ReaperTest.class()

function TestReaperUtil_getTrackByName:setUp()
  ReaperTest.setUp(self)

  local mock_reaper = {}

  mock_reaper.CountTracks = function(project)
    lu.assertEquals(project, 0)
    return 10
  end

  mock_reaper.GetTrack = function(project, i)
    lu.assertEquals(project, 0)
    lu.assertIsTrue(i >= 0 and i <= 9)
    return {
      name = string.format("track%d", i)
    }
  end

  mock_reaper.GetTrackName = function(track)
    lu.assertNotIsNil(track)
    return true, track.name
  end

  reaper = mock_reaper
end

function TestReaperUtil_getTrackByName:testFound()
  local track = ReaperUtil.getTrackByName("track3")
  lu.assertEquals(track.name, "track3")
end

function TestReaperUtil_getTrackByName:testNotFound()
  local track = ReaperUtil.getTrackByName("track11")
  lu.assertIsNil(track)
end

os.exit(lu.LuaUnit.run())
