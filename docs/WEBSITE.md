# Website

The page in `website/` presents Nook. It is a first version with the opening and one room, and it isn't published.

## Idea

Pieces of the real app float around a glowing notch. Scrolling pulls each one into the tab of its room, the island opens, and the pieces that belong to the open page land in their exact places. The page takes the color of the room.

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

## Still to build

Now, Play, Desk and Mac, then Halo, styles, privacy, questions and the download. The download says "Coming soon" until there is a release.

## How it works

- Plain HTML, CSS and one script. There is nothing to install or build.
- `main.js` places every piece from the scroll position, so the scene also runs backwards.
- Phones, short windows and people who prefer less motion get the same words with still pictures.

To see it, run this and open http://127.0.0.1:5180:

```bash
python3 -m http.server 5180 --bind 127.0.0.1 --directory website
```

To take the pictures again, use a development build, then cut the pieces:

```bash
Nook --site-pictures <folder> <sample files folder>
python3 website/tools/pieces.py <folder> website/media
```
