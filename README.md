<p align="center">
  <img src="docs/assets/readme/icon.png" width="128" alt="Nook app icon">
</p>

<h1 align="center">Nook</h1>

<p align="center">
  A Dynamic Island for the MacBook notch.<br>
  Music, timers, calendar, files and live activity, right where the camera sits.
</p>

<p align="center">
  <a href="#what-it-does">Features</a> ·
  <a href="#install">Install</a> ·
  <a href="#privacy">Privacy</a> ·
  <a href="#build-from-source">Build</a> ·
  <a href="#license-and-credit">License</a>
</p>

## What it does

Nook turns the dark area around the notch into a small, live surface. It stays out of the way until something is worth showing, and opens when you hover over it or click it.

- **Now playing.** Artwork, controls, scrubbing, lyrics and the queue for the player you use.
- **Timers.** Start a countdown from the island and watch it on the collapsed bar.
- **Calendar.** Your next event, with a reminder before it starts.
- **Files.** Drop files on the island to keep them close, then drag them out where you need them.
- **Clipboard.** Searchable history, kept on your Mac.
- **Live activity.** Downloads, long terminal commands and AI agent runs, with progress on the bar.
- **System.** Battery, charging, connected devices, keep awake and display brightness.
- **Styles.** Dark, Light or Glass for the open island, while the bar around the camera stays black.
- **Browser.** Look something up without leaving the island. It keeps its own logins, separate from Safari.
- **Video.** Drop in a video, search YouTube or paste a link, watch it in the island or full screen, and keep listening when it closes.
- **Keep open.** Pin the island and it stays until you unpin it.
- **Rooms.** Tabs beside the camera group the island’s pages: Now, Keep, Play, Desk and Mac. [How they work](docs/ROOMS.md).
- **Desk.** Window switcher and layouts, Dock previews, scroll and mouse button tools, a super key and a quit guard. Each one stays off until you turn it on.
- **Helpers.** Text snippets, plain paste, clean links, cut, rename and new files in Finder, and a disk image installer. They are off until you turn them on, as are the sound and display extras in Play and Mac.
- **Upkeep.** Clean caches, uninstall apps with their leftovers, update apps, stop a stuck process and more. Files are listed first and go to the Trash. Off until you turn it on.
- **Halo.** Hold Option-H for a ring of island pages around the pointer, point at one and let go to open it.
- **Quick tools.** Screenshots, screen recording, text recognition, a color picker, camera preview and a scratchpad.

## Install

Nook runs on macOS 14 or later on Apple Silicon. Download the disk image from the [latest release](https://github.com/ElhassaneMhd/nook-v4/releases/latest).

Nook does not have an Apple Developer ID yet, so Apple has not checked this download and macOS stops it the first time:

1. Open the disk image and drag Nook to Applications.
2. Open Nook. macOS says it could not check the app. Click Done, not Move to Trash.
3. Open System Settings, then Privacy & Security, and scroll down to the note about Nook. Click Open Anyway and confirm with your password.

You only do this once for each version. After an update, macOS may also ask you to grant Nook's permissions again. If you would rather not, [build it from source](#build-from-source).

## Privacy

Nook has no account, no analytics and no server of its own.

- Clipboard history, files and settings stay on your Mac.
- The Browser page connects to the sites you open, and searches go to DuckDuckGo. Its logins and cookies stay on your Mac.
- Screenshot and recording share links are switched off, because Nook runs no upload service.
- Feedback opens a new issue on GitHub in your browser. Nothing is sent from inside the app.
- Automatic updates are switched off until Nook has its own release feed.

[docs/PRIVACY.md](docs/PRIVACY.md) and [docs/PERMISSIONS.md](docs/PERMISSIONS.md) explain each permission Nook asks for and why.

## Build from source

```bash
git clone https://github.com/ElhassaneMhd/nook-v4.git
cd nook-v4
./build.sh            # builds build/stage/Nook.app
./build.sh --dev      # Nook (Developer), which installs beside Nook
./build.sh --test     # runs the full test suite
```

You need Xcode. Without a signing identity the app is signed ad hoc and tied to its bundle identifier, so macOS keeps your permissions across rebuilds. [CONTRIBUTING.md](CONTRIBUTING.md) has the details.

## When something misbehaves

[docs/TROUBLESHOOTING.md](docs/TROUBLESHOOTING.md) covers the common fixes. Report bugs and ideas on the [issue tracker](https://github.com/ElhassaneMhd/nook-v4/issues).

## License and credit

Nook is built on the source code of [Vorssaint](https://github.com/vorssaint/vorssaint-utils), an open source Mac utility by Vorssaint. Nook keeps its notch island and goes its own way from there. It is a separate project, not affiliated with or endorsed by Vorssaint.

The source is licensed under the [GPL 3.0 or later](LICENSE). The original code is copyright 2026 Vorssaint, and the copyright and license headers in each file are kept as they were. The Vorssaint name and logo are covered separately by its [trademark policy](TRADEMARKS.md). That is why Nook uses its own name, icon, bundle identifier, signing and update settings.
