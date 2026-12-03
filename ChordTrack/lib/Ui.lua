-- @noindex
-- @description ChordTrack: UI Functions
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

local Ui = {}

local TITLE = "ChordTrack Project Settings"
local CHORD_TRACK_NAME_LABEL = "Chord track"
local MIDI_TRACK_NAME_LABEL = "MIDI track"
local ALWAYS_PROMPT_TO_OVERWRITE_LABEL = "Always prompt to overwrite"
local LABELS = {
  CHORD_TRACK_NAME_LABEL,
  MIDI_TRACK_NAME_LABEL,
  ALWAYS_PROMPT_TO_OVERWRITE_LABEL
}

Ui.Status = {
  ACCEPTED = 0,
  ACCEPTED_UNCHANGED = 1,
  CLEAR = 2,
  CANCELLED = 3
}

function Ui.promptForProjectSettings(init_settings, on_done)
  local ctx = reaper.ImGui_CreateContext(TITLE)

  local window_open = true
  local result = {status = Ui.Status.CANCELLED}
  local chord_track_name = init_settings.chord_track_name
  local midi_track_name = init_settings.midi_track_name
  local always_prompt_to_overwrite = init_settings.always_prompt_to_overwrite
  local input_width = 220

  local function loop()
    local visible
    visible, window_open = reaper.ImGui_Begin(ctx, TITLE, window_open)

    if visible then
      local changed

      local widest_label = 0
      for _, label in ipairs(LABELS) do
        local width = reaper.ImGui_CalcTextSize(ctx, label)
        widest_label = math.max(widest_label, width)
      end

      local label_gap = 12
      local label_x = widest_label + label_gap

      reaper.ImGui_Text(ctx, CHORD_TRACK_NAME_LABEL)
      reaper.ImGui_SameLine(ctx, label_x)
      reaper.ImGui_SetNextItemWidth(ctx, input_width)
      changed, chord_track_name = reaper.ImGui_InputText(ctx, "##chord-track-name", chord_track_name)

      reaper.ImGui_Text(ctx, MIDI_TRACK_NAME_LABEL)
      reaper.ImGui_SameLine(ctx, label_x)
      reaper.ImGui_SetNextItemWidth(ctx, input_width)
      changed, midi_track_name = reaper.ImGui_InputText(ctx, "##midi-track-name", midi_track_name)

      reaper.ImGui_Text(ctx, ALWAYS_PROMPT_TO_OVERWRITE_LABEL)
      reaper.ImGui_SameLine(ctx, label_x)
      changed, always_prompt_to_overwrite = reaper.ImGui_Checkbox(ctx, "##always-prompt-to-overwrite", always_prompt_to_overwrite)

      if reaper.ImGui_Button(ctx, "OK") then
        window_open = false
        local status
        if chord_track_name == init_settings.chord_track_name and midi_track_name == init_settings.midi_track_name and always_prompt_to_overwrite == init_settings.always_prompt_to_overwrite then
          status = Ui.Status.ACCEPTED_UNCHANGED
        else
          status = Ui.Status.ACCEPTED
        end
        result = {
          status = status,
          chord_track_name = chord_track_name,
          midi_track_name = midi_track_name,
          always_prompt_to_overwrite = always_prompt_to_overwrite
        }
      end

      if reaper.ImGui_Button(ctx, "Clear") then
        window_open = false
        result = {status = Ui.Status.CLEAR}
      end
    end

    reaper.ImGui_End(ctx)

    if window_open then
      reaper.defer(loop)
    else
      on_done(result)
    end
  end

  loop()
end

return Ui
