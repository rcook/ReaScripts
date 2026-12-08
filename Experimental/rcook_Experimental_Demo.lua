-- @noindex
-- @description Demo
-- @author Richard Cook
-- @version 0.0

local SRC = debug.getinfo(1, "S").source
local DIR = SRC:match("^@?(.*[/\\])")
package.path = DIR .. "?.lua;" .. DIR .. "../shared/?.lua;" .. package.path

local Prelude = require("lib.prelude")

local alert = Prelude.alert

local function demoReaperMain()
  alert(string.format("Hello from %s", SRC))
end

if reaper then
  demoReaperMain()
end
