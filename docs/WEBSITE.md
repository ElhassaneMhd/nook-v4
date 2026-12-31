# Website

The page in `website/` presents Nook. It is online at https://nook.mehdioui.com, and also at https://nook-island.vercel.app.

## Idea

Pieces of the real app float around a glowing notch. Scrolling pulls each one into the tab of its room, the island opens, and the pieces that belong to the open page land in their exact places. The page takes the color of the room, then makes way for the next one.

- **Goal:** someone who has never heard of Nook understands the five rooms and wants to try it.
- **Headline:** "A home for your work. A shortcut to your flow. Closer, wherever you go."
- **Not on the page:** a drawn or rendered MacBook. Apple's rules for its products don't allow 3D renders.
- **Pictures:** the Dark style, taken from the running app with made-up content.

## Approaches considered

| Approach | Why or why not |
| --- | --- |
| Rooms assembly (chosen) | Shows how much Nook does, and the text stays sharp. |
| Fly into the notch | The strongest opening, but features are hard to read while the camera moves. |
| Liquid island | The most artistic, but it shows the least of the app. |

## What is on it

1. The opening, then seven pages in the app's order: Calendar and AI Agents in Now, Clipboard and Files in Keep, Now Playing in Play, Windows in Desk, Upkeep in Mac.
2. The video player and the browser: one island acts out eight uses, by scrolling or picking. `watch.js` has the scenes and `index.html` their words.
3. Halo, with a ring to try. Its pages and the island's own tabs lead to their rooms.
4. Everything Nook can do: scroll through all of them while the panel stays in view, or pick a room and a feature. A small scene shows each one working. There is a search field. The scenes are drawn, with made-up content. Fan control is left out because it needs a version signed with an Apple team.
5. The settings: a sidebar that opens pictures of twelve real pages.
6. The three styles, privacy, questions and the download, which links to the latest release on GitHub and explains the first launch.

When a feature is added to `AppFeature`, add its line to the list in `index.html`, and its icon and scene to `features.js` under the same name. The page shows the plain list when scripts are off. The settings command below also writes `features.json`, with every feature, its room and the app's own words.

Vercel publishes the `website/` folder from `main`, so every merge updates the site. Other branches get a preview. `website/.vercelignore` keeps the picture tools out.

Once a release is notarized, remove the steps for the first launch.

## How it works

- Plain HTML, CSS and one script. There is nothing to install or build.
- `main.js` places every piece from the scroll position, so the scene also runs backwards.
- To add a page, give `pieces.py` its boxes, `main.js` its moves and `index.html` its words. The scene grows by itself.
- Phones, short windows and people who prefer less motion get the same words with still pictures.

To see it, run this and open http://127.0.0.1:5180:

```bash
python3 -m http.server 5180 --bind 127.0.0.1 --directory website
```

To take the pictures again, use a development build, then cut the pieces. `pieces.py` says which extra pictures it needs. Add `pages=music` at the end to take only some pages:

```bash
Nook --site-pictures <folder> <sample files folder>
python3 website/tools/pieces.py <folder> website/media
```

The settings pictures have their own command. Run it with a throwaway home folder, so your own setup stays out of the pictures:

```bash
CFFIXED_USER_HOME=<empty folder> Nook --window-pictures <folder> settings
python3 website/tools/settings.py <folder> website/media
```
