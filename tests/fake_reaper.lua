local FakeReaper = {}

function FakeReaper.make()
  local me = {
    state = {
      imgui_version = "IMGUI-VERSION",
      projects = {
        {
            -- Project 0
            ext_state = {}
        }
      },
      undo_blocks = {},
      user_inputs = {}
    }
  }
  return {
    _getState = function() return me.state end,
    _setState = function(state) me.state = state end,
    AddMediaItemToTrack = function(tr, ...)
      assert(select("#", ...) == 0)
      local item = {
        id = math.random(1000000),
        params = {}
      }
      table.insert(tr.items, item)
      return item
    end,
    CountTrackMediaItems = function(track, ...)
      assert(select("#", ...) == 0)
      return #track.items
    end,
    CountTracks = function(proj, ...)
      assert(select("#", ...) == 0)
      return #assert(me.state.projects[proj + 1]).tracks
    end,
    GetSetMediaItemInfo_String = function(item, parmname, stringNeedBig, setNewValue, ...)
      assert(select("#", ...) == 0)
      if setNewValue then
        item.params[parmname] = stringNeedBig
        return true, stringNeedBig
      else
        return true, assert(item.params[parmname])
      end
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
    GetUserInputs = function(title, num_inputs, captions_csv, retvals_csv, ...)
      assert(select("#", ...) == 0)
      local key = string.format("%s|%s|%s|%s", title, num_inputs, captions_csv, retvals_csv)
      local Util = require("../ChordTrack/lib/util")
      local user_input = assert(me.state.user_inputs[key], string.format("GetUserInputs has no response for %s", key))
      user_input.called = user_input.called + 1
      local response = assert(user_input.responses[user_input.called])
      return true, response
    end,
    ImGui_GetVersion = function(...)
      assert(select("#", ...) == 0)
      return me.state.imgui_versions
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
    SetMediaItemInfo_Value = function(item, parmname, newvalue, ...)
      assert(select("#", ...) == 0)
      item.params[parmname] = newvalue
      return true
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
end

return FakeReaper
