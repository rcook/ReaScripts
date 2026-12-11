-- @noindex
-- @description ChordTrack: Show/edit project settings
-- @author Richard Cook
-- @version 0.0

local DIR = debug.getinfo(1, "S").source:match("^@?(.*[/\\])")
package.path = DIR .. "?.lua;" .. DIR .. "../shared/?.lua;" .. package.path

local Constants = require("lib.constants")
local Prelude = require("lib.prelude")
local ProjectProps = require("lib.project_props")
local Ui = require("lib.ui")

local debugLog = Prelude.debugLog

local function projectReaperMain()
  local props = ProjectProps.getProps() or Constants.DEFAULT_PROJECT_PROPS
  Ui.promptForProjectSettings(
    props,
    function(result)
      if result.status == Ui.Status.ACCEPTED then
        debugLog(string.format(
          "projectReaperMain: accepted: chord_track_name=%s, midi_track_name=%s, always_prompt_to_overwrite=%s",
          result.chord_track_name,
          result.midi_track_name,
          result.always_prompt_to_overwrite
        ))
        ProjectProps.setProps(result)
      elseif result.status == Ui.Status.ACCEPTED_UNCHANGED then
        debugLog(string.format(
          "projectReaperMain: accepted_unchanged: chord_track_name=%s, midi_track_name=%s, always_prompt_to_overwrite=%s",
          result.chord_track_name,
          result.midi_track_name,
          result.always_prompt_to_overwrite
        ))
        -- The dialog may be showing defaults that were never saved, so save them anyway (unchanged values are skipped)
        ProjectProps.setProps(result)
      elseif result.status == Ui.Status.CLEAR then
        debugLog("projectReaperMain: clear")
        ProjectProps.clearProps()
      elseif result.status == Ui.Status.CANCELLED then
        debugLog("projectReaperMain: cancelled")
      else
        error("projectReaperMain: not implemented")
      end
    end)
end

if reaper then
  projectReaperMain()
end
