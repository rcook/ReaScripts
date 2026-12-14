# Tempo Mapping

## Required dependencies

You are strongly encouraged to manage REAPER packages using [ReaPack][reapack]. This
package requires the following REAPER extension:

* [SWS/S&M][sws-snm]

## Recommended keyboard shortcuts

This is a good set of shortcuts for navigation and creating markers during
tempo mapping of a whole song:

| Shortcut           | Description                                                 | Type    |
| ---                | ---                                                         | ---     |
| _{_                | Loop points: Set start point                                | Default |
| _}_                | Loop points: Set end point                                  | Default |
| _Tab_              | Item navigation: Move cursor to next transient in items     | Default |
| _Shift+Tab_        | Item navigation: Move cursor to previous transient in items | Default |
| _[_                | Markers: Go to previous marker/project start                | Default |
| _]_                | Markers: Go to next marker/project end                      | Default |
| _Ctrl+Shift+[_     | Move edit cursor to start of current measure                | Custom  |
| _Ctrl+Shift+]_     | Move edit cursor to start of next measure                   | Custom  |
| _Ctrl+Shift+,_     | Move edit cursor back one beat                              | Custom  |
| _Ctrl+Shift+._     | Move edit cursor forward one beat                           | Custom  |
| _Ctrl+Alt+Shift+M_ | Options: Toggle metronome                                   | Custom  |
| _Alt+Shift+0_      | Script: rcook_Mark_Measure.lua                              | Custom  |
| _Alt+Shift+1_      | Script: rcook_Mark_Measure_1_4.lua                          | Custom  |
| _Alt+Shift+2_      | Script: rcook_Mark_Measure_2_4.lua                          | Custom  |
| _Alt+Shift+3_      | Script: rcook_Mark_Measure_3_4.lua                          | Custom  |
| _Alt+Shift+4_      | Script: rcook_Mark_Measure_4_4.lua                          | Custom  |
| _Alt+Shift+5_      | Script: rcook_Mark_Measure_5_4.lua                          | Custom  |
| _Alt+Shift+6_      | Script: rcook_Mark_Measure_6_8.lua                          | Custom  |

_Default_ shortcuts are factory-default REAPER keyboard bindings. You'll have to set up the _Custom_ using the _Actions_ window. The _Custom_ shortcuts listed here are just my personal preferences.

## Overview

* Enable _Editing Behavior_ \| _Transient detection_ \| _Tab through MIDI notes_
  * This is particularly useful if you have MIDI drums
  * _Tab_ and _Shift+Tab_ can then be used to easily move the edit cursor through the song's downbeats
* Navigate through song's measures, beats and transients using keyboard shortcuts
* Set the start of a measure using _{_ and the end using _}_
* Use `rcook_Mark_Measure.lua` et al to create tempo/time signature markers to turn this into a measure in the song's timeline

The mark and delete actions don't require any project setup. While they change the tempo map, they temporarily switch the project, media items and tempo envelope to the _Time_ timebase and make MIDI items ignore project tempo, so nothing in the project moves. Afterwards they restore your timebases, MIDI settings and item selection, so items in a _Beats_ timebase follow the new tempo map from then on.

That protection only applies while one of these actions is running. If you also plan to edit the tempo map by hand, for example by dragging tempo markers, first run `rcook_Tempo_Mapping_Set_Timebases.lua`. It permanently switches the project and its media items to _Time_ and makes MIDI items ignore project tempo, so hand edits don't move anything either.

[reapack]: https://reapack.com/
[sws-snm]: https://www.sws-extension.org
