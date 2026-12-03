-- @noindex
-- @description ChordTrack: Show/edit project settings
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
local Constants = require("lib/constants")
local ProjectProps = require("lib/project_props")
local Ui = require("lib/ui")
local Util = require("lib/util")

local debugLog = Util.debugLog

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
