# Website

The page in `website/` presents Nook. It is online at https://nook.mehdioui.com, and also at https://nook-island.vercel.app.

## Idea

One sentence: "Let me watch a lesson while I write code." Visitors change either half, and the island and the work behind it change with it. It shows what Nook is for: doing a second thing without leaving the first.

The island on the first screen works. Its tabs open, and the sentence follows. Visitors can search for and play a video, browse a few made-up pages, change the song, paste a copied line into the work, drag files out and back, arrange the window behind it and flip switches. A click on the work closes it; the pointer or a click opens it again. Nothing typed there is sent or kept.

- **Goal:** someone who has never heard of Nook gets it on the first screen and can download it there.
- **Line:** "A home for your work. A shortcut to your flow. Closer, wherever you go." closes the page.
- **Length:** about five screens. Keep it short.
- **Pictures:** the Dark style, taken from the running app with made-up content. The video player and the browser are drawn. The screen behind the island is a plain frame, not a render of a MacBook.

## Approaches considered

| Approach | Why or why not |
| --- | --- |
| The sentence (chosen) | Shows why the notch matters, and one click is enough to understand it. |
| The desktop | The whole site as a Mac screen. Playful, but there is little room to explain. |
| The short page | Clear and safe, but close to what other notch apps have. |
| Rooms assembly (the first version) | Pieces of the app flew in as you scrolled. It was 36 screens long, with the download at the end. |

## What is on it

1. The sentence, with twelve things to do and four kinds of work, and the download.
2. All 86 features. Sixteen show at first; search, or show them all by room. The picture beside the list acts out the feature you pick or scroll to. The scenes are drawn, with made-up content. Fan control is left out because it needs a version signed with an Apple team.
3. The settings: a sidebar that opens pictures of twelve real pages.
4. Halo, with a ring to try, and the three styles. A page on the ring opens in the sentence or in the feature list.
5. The download again, privacy, how to open it the first time, and questions.

When a feature is added to `AppFeature`, add its line to the list in `index.html`, and its icon and scene to `features.js` under the same name. The page shows the plain list when scripts are off. The settings command below also writes `features.json`, with every feature, its room and the app's own words.

Vercel publishes the `website/` folder from `main`, so every merge updates the site. Other branches get a preview. `website/.vercelignore` keeps the picture tools out.

Once a release is notarized, remove the steps for the first launch.

## How it works

- Plain HTML, CSS and scripts. There is nothing to install or build. The typeface, Gabarito, comes from Google Fonts.
- `main.js` has the endings of the sentence. To add one, give it its words, its room, a line about it and a picture (`shot`) or a scene.
- `island.js` and `island.css` make the island work. Most pages are pictures of the app with buttons laid over them, placed in the app's points (a third of a picture's pixels). If a picture changes, check those places. The video player, the browser and the music controls are drawn. What reaches the screen behind it, such as pasting, files and windows, is the `desk` in `main.js`.
- `explorer.js` is the feature list. `features.js` and `scenes.css` are its icons and scenes.
- Without scripts, the page keeps its first sentence and a plain list of features. People who prefer less motion see each scene's last picture.

To see it, run this and open http://127.0.0.1:5180:

```bash
python3 -m http.server 5180 --bind 127.0.0.1 --directory website
```

To take the pictures again, use a development build, then prepare them:

```bash
Nook --site-pictures <folder> <sample files folder>
python3 website/tools/pictures.py <folder> website/media
```

The settings pictures have their own command. Run it with a throwaway home folder, so your own setup stays out of the pictures:

```bash
CFFIXED_USER_HOME=<empty folder> Nook --window-pictures <folder> settings
python3 website/tools/settings.py <folder> website/media
```
