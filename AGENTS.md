# Nook

Use **Nook** as the macOS app name. Nook is a notch island for the MacBook. It is a standalone project built on Vorssaint's GPL source, keeping its Dynamic Island and the code that island uses.

## Rules from the Vorssaint source

- Keep the LICENSE file and every `SPDX-License-Identifier` and `Copyright (C) 2026 Vorssaint` header as they are. New files may add their own copyright line.
- Follow TRADEMARKS.md. Never use the Vorssaint name, logo, icon, bundle identifier, signing identity, update feed or web services in the app or its materials. Credit Vorssaint only as the source Nook is built on, in the README.
- The bundle identifier is `com.elhassanemhd.Nook`, and `com.elhassanemhd.Nook.dev` for the Developer build.
- Never delete, rename, stop or modify a Vorssaint install. It may run beside Nook.
- Nook has its own history. Do not add Vorssaint as a remote or describe Nook as a fork.

## Privacy

- Nook runs no server. Keep `ScreenshotSharingSupport.hasServer` and `UpdateService.isEnabled` false until Nook has its own sharing service and release feed.
- Feedback opens a GitHub issue in the browser. Do not post data from inside the app.

## Build and test

- `./build.sh` builds `build/stage/Nook.app`. `./build.sh --dev` builds the Developer variant. `./build.sh --test` runs the whole suite, and it must pass before a change is done.
- `Tests/generate_sources.py` copies production method bodies into the tests. When you change one of those methods, rerun the suite.

## Project conventions

- Use the user's configured Git identity. Keep commits, pull requests, release notes and project materials free of assistant attribution, signatures and credit trailers.
- Name branches `develop/<version>`.
