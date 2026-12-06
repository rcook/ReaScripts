-- @noindex
-- @description Utility Functions
-- @author Richard Cook
-- @version 0.0

local Example = {}

local DEFAULT_TITLE = "rcook-reascripts"

function Example.alert(message, title)
  reaper.ShowMessageBox(message, title or DEFAULT_TITLE, 0)
end

return Example
