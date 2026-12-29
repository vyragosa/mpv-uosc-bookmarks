# uosc Bookmarks

Press **F6** to save the current subtitle and its start time. Between lines,
F6 saves the exact moment you pressed the key. Press **F7** to search your
bookmarks and **Enter** to jump back.

**[Download ZIP for uosc 5.13.0](https://github.com/vyragosa/mpv-uosc-bookmarks/releases/latest/download/mpv-uosc-bookmarks.zip)** · [Key bindings](input.conf.example) · [Lua module](scripts/uosc/lib/bookmarks.lua)

<p align="center">
  <picture>
    <source media="(prefers-reduced-motion: reduce)" srcset="docs/list.jpg">
    <img src="docs/bookmarks.gif" width="800" alt="F6 saves a line and its translation. In the F7 list, searching for bridge and pressing Enter returns to 00:46.">
  </picture>
</p>

Searching for `bridge` brings back the line at **00:46** and the translation
saved with [Native Subtitle Hover](https://github.com/vyragosa/mpv-native-subtitle-hover).
[View the bookmark list](docs/list.jpg)

## Install on Windows

Requires mpv and **[uosc 5.13.0](https://github.com/tomasklaen/uosc/releases/tag/5.13.0)**.
The [mpv profile for Windows](https://github.com/vyragosa/mpv-config) already
includes bookmarks. Skip this patch if you use that profile.

1. Close mpv and extract the ZIP into a separate folder.
2. Open PowerShell in the extracted folder. The first command checks
   compatibility. The second backs up your files and installs the plugin
   in `%APPDATA%\mpv`.

   ```powershell
   powershell.exe -NoProfile -ExecutionPolicy RemoteSigned -File .\install.ps1 -CheckOnly
   powershell.exe -NoProfile -ExecutionPolicy RemoteSigned -File .\install.ps1
   ```

   For a portable player, add `-ConfigDir 'D:\mpv\portable_config'` to both
   commands, replacing the example path with your own.

3. Merge both lines from [input.conf.example](input.conf.example) into `input.conf`.
   Keep the full F6 binding. It captures the timestamp at the keypress, even if
   you seek immediately afterward. If `input.conf` does not exist, copy the
   example as `input.conf`.
4. Open a local video, press **F6**, then **F7**.

**Upgrading from 1.0.0 or 1.0.1** requires only steps 1 and 2. The installer
backs up the files it replaces. Your bindings and
`bookmarks.json` stay in place.

The [installer](install.ps1) applies a [patch](uosc-5.13.0.patch) to three
uosc files in memory, updates the [menu layout](menu-layout.patch) and
installs the bundled [timeline](scripts/uosc/elements/Timeline.lua).
It verifies [checksums](uosc-5.13.0.json) before writing any changes and stops
if it finds an incompatible version or local edits. Git is optional.

## Controls

| Key or gesture | Action |
|---|---|
| F6 | Save a line, a visible translation or a timestamp. |
| F7 | Open bookmarks for the current file. |
| Type in the list | Search subtitle text and saved translations. |
| Enter or click a marker | Jump to a bookmark and keep the current pause state. |
| Delete or click the trash icon | Remove the selected bookmark. Use Shift+Delete while searching. |
| Esc | Close the list. |

Hover over a teal marker to preview a bookmark. Click it to jump back.
With [thumbfast](https://github.com/po5/thumbfast), the seek time appears
directly below the thumbnail. The image and time move together to avoid
covering subtitles or a translation. In small windows, text and time take
priority. The tooltip skips chapter names that contain only a timestamp.
All chapters remain in the chapter list. Bookmarks also work without thumbfast.
Near the ends of the timeline, a small teal tick keeps the time readable.
The delete button moves inside the list when there is no room beside it.

<p align="center">
  <img src="docs/marker.jpg" width="800" alt="A bookmark at 00:46 shows the saved line, its translation and a thumbnail of the train while the lake scene stays on screen.">
</p>

The plugin accounts for subtitle delay when saving a line. When subtitles are
hidden, it saves the playback time. Repeated presses at the same position
create a single bookmark.

To save a translation, enable [Native Subtitle Hover](https://github.com/vyragosa/mpv-native-subtitle-hover).
Pick a word or press **F5** for the full line, then press **F6**. A bookmark
can hold several translations. You can search them offline. While word lookup
is on, the plugin reserves space above the controls for text subtitles. It
restores the original margin when you turn lookup off.

## Data and removal

`bookmarks.json` in the mpv configuration directory contains local file paths,
timestamps, saved subtitle text and translations. Keep this file private when
sharing your configuration. Deleting a bookmark leaves the video untouched.

To undo an upgrade, copy the `scripts` directory from the latest backup
back into your configuration folder. To uninstall, restore the `scripts` folder from the
first installation backup over the same version of uosc. Remove
`scripts/uosc/lib/bookmarks.lua` and the bindings you added. Keep
`bookmarks.json` if you want to retain your bookmarks.

## Source and licenses

- The [bookmarks module](scripts/uosc/lib/bookmarks.lua) and installer are
  [MIT licensed](LICENSE) by vyragosa.
- The changes to `main.lua`, `elements/Menu.lua` and `elements/Timeline.lua`
  build on [uosc 5.13.0](https://github.com/tomasklaen/uosc/tree/5.13.0).
  These files retain the [LGPL 2.1](licenses/uosc-LGPL-2.1.txt).
- `lib/fzy.lua` retains Seth Warn's [MIT notice](licenses/fzy-MIT.txt).
  The local change adds case-insensitive search for Russian text.
