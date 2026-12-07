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

-- Numbers first, then strings, then everything else
local KEY_TYPE_RANK = { number = 1, string = 2 }

local function compareKeys(a, b)
  local ta, tb = type(a), type(b)
  if ta ~= tb then
    local ra, rb = KEY_TYPE_RANK[ta] or 3, KEY_TYPE_RANK[tb] or 3
    if ra ~= rb then
      return ra < rb
    end
    return ta < tb
  end
  if ta == "number" or ta == "string" then
    return a < b
  end
  return tostring(a) < tostring(b)
end

local function dumpKey(k)
  if type(k) == "string" then
    return string.format("%q", k)
  end
  return tostring(k)
end

-- Formats obj as a string for debugging, with keys sorted so that the output is stable
function Prelude.dump(obj)
  local ancestors = {}

  local function dumpValue(value)
    local t = type(value)
    if t == "userdata" then
      return "[userdata]"
    elseif t == "string" then
      return string.format("%q", value)
    elseif t ~= "table" then
      return tostring(value)
    end

    if ancestors[value] then
      return "[cycle]"
    end
    ancestors[value] = true

    local keys = {}
    for k in pairs(value) do
      keys[#keys + 1] = k
    end
    table.sort(keys, compareKeys)

    local parts = {}
    for i, k in ipairs(keys) do
      parts[i] = "[" .. dumpKey(k) .. "] = " .. dumpValue(value[k])
    end

    ancestors[value] = nil
    return "{ " .. table.concat(parts, ", ") .. " }"
  end

  return dumpValue(obj)
end

return Prelude
