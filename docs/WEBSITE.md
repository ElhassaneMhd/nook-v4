# Website

The page in `website/` presents Nook. It isn't published yet.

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
2. Halo, with a ring to try. Its pages and the island's own tabs lead to their rooms.
3. The three styles, privacy, questions and the download, which says "Coming soon" until there is a release.

Before it goes online: link the download, and remove the `noindex` line in `index.html`.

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
