local SRC = debug.getinfo(1, "S").source
package.path = package.path .. ";" .. SRC:match([[^@?(.*[/\])[^/\]+$]]) .. "?.lua"
package.path = package.path .. ";" .. (SRC:match([[^@?(.*[/\])[^/\]+[/\][^/\]+$]]) or "") .. "shared/?.lua"

local Prelude = require("lib/prelude")
local Maths = require("maths")
local StrUtil = require("lib/str_util")

-- https://www.reaper.fm/sdk/reascript/reascripthelp.html
-- https://deepwiki.com/reaper-oss/sws/3.2-snm_-functions
-- https://mespotin.uber.space/Ultraschall/Reaper_Api_Documentation.html#JS_Dialog_BrowseForOpenFiles
local FakeReaper = {}

local startsWith = StrUtil.startsWith

local MB_STATUS_OK = Prelude.MB_STATUS_OK
local PPQ = 1920

function FakeReaper.make(opts)
  local me = {
    obj = nil,
    state = {
      alert_messages = {},
      console_messages = {},
      error_messages = {},
      projects = {
        {
            -- Project 0
            ext_state = {},
            sws_config = {},
            tracks = {},
        }
      },
      undo_blocks = {},
      user_inputs = {}
    }
  }
  local obj = {
    _getState = function() return me.state end,
    _setState = function(state) me.state = state end,
    AddMediaItemToTrack = function(tr, ...)
      assert(select("#", ...) == 0)
      local take = { type = "audio", params = {} }
      local item = { type = "audio", params = {}, takes = { take }, active_take = take }
      table.insert(tr.items, item)
      return item
    end,
    APIExists = function(function_name, ...)
      assert(select("#", ...) == 0)
      return me.obj[function_name] ~= nil
    end,
    CountMediaItems = function(proj, ...)
      assert(select("#", ...) == 0)
      local project = assert(me.state.projects[proj + 1])
      local count = 0
      for _, track in ipairs(project.tracks) do
        count = count + #track.items
      end
      return count
    end,
    CountTakes = function(item, ...)
      assert(select("#", ...) == 0)
      return #item.takes
    end,
    CountTempoTimeSigMarkers = function(proj, ...)
      assert(select("#", ...) == 0)
      return 0
    end,
    CountTrackMediaItems = function(track, ...)
      assert(select("#", ...) == 0)
      return #track.items
    end,
    CountTracks = function(proj, ...)
      assert(select("#", ...) == 0)
      return #assert(me.state.projects[proj + 1]).tracks
    end,
    CreateNewMIDIItemInProj = function(track, starttime, endtime, qnIn, ...)
      assert(select("#", ...) == 0)
      assert(type(qnIn) == "boolean" and not qnIn)
      local take = { type = "midi", notes = {}, params = {} }
      local item = { type = "midi", starttime = starttime, endtime = endtime, takes = { take }, active_take = take }
      table.insert(track.items, item)
      return item
    end,
    GetItemStateChunk = function(item, str, isundo, ...)
      assert(select("#", ...) == 0)
      assert(str == "")
      assert(isundo)
      return true, item.rppxml_state
    end,
    GetActiveTake = function(item, ...)
      assert(select("#", ...) == 0)
      return assert(item.active_take)
    end,
    GetMediaItem = function(proj, itemidx, ...)
      assert(select("#", ...) == 0)
      assert(itemidx >= 0, string.format("invalid media item index %d", itemidx))
      local project = assert(me.state.projects[proj + 1])
      local idx = itemidx
      for i, track in ipairs(project.tracks) do
        if idx < #track.items then
          return assert(track.items[idx + 1])
        end
        idx = idx - #track.items
      end
      assert(false, string.format("media item with index %d not found", itemidx))
    end,
    GetMediaItemTake = function(item, tk, ...)
      assert(select("#", ...) == 0)
      return assert(item.takes[tk + 1])
    end,
    GetSetMediaItemInfo_String = function(item, parmname, stringNeedBig, setNewValue, ...)
      assert(select("#", ...) == 0)
      if setNewValue then
        item.params[parmname] = stringNeedBig
        return true, stringNeedBig
      else
        local value = assert(item.params[parmname])
        assert(type(value) == "string")
        return true, value
      end
    end,
    GetSetMediaItemTakeInfo_String = function(tk, parmname, stringNeedBig, setNewValue, ...)
      assert(select("#", ...) == 0)
      if setNewValue then
        tk.params[parmname] = stringNeedBig
        return true, stringNeedBig
      else
        local value = assert(tk.params[parmname])
        assert(type(value) == "string")
        return true, value
      end
    end,
    GetSet_LoopTimeRange2 = function(proj, isSet, isLoop, start, end_, allowautoseek, ...)
      assert(select("#", ...) == 0)
      return 100.0, 200.0
    end,
    GetProjExtState = function(proj, extname, key, ...)
      assert(select("#", ...) == 0)
      local project = me.state.projects[proj + 1]
      if not project then
        return 0, nil
      end
      local ext_values = project.ext_state[extname]
      if not ext_values then
        return 0, nil
      end
      local ext_value = ext_values[key]
      if not ext_value then
        return 0, nil
      end
      return 1, ext_value
    end,
    GetSetMediaTrackInfo_String = function(tr, parmname, stringNeedBig, setNewValue, ...)
      assert(select("#", ...) == 0)
      if setNewValue then
        tr.params[parmname] = stringNeedBig
        return true, stringNeedBig
      else
        return true, assert(tr.params[parmname])
      end
    end,
    GetTrack = function(proj, trackidx, ...)
      assert(select("#", ...) == 0)
      return assert(assert(me.state.projects[proj + 1]).tracks[trackidx + 1])
    end,
    GetMediaItemInfo_Value = function(item, parmname, ...)
      assert(select("#", ...) == 0)
      local value = assert(item.params[parmname])
      assert(type(value) == "number")
      return value
    end,
    GetTrackMediaItem = function(tr, itemidx, ...)
      assert(select("#", ...) == 0)
      return tr.items[itemidx + 1]
    end,
    GetTrackName = function(track, ...)
      assert(select("#", ...) == 0)
      local name = track.params["P_NAME"]
      if name then
        return true, name
      else
        return false, nil
      end
    end,
    GetUserInputs = function(title, num_inputs, captions_csv, retvals_csv, ...)
      assert(select("#", ...) == 0)
      local key = string.format("%s|%s|%s|%s", title, num_inputs, captions_csv, retvals_csv)
      local user_input = assert(me.state.user_inputs[key], string.format("GetUserInputs has no response for %s", key))
      user_input.called = user_input.called + 1
      local response = assert(user_input.responses[user_input.called])
      return true, response
    end,
    get_action_context = function(filename, sectionID, cmdID, mode, resolution, val, contextstr, ...)
      assert(select("#", ...) == 0)
      return true
    end,
    -- Deprecated: should use InsertTrackInProject instead
    InsertTrackAtIndex = function(idx, wantDefaults, ...)
      assert(select("#", ...) == 0)
      local flags
      if wantDefaults then
        flags = 1
      else
        flags = 0
      end
      table.insert(assert(me.state.projects[1]).tracks, idx + 1, {
        flags = flags,
        items = {},
        params = {}
      })
    end,
    InsertTrackInProject = function(proj, idx, flags, ...)
      assert(select("#", ...) == 0)
      table.insert(assert(me.state.projects[proj + 1]).tracks, idx + 1, {
        flags = flags,
        items = {},
        params = {}
      })
    end,
    Main_OnCommandEx = function(command, flag, proj, ...)
      assert(select("#", ...) == 0)
      -- TBD
    end,
    MIDI_GetPPQPosFromProjTime = function(take, projtime, ...)
      assert(select("#", ...) == 0)
      return projtime * PPQ
    end,
    MIDI_InsertNote = function(take, selected, muted, startppqpos, endppqpos, chan, pitch, vel, noSortIn, ...)
      assert(select("#", ...) == 0)
      assert(type(noSortIn) == "boolean" and noSortIn)
      table.insert(take.notes, {
        selected = selected,
        muted = muted,
        startppqpos = startppqpos,
        endppqpos = endppqpos,
        chan = chan,
        pitch = pitch,
        vel = vel
      })
      return true
    end,
    MIDI_Sort = function(take, ...)
      assert(select("#", ...) == 0)
      table.sort(take.notes, function(a, b)
        if a.startppqpos ~= b.startppqpos then return a.startppqpos < b.startppqpos end
        if a.pitch ~= b.pitch then return a.pitch < b.pitch end
        return true
      end)
    end,
    -- Are tbd0, tbd1 used for anything?
    -- Documentation says this function takes one argument only
    -- https://www.reaper.fm/sdk/reascript/reascripthelp.html#NamedCommandLookup
    NamedCommandLookup = function(command_name, tbd0, tbd1, ...)
      assert(select("#", ...) == 0)
      -- TBD
      return 12345678
    end,
    ReaScriptError = function(errmsg, ...)
      assert(select("#", ...) == 0)
      table.insert(me.state.error_messages, errmsg)
      if startsWith(errmsg, "!") then
        error(errmsg)
      end
    end,
    SelectAllMediaItems = function(proj, selected, ...)
      assert(select("#", ...) == 0)
      -- TBD
    end,
    SetMediaItemInfo_Value = function(item, parmname, newvalue, ...)
      assert(select("#", ...) == 0)
      item.params[parmname] = newvalue
      return true
    end,
    SetTempoTimeSigMarker = function(proj, ptidx, timepos, measurepos, beatpos, bpm, timesig_num, timesig_denom, lineartempo, ...)
      assert(select("#", ...) == 0)
      -- TBD
      return true
    end,
    ShowConsoleMsg = function(msg, ...)
      assert(select("#", ...) == 0)
      table.insert(me.state.console_messages, msg)
    end,
    ShowMessageBox = function(msg, title, type, ...)
      assert(select("#", ...) == 0)
      table.insert(me.state.alert_messages, string.format("%s|%s|%s", msg, title, type))
      return MB_STATUS_OK
    end,
    TakeIsMIDI = function(take, ...)
      assert(select("#", ...) == 0)
      return take.type == "midi"
    end,
    TimeMap2_timeToQN = function(proj, tpos, ...)
      assert(select("#", ...) == 0)
      return tpos * PPQ
    end,
    time_precise = function(...)
      assert(select("#", ...) == 0)
      return os.time()
    end,
    Undo_BeginBlock = function(...)
      assert(select("#", ...) == 0)
    end,
    Undo_EndBlock = function(descchange, extraflags, ...)
      assert(select("#", ...) == 0)
      table.insert(me.state.undo_blocks, {
        descchange = descchange,
        extraflags = extraflags
      })
    end,
    UpdateArrange = function(...)
      assert(select("#", ...) == 0)
    end,
    UpdateTimeline = function(...)
      assert(select("#", ...) == 0)
    end
  }

  opts = opts or {}

  if opts["reaimgui_installed"] then
    obj["ImGui_Begin"] = function(ctx, title, open, ...)
      assert(select("#", ...) == 0)
    end
    obj["ImGui_CreateContext"] = function(title, ...)
      assert(select("#", ...) == 0)
      return {}
    end
    obj["ImGui_End"] = function(ctx, ...)
      assert(select("#", ...) == 0)
    end
    obj["ImGui_GetVersion"] = function(...)
      assert(select("#", ...) == 0)
      return "REAIMGUI_VERSION"
    end
  end

  if opts["sws_installed"] then
    obj["SNM_GetIntConfigVarEx"] = function(proj, varName, errValue, ...)
      assert(select("#", ...) == 0)
      local project = me.state.projects[proj + 1]
      if not project then
        return errValue
      end
      local value = project.sws_config[varName]
      if not Maths.is_integer(value) then
        return errValue
      end
      return value
    end
    obj["SNM_SetIntConfigVarEx"] = function(proj, varName, newValue, ...)
      assert(select("#", ...) == 0)
      local project = me.state.projects[proj + 1]
      if not project then
        return false
      end
      project.sws_config[varName] = newValue
      return true
    end
  end

  if opts["js_reascript_api_installed"] then
    obj["JS_Dialog_BrowseForSaveFile"] = function(windowTitle, initialFolder, initialFile, extensionList, ...)
      assert(select("#", ...) == 0)
      error("notimpl")
    end
  end

  me.obj = obj

  return obj
end

return FakeReaper
