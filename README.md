# Leap

Instant switching for macOS. Leap replaces the slide animation when you move
between Spaces with a keyboard shortcut or a three-finger swipe, and when you switch to
an app on another Space.

Requires an Apple Silicon Mac with macOS 26.6 or later.

## Features

- **Arrow keys**: ⌃ ← / → by default, or ⌃⌥, ⌃⌘, ⌥⌘, ⌃⇧ with the arrows.
- **Number keys** (off by default): ⌃ 1 … 9 goes straight to that Space.
- With ⌃, Leap takes over the matching macOS shortcuts while it runs and restores
  them as they were when paused or quit; other modifier keys leave them untouched.
- **Three-finger swipe**: horizontal swipes switch instantly. Mission Control and App
  Exposé are not affected.
- **App switching**: when you switch to an app whose windows are on another Space,
  with ⌘ Tab, the Dock or any app switcher, Leap jumps there instantly. While it runs,
  Leap takes over the macOS "When switching to an application, switch to a Space with
  open windows" behavior and restores it when paused or quit; your setting is never
  changed.
- Space switching and app switching can be turned on and off separately.
- **Switch speed** (experimental): from instant to a short slide, for both.
- **Settings window**, optional menu bar icon with the current Space number, and Open
  at Login.

## Install

### Homebrew

```sh
brew install --cask leap-macos/tap/leap
```

### DMG

Download `Leap-<version>.dmg` from the
[releases](https://github.com/leap-macos/leap/releases), open it and drag
Leap to Applications.

### First launch

Leap is not notarized by Apple yet, so macOS blocks the first launch:

1. Open Leap. macOS says it cannot verify the app; close the message.
2. Open **System Settings → Privacy & Security**, scroll down and click **Open Anyway**
   next to the Leap message, then confirm.
3. Leap shows its welcome window. Click **Allow Accessibility…** and turn on Leap in
   **Privacy & Security → Accessibility**. Leap relaunches by itself.

Until the permission is granted, Leap changes nothing and the macOS shortcuts keep
working as usual.

## Update

Leap checks for updates once a day, installs them and restarts by itself in about a
second. Choose **Check for Updates…** in the menu bar icon to check now. In
**Settings → General** you can have Leap only tell you about new versions, or turn
the checks off.

With Homebrew, Leap updates itself like other self-updating apps, so a plain
`brew upgrade` skips it; `brew upgrade --greedy` includes it.

Leap 0.1.0 has no updater: replace it once with a newer version, by downloading the
DMG or with `brew upgrade --cask leap`.

## Uninstall

```sh
brew uninstall --cask leap          # add --zap to also remove settings
```

Or quit Leap from its menu and move `Leap.app` to the Trash. You can also remove
Leap from **Privacy & Security → Accessibility**.

## Troubleshooting

- **⌃ ← / → or ⌃ 1 … 9 do nothing, or switching to an app no longer changes Space, after
  Leap crashed**: Leap restores both when it quits, and a small watchdog process restores
  them even if Leap crashes or is force quit. If they still do not work, run:

  ```sh
  /Applications/Leap.app/Contents/MacOS/Leap restore-shortcuts
  ```

- **Leap asks for Accessibility again**: Leap removes its own outdated entry when it
  starts without the permission. Click **Allow Accessibility…** and turn Leap on again.
- **Spaces switch in an unexpected order**: turn off "Automatically rearrange Spaces
  based on most recent use" in **System Settings → Desktop & Dock**.

## Command line

The app binary also works as a small CLI:

```sh
/Applications/Leap.app/Contents/MacOS/Leap left | right       # switch one Space
/Applications/Leap.app/Contents/MacOS/Leap list               # "Space 2 of 4"
/Applications/Leap.app/Contents/MacOS/Leap restore-shortcuts  # restore the macOS ⌃ shortcuts and app Space switching
/Applications/Leap.app/Contents/MacOS/Leap version
```

## Development

See [DEVELOPMENT.md](DEVELOPMENT.md).

## License

[MIT](LICENSE). Updates are delivered with [Sparkle](https://sparkle-project.org)
(MIT); its license ships inside the app as `Sparkle-LICENSE.txt`.
