# Rooms

Nook's own layout. The island is one black frame around the camera with an inset panel, and its pages live in five rooms. A tab for each room sits beside the camera and joins the panel when its room is open.

| Room | What it holds |
| --- | --- |
| Now | Calendar, timer, notifications, AI agents, screen watch |
| Keep | Clipboard, files, captures, scratchpad, downloads, helpers |
| Play | Music, video, browser, app volumes, camera, sound |
| Desk | Windows, Dock, mouse, keyboard |
| Mac | Controls, system monitor, quick tools, display, upkeep |

## Rules

- A room shows its tab only while it has a page that is on. Desk appears with its first page.
- Opening a room returns to the page last used there, or to its first page.
- The order of pages set in Settings holds inside each room. The rooms themselves keep one order.
- The top row holds the tabs, search, keep-open and Settings. The row under it holds the room's pages and the open page's own controls.
- Every room has one color, used only on its open tab. It reads clearly on every style's panel.
- The frame, the top bar and the outer corners stay black in Dark and Light. Glass keeps its frosted body under a black bar.
- Tabs with no room for their names show their symbols. Without room beside the camera, the row moves below it.
- A width set by hand is kept.

## Windows

- Every window has the island's black frame and one inset panel. `NookFrame` holds the measures and colors.
- Settings and the welcome list features by room. `AppFeature.room` decides the room, and a test keeps it equal to the island's.
- The menu bar panel is black in every appearance. Settings and the welcome follow Light and Dark inside the panel.
- The capture and recorder windows use Keep's color.
- `NookIslandArt` draws the picture in the welcome and the tour. No picture files ship for them.
- `Nook --window-pictures <folder>` in a development build saves a picture of each window.

## Stages

1. The frame, the rooms and the pages Nook already has.
2. Desk: app switcher, window layouts, Dock tools, mouse, keyboard and quit guard. (22 features)
3. Keep, Play and display: snippets, plain paste, Finder tools, clean links, disk image installer, output switcher, preferred audio devices, music app blocker, extra brightness, Bluetooth off in sleep. (12 features)
4. Mac upkeep: quit apps, cleaning mode, cleaner, uninstaller, Homebrew, app updates, radial menu, wallpaper, stop a process, open ports. (10 features)
5. Settings, the menu bar panel, welcome, capture and recorder windows in the same look, and new artwork.

All five stages are done.

Every feature that returns starts turned off. Anything that removes files lists them first and moves them to the Trash. Emptying the Trash is permanent and asks again. A cleaning schedule, if you set one, moves only the safe finds and skips the list.
