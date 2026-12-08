local Project = require("test_lib.project")

-- Base for test classes that install a fake global "reaper": restores the
-- global after each test and optionally unloads packages so scripts rerun.
-- Subclasses that define setUp must call ReaperTest.setUp(self) first.
local ReaperTest = {}

function ReaperTest:setUp()
  self.saved_reaper = rawget(_G, "reaper")
  if self.unload_packages then
    Project.unloadPackages()
  end
end

function ReaperTest:tearDown()
  rawset(_G, "reaper", self.saved_reaper)
end

function ReaperTest.class(fields)
  return setmetatable(fields or {}, { __index = ReaperTest })
end

return ReaperTest
