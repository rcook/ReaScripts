local BASE = debug.getinfo(1, "S").source:match([[^@?(.*[/\])[^/\]+$]])
package.path = package.path .. ";" .. BASE .. "../?.lua"
package.path = package.path .. ";" .. BASE .. "../../shared/?.lua"

local ReaperUtil = require("../ChordTrack/lib/reaper_util")
local lu = require("luaunit")

TestReaperUtil_getTrackByName = {}

function TestReaperUtil_getTrackByName:setUp()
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

  _G.reaper = mock_reaper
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
