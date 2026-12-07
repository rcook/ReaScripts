-- @noindex
-- @description String Functions
-- @author Richard Cook
-- @version 0.0

local SRC = debug.getinfo(1, "S").source
package.path = package.path .. ";" .. SRC:match([[^@?(.*[/\])[^/\]+$]]) .. "?.lua"
package.path = package.path .. ";" .. (SRC:match([[^@?(.*[/\])[^/\]+[/\][^/\]+$]]) or "") .. "shared/?.lua"

local StrUtil = {}

-- Splits s on every occurrence of delim, keeping empty fields: split("a,", ",") returns {"a", ""}
function StrUtil.split(s, delim)
  delim = delim or " "
  assert(#delim > 0, "delimiter must not be empty")
  local parts = {}
  local last_idx = 1
  while true do
    local start_idx, end_idx = s:find(delim, last_idx, true)
    if not start_idx then
      parts[#parts + 1] = s:sub(last_idx)
      return parts
    end
    parts[#parts + 1] = s:sub(last_idx, start_idx - 1)
    last_idx = end_idx + 1
  end
end

-- Removes leading and trailing whitespace
function StrUtil.trim(s)
  return s:match("^%s*(.-)%s*$")
end

function StrUtil.startsWith(s, prefix)
  return string.sub(s, 1, string.len(prefix)) == prefix
end

return StrUtil
