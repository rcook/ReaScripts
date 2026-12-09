-- @noindex
-- @description ChordTrack: Project property helpers
-- @author Richard Cook
-- @version 0.0

local Constants = require("lib.constants")
local Prelude = require("lib.prelude")

local ProjectProps = {}

local debugLog = Prelude.debugLog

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

function ProjectProps.setProps(props)
  setProp(Constants.EXT_CHORD_TRACK_NAME, props.chord_track_name)
  setProp(Constants.EXT_MIDI_TRACK_NAME, props.midi_track_name)
  setProp(Constants.EXT_ALWAYS_PROMPT_TO_OVERWRITE, props.always_prompt_to_overwrite)
  setProp(Constants.EXT_PIN_TRACKS, props.pin_tracks)
end

function ProjectProps.clearProps()
  clearProp(Constants.EXT_CHORD_TRACK_NAME)
  clearProp(Constants.EXT_MIDI_TRACK_NAME)
  clearProp(Constants.EXT_ALWAYS_PROMPT_TO_OVERWRITE)
  clearProp(Constants.EXT_PIN_TRACKS)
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

  -- Projects saved before this setting existed don't have it, so don't discard their other settings
  local pin_tracks = getProp(Constants.EXT_PIN_TRACKS)
  if pin_tracks == nil then
    pin_tracks = Constants.DEFAULT_PROJECT_PROPS.pin_tracks
  end

  return {
    chord_track_name = chord_track_name,
    midi_track_name = midi_track_name,
    always_prompt_to_overwrite = always_prompt_to_overwrite,
    pin_tracks = pin_tracks
  }
end

return ProjectProps
