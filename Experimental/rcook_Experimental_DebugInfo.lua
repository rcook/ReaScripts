-- @noindex
-- @description Show debugging information
-- @author Richard Cook
-- @version 0.0
--[[ @about
===== BEGIN: EXAMPLE OUTPUT =====
lua_version=Lua 5.4
resource_path=/Users/USER/Library/Application Support/REAPER
source=@/Users/USER/me/ReaScripts/Experimental/rcook_Experimental_DebugInfo.lua
#action_context=8
  action_context[1]=true [boolean]
  action_context[2]=/Users/USER/me/ReaScripts/Experimental/rcook_Experimental_DebugInfo.lua [string]
  action_context[3]=0 [number]
  action_context[4]=56158 [number]
  action_context[5]=0 [number]
  action_context[6]=127 [number]
  action_context[7]=63.0 [number]
  action_context[8]=key::0 [string]
#package_paths=6
  package.path[1]=/usr/local/share/lua/5.4/?.lua
  package.path[2]=/usr/local/share/lua/5.4/?/init.lua
  package.path[3]=/usr/local/lib/lua/5.4/?.lua
  package.path[4]=/usr/local/lib/lua/5.4/?/init.lua
  package.path[5]=./?.lua
  package.path[6]=./?/init.lua
#package.loaded=0
===== END: EXAMPLE OUTPUT =====

===== BEGIN: EXAMPLE OUTPUT =====
lua_version=Lua 5.4
resource_path=C:\Users\USER\AppData\Roaming\REAPER
source=@C:\Users\USER\AppData\Roaming\REAPER\Scripts\rcook-reascripts\Experimental\rcook_Experimental_DebugInfo.lua
#action_context=8
  action_context[1]=true [boolean]
  action_context[2]=C:\Users\USER\AppData\Roaming\REAPER\Scripts\rcook-reascripts\Experimental\rcook_Experimental_DebugInfo.lua [string]
  action_context[3]=0 [number]
  action_context[4]=56133 [number]
  action_context[5]=0 [number]
  action_context[6]=127 [number]
  action_context[7]=63.0 [number]
  action_context[8]=key::0 [string]
#package_paths=8
  package.path[1]=C:\Program Files\REAPER (x64)\lua\?.lua
  package.path[2]=C:\Program Files\REAPER (x64)\lua\?\init.lua
  package.path[3]=C:\Program Files\REAPER (x64)\?.lua
  package.path[4]=C:\Program Files\REAPER (x64)\?\init.lua
  package.path[5]=C:\Program Files\REAPER (x64)\..\share\lua\5.4\?.lua
  package.path[6]=C:\Program Files\REAPER (x64)\..\share\lua\5.4\?\init.lua
  package.path[7]=.\?.lua
  package.path[8]=.\?\init.lua
#package.loaded=0
===== END: EXAMPLE OUTPUT =====
]]

local clear = reaper.ClearConsole

local function print(s)
  reaper.ShowConsoleMsg(s .. "\n")
end

local function split(s, delimiter)
  local parts = {}
  for part in s:gmatch("([^" .. delimiter .. "]+)") do
    parts[#parts + 1] = part
  end
  return parts
end

clear()

print(string.format("lua_version=%s", _VERSION))
print(string.format("resource_path=%s", reaper.GetResourcePath()))
print(string.format("source=%s", debug.getinfo(1, "S").source))

local action_context = {reaper.get_action_context()}
print(string.format("#action_context=%d", #action_context))
for i = 1, #action_context do
  print(string.format("  action_context[%d]=%s [%s]", i, action_context[i], type(action_context[i])))
end

local package_paths = split(package.path, ";")
print(string.format("#package_paths=%d", #package_paths))
for i = 1, #package_paths do
  print(string.format("  package.path[%d]=%s", i, package_paths[i]))
end

-- package.loaded is keyed by module name, so # does not count it
local loaded_names = {}
for name, _ in pairs(package.loaded) do
  loaded_names[#loaded_names + 1] = tostring(name)
end
table.sort(loaded_names)
print(string.format("#package.loaded=%d", #loaded_names))
for _, name in ipairs(loaded_names) do
  print(string.format("  package.loaded[%s] [%s]", name, type(package.loaded[name])))
end
