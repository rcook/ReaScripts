-- @noindex
-- @description ChordTrack: UI Functions
-- @author Richard Cook
-- @version 0.0

local StrUtil = require("lib.str_util")

local Ui = {}

local trim = StrUtil.trim

if not reaper.ImGui_GetVersion then
  error("Missing dependency (ReaTeam Extensions | ReaImGui: ReaScript binding for Dear ImGui) - install using ReaPack")
end

local TITLE = "ChordTrack Project Settings"
local CHORD_TRACK_NAME_LABEL = "Chord track"
local MIDI_TRACK_NAME_LABEL = "MIDI track"
local ALWAYS_PROMPT_TO_OVERWRITE_LABEL = "Always prompt to overwrite"
local PIN_TRACKS_LABEL = "Pin tracks"
local EMPTY_NAME_MESSAGE = "Please enter both a chord track name and a MIDI track name."
local SAME_NAME_MESSAGE = "The chord track and the MIDI track must have different names."
local LABELS = {
  CHORD_TRACK_NAME_LABEL,
  MIDI_TRACK_NAME_LABEL,
  ALWAYS_PROMPT_TO_OVERWRITE_LABEL,
  PIN_TRACKS_LABEL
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
  local pin_tracks = init_settings.pin_tracks
  local input_width = 220
  local error_message = nil

  local function loop()
    local visible
    visible, window_open = reaper.ImGui_Begin(ctx, TITLE, window_open)

    if visible then
      local _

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
      _, chord_track_name = reaper.ImGui_InputText(ctx, "##chord-track-name", chord_track_name)

      reaper.ImGui_Text(ctx, MIDI_TRACK_NAME_LABEL)
      reaper.ImGui_SameLine(ctx, label_x)
      reaper.ImGui_SetNextItemWidth(ctx, input_width)
      _, midi_track_name = reaper.ImGui_InputText(ctx, "##midi-track-name", midi_track_name)

      reaper.ImGui_Text(ctx, ALWAYS_PROMPT_TO_OVERWRITE_LABEL)
      reaper.ImGui_SameLine(ctx, label_x)
      _, always_prompt_to_overwrite = reaper.ImGui_Checkbox(ctx, "##always-prompt-to-overwrite", always_prompt_to_overwrite)

      reaper.ImGui_Text(ctx, PIN_TRACKS_LABEL)
      reaper.ImGui_SameLine(ctx, label_x)
      _, pin_tracks = reaper.ImGui_Checkbox(ctx, "##pin-tracks", pin_tracks)

      if error_message then
        reaper.ImGui_Text(ctx, error_message)
      end

      if reaper.ImGui_Button(ctx, "OK") then
        local new_chord_track_name = trim(chord_track_name)
        local new_midi_track_name = trim(midi_track_name)
        -- Saving an empty name would delete its key, and then all the settings would be lost
        if new_chord_track_name == "" or new_midi_track_name == "" then
          error_message = EMPTY_NAME_MESSAGE
        elseif new_chord_track_name == new_midi_track_name then
          error_message = SAME_NAME_MESSAGE
        else
          window_open = false
          local status
          if new_chord_track_name == init_settings.chord_track_name and new_midi_track_name == init_settings.midi_track_name and always_prompt_to_overwrite == init_settings.always_prompt_to_overwrite and pin_tracks == init_settings.pin_tracks then
            status = Ui.Status.ACCEPTED_UNCHANGED
          else
            status = Ui.Status.ACCEPTED
          end
          result = {
            status = status,
            chord_track_name = new_chord_track_name,
            midi_track_name = new_midi_track_name,
            always_prompt_to_overwrite = always_prompt_to_overwrite,
            pin_tracks = pin_tracks
          }
        end
      end

      if reaper.ImGui_Button(ctx, "Clear") then
        window_open = false
        result = {status = Ui.Status.CLEAR}
      end

      -- ReaImGui >= 0.9: only call End when Begin returned true
      reaper.ImGui_End(ctx)
    end

    if window_open then
      reaper.defer(loop)
    else
      on_done(result)
    end
  end

  loop()
end

return Ui
