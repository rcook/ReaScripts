-- @noindex
-- @description String Functions
-- @author Richard Cook
-- @version 0.0

local SRC = debug.getinfo(1, "S").source
package.path = package.path .. ";" .. SRC:match([[^@?(.*[/\])[^/\]+$]]) .. "?.lua"
package.path = package.path .. ";" .. (SRC:match([[^@?(.*[/\])[^/\]+[/\][^/\]+$]]) or "") .. "shared/?.lua"

local StrUtil = {}

function StrUtil.split(s, delim)
  delim = delim or " "
  local parts = {}
  local last_idx = 1
  while true do
    local start_idx, end_idx = s:find(delim, last_idx, true)
    if not start_idx then
      if last_idx <= #s then
        parts[#parts + 1] = s:sub(last_idx)
      end
      return parts
    end
    parts[#parts + 1] = s:sub(last_idx, end_idx - 1)
    last_idx = end_idx + #delim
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
