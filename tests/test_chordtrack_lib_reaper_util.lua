local SRC = debug.getinfo(1, "S").source
package.path = package.path .. ";" .. SRC:match([[^@?(.*[/\])[^/\]+$]]) .. "?.lua"
package.path = package.path .. ";" .. (SRC:match([[^@?(.*[/\])[^/\]+[/\][^/\]+$]]) or "") .. "shared/?.lua"

local ReaperUtil = require("../ChordTrack/lib/reaper_util")
local lu = require("luaunit")

TestGetTrackByName = {}

function TestGetTrackByName:setUp()
  mock_reaper = {}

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

function TestGetTrackByName:testFound()
  local track = ReaperUtil.getTrackByName("track3")
  lu.assertEquals(track.name, "track3")
end

function TestGetTrackByName:testNotFound()
  local track = ReaperUtil.getTrackByName("track11")
  lu.assertIsNil(track)
end

os.exit(lu.LuaUnit.run())
