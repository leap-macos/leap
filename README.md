# Leap

Instant switching for macOS. Leap replaces the slide animation when you move
between Spaces with a keyboard shortcut or a three-finger swipe, and when you switch to
an app on another Space.

Requires an Apple Silicon Mac with macOS 26.6 or later.

## Features

- **Arrow keys**: ⌃⌥ ← / → by default, or ⌃⌘, ⌥⌘, ⌃⇧ with the arrows.
- **Number keys** (off by default): ⌃⌥ 1 … 9 goes straight to that Space.
- Leap never changes macOS settings or shortcuts: the macOS ⌃ ← / → and ⌃ 1 … 9
  keep working as usual, and quitting Leap leaves nothing to restore.
- **Three-finger swipe**: horizontal swipes switch instantly. Mission Control and App
  Exposé are not affected.
- **App switching**: when you switch to an app whose windows are on another Space,
  with ⌘ Tab, the Dock or any app switcher, Leap jumps there instantly. It needs
  "When switching to an application, switch to a Space with open windows" turned off in
  **System Settings → Desktop & Dock**; while it is on, macOS switches with its own
  animation and Leap stays out of the way. With it off, switching to an app only
  changes Space while Leap runs.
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
   **Privacy & Security → Accessibility**. Leap starts working right away.

Until the permission is granted, Leap does nothing.

## Update

Leap checks for updates once a day, installs them and restarts by itself in about a
second. Choose **Check for Updates…** in the menu bar icon to check now. In
**Settings → General** you can have Leap only tell you about new versions, or turn
the checks off.

With Homebrew, Leap updates itself like other self-updating apps, so a plain
`brew upgrade` skips it; `brew upgrade --greedy` includes it.

## Uninstall

```sh
brew uninstall --cask leap          # add --zap to also remove settings
```

Or quit Leap from its menu and move `Leap.app` to the Trash. You can also remove
Leap from **Privacy & Security → Accessibility**.

## Troubleshooting

- **⌃⌥ ← / → does nothing**: another app may already use that shortcut; Settings →
  Switching shows a warning then. Choose different modifier keys.
- **Switching to an app does not jump instantly**: turn off "When switching to an
  application, switch to a Space with open windows" in **System Settings → Desktop &
  Dock**.
- **Leap asks for Accessibility although it is turned on**: the entry is outdated.
  Remove Leap from **Privacy & Security → Accessibility** with the − button, then click
  **Allow Accessibility…** again.
- **Spaces switch in an unexpected order**: turn off "Automatically rearrange Spaces
  based on most recent use" in **System Settings → Desktop & Dock**.

## Command line

The app binary also works as a small CLI:

```sh
/Applications/Leap.app/Contents/MacOS/Leap left | right       # switch one Space
/Applications/Leap.app/Contents/MacOS/Leap list               # "Space 2 of 4"
/Applications/Leap.app/Contents/MacOS/Leap version
```

## Development

See [DEVELOPMENT.md](DEVELOPMENT.md).

## License

[MIT](LICENSE). Updates are delivered with [Sparkle](https://sparkle-project.org)
(MIT); its license ships inside the app as `Sparkle-LICENSE.txt`.
