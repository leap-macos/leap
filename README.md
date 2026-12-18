# Blink

Instant Space switching for macOS. Blink replaces the slide animation when you move
between Spaces with a keyboard shortcut or a three-finger swipe, and when you switch to
an app on another Space.

Requires an Apple Silicon Mac with macOS 26.6 or later.

## Features

- **Arrow keys**: ⌃ ← / → by default, or ⌃⌥, ⌃⌘, ⌥⌘, ⌃⇧ with the arrows.
- **Number keys** (off by default): ⌃ 1 … 9 goes straight to that Space.
- With ⌃, Blink takes over the matching macOS shortcuts while it runs and restores
  them as they were when paused or quit; other modifier keys leave them untouched.
- **Three-finger swipe**: horizontal swipes switch instantly. Mission Control and App
  Exposé are not affected.
- **App switching**: when you switch to an app whose windows are on another Space,
  with ⌘ Tab, the Dock or any app switcher, Blink jumps there instantly.
- Space switching and app switching can be turned on and off separately.
- **Switch speed** (experimental): from instant to a short slide, for both.
- **Settings window**, optional menu bar icon with the current Space number, and Open
  at Login.

## Install

### Homebrew

```sh
brew install --cask blink-macos/tap/blink
```

### DMG

Download `Blink-<version>.dmg` from the
[releases](https://github.com/blink-macos/blink/releases), open it and drag
Blink to Applications.

### First launch

Blink is not notarized by Apple yet, so macOS blocks the first launch:

1. Open Blink. macOS says it cannot verify the app; close the message.
2. Open **System Settings → Privacy & Security**, scroll down and click **Open Anyway**
   next to the Blink message, then confirm.
3. Blink shows its welcome window. Click **Allow Accessibility…** and turn on Blink in
   **Privacy & Security → Accessibility**. Blink relaunches by itself.

Until the permission is granted, Blink changes nothing and the macOS shortcuts keep
working as usual.

## Update

Blink checks for updates once a day, installs them and restarts by itself in about a
second. Choose **Check for Updates…** in the menu bar icon to check now. In
**Settings → General** you can have Blink only tell you about new versions, or turn
the checks off.

With Homebrew, Blink updates itself like other self-updating apps, so a plain
`brew upgrade` skips it; `brew upgrade --greedy` includes it.

Blink 0.1.0 has no updater: replace it once with a newer version, by downloading the
DMG or with `brew upgrade --cask blink`.

## Uninstall

```sh
brew uninstall --cask blink          # add --zap to also remove settings
```

Or quit Blink from its menu and move `Blink.app` to the Trash. You can also remove
Blink from **Privacy & Security → Accessibility**.

## Troubleshooting

- **⌃ ← / → or ⌃ 1 … 9 do nothing after Blink crashed**: Blink restores the macOS shortcuts
  when it quits normally. After a crash, run:

  ```sh
  /Applications/Blink.app/Contents/MacOS/Blink restore-shortcuts
  ```

- **Blink asks for Accessibility again**: Blink removes its own outdated entry when it
  starts without the permission. Click **Allow Accessibility…** and turn Blink on again.
- **Spaces switch in an unexpected order**: turn off "Automatically rearrange Spaces
  based on most recent use" in **System Settings → Desktop & Dock**.

## Command line

The app binary also works as a small CLI:

```sh
/Applications/Blink.app/Contents/MacOS/Blink left | right       # switch one Space
/Applications/Blink.app/Contents/MacOS/Blink list               # "Space 2 of 4"
/Applications/Blink.app/Contents/MacOS/Blink restore-shortcuts  # restore the macOS ⌃ shortcuts
/Applications/Blink.app/Contents/MacOS/Blink version
```

## Development

See [DEVELOPMENT.md](DEVELOPMENT.md).

## License

[MIT](LICENSE). Updates are delivered with [Sparkle](https://sparkle-project.org)
(MIT); its license ships inside the app as `Sparkle-LICENSE.txt`.
