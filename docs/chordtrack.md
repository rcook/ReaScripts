# ChordTrack

## Required dependencies

You are strongly encouraged to manage REAPER packages using [ReaPack][reapack]. This
package requires the following REAPER packages or extensions:

* [ReaImGui][reaimgui]

Scripts:

* `rcook_ChordTrack_Add.lua`: Add chords to chord track
* `rcook_ChordTrack_Dump.lua`: Dump chords in chord track (debugging)
* `rcook_ChordTrack_Project.lua`: Show/edit project settings
* `rcook_ChordTrack_Render.lua`: Render chords in chord track to MIDI track

## Chord names

Each item on the chord track holds one chord name in its item notes. *Render* turns each name into MIDI notes, with the root in octave 4 (`C` starts at middle C, MIDI note 60). Names it can't read are skipped, so that item renders as silence. Run *Dump* to see how each name was read.

A chord name is made up of:

1. **Root:** `A` to `G`, optionally followed by `#` or `b`, e.g. `C`, `F#`, `Bb`. A `b` straight after the root letter always belongs to the root: `Bb9` is a B♭ ninth chord and `Cb6` is a C♭ sixth chord.
2. **Quality** (optional; default is a major triad):

   | Quality | Examples |
   |---|---|
   | Triads | `C` or `Cmaj` (major), `Cm` or `Cmin` (minor), `Cdim`, `Caug`, `Csus2`, `Csus4` |
   | Sevenths | `C7`, `Cm7`, `Cmaj7` or `CM7`, `Cdim7`, `Cm7b5`, `C7sus2`, `C7sus4` |
   | Ninths and beyond | `C9`, `Cmaj9`, `Cm9`, `C9sus4`, `C13sus4` |

3. **Extensions** (optional): one or more of `2`, `6`, `b6`, `9`, `b9`, `#9`, `11`, `b11`, `#11`, `13`, `b13`, `#13`, or an `add` form: `add2`, `add4`, `add6`, `add9`, `add11`, `add13`. Extensions follow the quality directly, e.g. `C6`, `Cmaj7b9`, `C7#9`, `Cm7b9add13`, `C6add9`.
4. **Tensions in parentheses** (optional): extensions listed in brackets and added to the chord in front of them, separated by commas or spaces, e.g. `C7(b9)`, `C7(b9,#11)`, `C7(b9 #11)`, `Cm(add9)`.
5. **Bass note** (optional): `/` followed by a note, e.g. `C/E` or `Cmaj7 / G`. The bass note is placed below the chord.

### Adding a flat or sharp tension to a triad

Because a `b` after the root letter always means a flat root, `Bb9` can't mean "B plus a ♭9". Write that chord in one of these ways:

* `B(b9)` (parentheses)
* `Baddb9` or `Badd(b9)` (`add` followed by any extension)

The same applies to sharps when that reads more clearly, e.g. `Cadd#11` or `C(#11)`.

### Known limitations

* `C11` and `C13` currently add only the 11th or 13th to a major triad, without the ♭7. For dominant 11th and 13th chords write `C7(11)` or `C7(13)`.
* Not supported: power chords (`C5`), bare `sus` (`Csus`; write `Csus4`), altered fifths (`C7#5`, `C7b5`), `min` with a seventh (`Cmin7`; write `Cm7`), six-nine chords written with a slash (`C6/9`; write `C6add9`), and minor-major sevenths (`Cm(maj7)`).

[reaimgui]: https://github.com/cfillion/reaimgui
[reapack]: https://reapack.com/
