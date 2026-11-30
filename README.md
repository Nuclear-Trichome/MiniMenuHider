# MiniMenuHider (macOS 15 Sequoia)

A tiny source-built menu-bar spacer for hiding AlDente's icon without modifying AlDente. Only the tiny AppKit app runs continuously; there are no shell loops or polling tasks.

## Install

1. Unzip this package on your Mac.
2. Open Terminal, drag the unzipped `MiniMenuHider` folder into Terminal after typing `cd `, then press Return.
3. Run `bash install.sh`.
4. If prompted for Command Line Tools, run `xcode-select --install`, then rerun `bash install.sh`.

The installer builds a native optimized Swift app on *your Mac*, ad-hoc signs it locally, installs it in `~/Applications/`, and creates a user LaunchAgent (no administrator privileges needed). It launches on login.

## Set up the icon positions

- On first launch, you will see a small `|` divider in the right-hand menu bar.
- Hold **Command** and drag the **AlDente icon to the left of `|`**. Keep icons you want visible to the right of `|`.
- Press **Control + Option + Command + H** to hide the separator and the icons to its left. Nothing is drawn on the separator when collapsed.
- Press the same shortcut to temporarily reveal the hidden items, and press it again to hide them.
- The collapsed/revealed state and separator position persist across restarts.

**Important:** Everything to the left of the divider is hidden, not just AlDente. For best results put AlDente farthest left among the icons you can rearrange. This relies on macOS's layout overflow behavior and may interact with the notch, system menu titles, and full-screen apps. It does not change AlDente's preferences or disable charging management.

## Memory footprint

No Electron, WebKit, screenshot capture, accessibility monitoring, or shell polling. The helper has one AppKit status item and one event-driven Carbon global hotkey. Actual RSS depends on your Mac. Once running, measure it with:

    ps -axo pid,%cpu,rss,comm | grep '[M]iniMenuHider'

`rss` is in KiB. Divide by 1024 for MiB. Don't assume its memory usage until you measure it.

## Control and recovery

- Reveal/hide: **Control + Option + Command + H**.
- Temporarily stop the app (everything becomes visible immediately):

      launchctl bootout "gui/$(id -u)/local.minimenuhider"

  It will start again on your next login, or you can restart now with:

      launchctl bootstrap "gui/$(id -u)" "$HOME/Library/LaunchAgents/local.minimenuhider.plist"

- Uninstall completely from the extracted folder: `bash uninstall.sh`.

If the shortcut is already used by another app, MiniMenuHider exits instead of hiding anything. Choose a different shortcut in `Sources/main.swift`, then rerun the installer.

## How it works and limitations

The helper creates one `NSStatusItem`. In setup/reveal mode, it's a 22-point bar containing `|`. In hide mode, it has no title or image and expands to a bounded width based on the widest connected display. macOS lays out status items to its left beyond the available menu-bar region. The app does *not* actually change another application's `NSStatusItem.isVisible` property. This is a space-displacement technique, not selective per-app hiding.

The status item is backed by a running application; there is no true zero-process way to keep it expanded. A large transparent status item can still occupy menu-bar hit-testing space. The spacer may not work reliably with every monitor/notch layout; test before leaving it enabled at login.

This source has been syntax-checked, but because the provided build environment is Linux rather than macOS, the Apple AppKit binary could not be compiled or tested here. `build.sh` performs the real compilation on your Mac.

## Files

- `Sources/main.swift`: all runtime logic, including the global hotkey.
- `Resources/Info.plist`: background (LSUIElement) app configuration.
- `build.sh`: optimized native build, local ad-hoc signature.
- `install.sh`: install and launch at login.
- `uninstall.sh`: stop and remove the helper.
