# The soundtrack: release and Music Room

`tools/build_ost.sh` makes the whole release in `exports/soundtrack/`: 24 tagged MP3s, a cover and a track list.
Order and titles come from `data/soundtrack.json`, which the credits and the Music Room also read.
The Music Room appears on the title menu after any ending.

## Selling the soundtrack

Suno's terms (in effect from 3 September 2026, read on 31 December 2026 at suno.com/terms):

- On Pro and Premier, Suno assigns its rights in the songs to you, and its help pages list selling them.
- Commercial use covers only songs **downloaded by you through Suno's approved channels**. It lasts after the plan ends.
- Nothing there permits commercial use of a **Remix**.
- Songs made on the free plan are for personal use only.

This is a summary of part of a long document, not legal advice. Suno also says commercial rights don't
guarantee copyright protection.

Recorded: on 2026-12-04 the developer confirmed every Suno song was made on a paid plan with commercial use.

**Not confirmed yet. Don't release the soundtrack until both are:**

- [ ] Each song was downloaded from Suno on the paid plan. The terms don't say how they treat downloads from before 3 September 2026, and the files' tags date the songs from November 2025 to July 2026.
- [ ] None is a Remix (a cover, extension or remix of another song). Check "Wine Glass Empty" first: its original title ends in "(Synthed)".

The same two points matter for the game itself, which is sold with these songs in it.

## On Steam

1. Create a **Soundtrack** app attached to the game.
2. Upload `mp3/` as its MP3 depot (a ZIP works), and `cover.png` as the album cover.
3. Enter the titles and lengths from `tracklist.txt`. Artist: BAYERIAN.
4. In the description, say the music was created with Suno.

Steam's page doesn't give a cover size, so check it in the upload form. There's no lossless depot, because
the project only has MP3s. If Suno offers WAV downloads of these songs, those could fill one.
