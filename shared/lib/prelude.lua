-- @noindex
-- @description Prelude
-- @author Richard Cook
-- @version 0.0

local SRC = debug.getinfo(1, "S").source
package.path = package.path .. ";" .. SRC:match([[^@?(.*[/\])[^/\]+$]]) .. "?.lua"
package.path = package.path .. ";" .. (SRC:match([[^@?(.*[/\])[^/\]+[/\][^/\]+$]]) or "") .. "shared/?.lua"

local Config = require("config")

local Prelude = {}

Prelude.MB_OK = 0
Prelude.MB_OKCANCEL = 1
Prelude.MB_ABORTRETRYIGNORE = 2
Prelude.MB_YESNOCANCEL = 3
Prelude.MB_YESNO = 4
Prelude.MB_RETRYCANCEL = 5
Prelude.MB_STATUS_OK = 1
Prelude.MB_STATUS_CANCEL = 2
Prelude.MB_STATUS_ABORT = 3
Prelude.MB_STATUS_RETRY = 4
Prelude.MB_STATUS_IGNORE = 5
Prelude.MB_STATUS_YES = 6
Prelude.MB_STATUS_NO = 7

function Prelude.alert(message, title, type)
  return reaper.ShowMessageBox(message, title or Config.DEFAULT_TITLE, type or Prelude.MB_OK)
end

function Prelude.log(message)
  reaper.ShowConsoleMsg(message .. "\n")
end

function Prelude.debugLog(message)
  if Config.DEBUG then
    Prelude.log(message)
  end
end

function Prelude.dump(obj)
  local t = type(obj)
  if t == "userdata" then
    return "[userdata]"
  elseif t == "table" then
    local s = "{ "
    local i = 0
    for k, v in pairs(obj) do
      local key
      if type(k) ~= "number" then
        key = "\"" .. k .. "\""
      else
        key = k
      end
      if i > 0 then
        s = s .. ", "
      end
      s = s .. "[" .. key .. "] = " .. Prelude.dump(v)
      i = i + 1
    end
    return s .. " }"
  elseif t == "string" then
    return "\"" .. obj .. "\""
  else
    return tostring(obj)
  end
end

return Prelude
