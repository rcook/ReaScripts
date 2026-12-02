-- @noindex
-- @description ChordTrack: Project property helpers
-- @author Richard Cook
-- @version 0.0
-- @about
--  Lorem ipsum dolor sit amet, consectetur adipiscing elit. Nullam enim ante, condimentum in
--  maximus sed, pellentesque non est. Suspendisse sagittis justo eu tortor dignissim, non laoreet
--  lacus dictum. Aenean sodales ligula ante, id dapibus diam dapibus ac. Donec at dui consequat,
--  congue neque et, viverra ex. Integer eu massa quis sapien laoreet consequat ultrices quis
--  tortor. Fusce vel semper felis, at maximus mi. Nunc tellus elit, congue sed rhoncus vitae,
--  vestibulum vel sapien. Proin sapien est, commodo at commodo in, volutpat vitae leo. Maecenas
--  facilisis, quam sagittis pretium fringilla, mauris ex interdum dolor, sit amet ultrices dolor
--  odio vel tortor. Curabitur vestibulum lectus tincidunt felis fermentum malesuada. Aenean
--  commodo magna ac est fringilla, tempus ullamcorper eros mollis. Etiam sit amet mi arcu. Fusce
--  nec convallis metus. Nulla at tempus nisi, non varius mauris.

package.path = package.path .. ";" .. debug.getinfo(1, "S").source:match[[^@?(.*[\/])[^\/]-$]] .. "?.lua"
local Constants = require("lib/Constants")
local Util = require("lib/Util")

local debugLog = Util.debugLog
local split = Util.split

local ProjectProps = {}

local function toPropValue(obj)
  if obj == false then
    return Constants.FALSE_PROP_VALUE
  elseif obj == true then
    return Constants.TRUE_PROP_VALUE
  else
    return tostring(obj)
  end
end

local function fromPropValue(s)
  if s == Constants.FALSE_PROP_VALUE then
    return false
  elseif s == Constants.TRUE_PROP_VALUE then
    return true
  else
    return s
  end
end

local function setProp(key, value)
  local s = toPropValue(value)

  local result, old_value = assert(reaper.GetProjExtState(Constants.DEFAULT_PROJECT, Constants.EXT_SCRIPT_NAME, key))
  if result ~= 0 and old_value == s then
    debugLog(string.format("setProp: %s is unchanged (is %s)", key, value))
    return
  end

  if reaper.SetProjExtState(
    Constants.DEFAULT_PROJECT,
    Constants.EXT_SCRIPT_NAME,
    key,
    s)
  then
    if result == 0 then
      debugLog(string.format("setProp: %s set to %s (was not set)", key, s))
    else
      debugLog(string.format("setProp: %s set to %s (was %s)", key, s, old_value))
    end
  else
    debugLog("setProp: SetProjExtState failed")
  end
end

local function clearProp(key)
  local result, old_value = assert(reaper.GetProjExtState(Constants.DEFAULT_PROJECT, Constants.EXT_SCRIPT_NAME, key))
  if result == 0 then
    debugLog(string.format("clearProp: %s not defined", key))
    return
  end

  if reaper.SetProjExtState(
    Constants.DEFAULT_PROJECT,
    Constants.EXT_SCRIPT_NAME,
    key,
    "")
  then
    if result == 0 then
      debugLog(string.format("clearProp: %s cleared (was not set)", key))
    else
      debugLog(string.format("clearProp: %s cleared (was %s)", key, old_value))
    end
  else
    debugLog("clearProp: SetProjExtState failed")
  end
end

local function getProp(key)
  local result, s = assert(reaper.GetProjExtState(Constants.DEFAULT_PROJECT, Constants.EXT_SCRIPT_NAME, key))
  if result == 0 then
    debugLog(string.format("getProp: %s not defined", key))
    return nil
  end

  local value = fromPropValue(s)
  debugLog(string.format("getProp: %s is %s (raw %s)", key, value, s))
  return value
end

function ProjectProps.promptForProps()
  local is_ok, s = reaper.GetUserInputs(
    "Set Project ChordTrack Properties",
    3,
    "Chord track,MIDI track,Always prompt to overwrite",
    string.format("%s,%s,%s", Constants.DEFAULT_CHORD_TRACK_NAME, Constants.DEFAULT_MIDI_TRACK_NAME, Constants.DEFAULT_ALWAYS_PROMPT_TO_OVERWRITE),
    0)
  if not is_ok then
    debugLog("promptForProps: operation cancelled")
    return
  end

  local values = split(s, ",")
  assert(#values == 3)
  local always_prompt_to_overwrite = values[3] ~= "no"
  return values[1], values[2], always_prompt_to_overwrite
end

function ProjectProps.setProps(chord_track_name, midi_track_name, always_prompt_to_overwrite)
  setProp(Constants.EXT_CHORD_TRACK_NAME, chord_track_name)
  setProp(Constants.EXT_MIDI_TRACK_NAME, midi_track_name)
  setProp(Constants.EXT_ALWAYS_PROMPT_TO_OVERWRITE, always_prompt_to_overwrite)
end

function ProjectProps.clearProps()
  clearProp(Constants.EXT_CHORD_TRACK_NAME)
  clearProp(Constants.EXT_MIDI_TRACK_NAME)
  clearProp(Constants.EXT_ALWAYS_PROMPT_TO_OVERWRITE)
end

function ProjectProps.getProps()
  local chord_track_name = getProp(Constants.EXT_CHORD_TRACK_NAME)
  if chord_track_name == nil then
    return
  end

  local midi_track_name = getProp(Constants.EXT_MIDI_TRACK_NAME)
  if midi_track_name == nil then
    return
  end

  local always_prompt_to_overwrite = getProp(Constants.EXT_ALWAYS_PROMPT_TO_OVERWRITE)
  if always_prompt_to_overwrite == nil then
    return
  end

  return chord_track_name, midi_track_name, always_prompt_to_overwrite
end

return ProjectProps
