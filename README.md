# Pictures for the page on Devs Listened

The moving cover in `cover/` and nine screenshots. 04, 08 and 09 are drawn by the game at commit 6c06ea3 with the textures of `tools/cover/art`, the other six at df1818a with the plans in `tools/shots`. To put them on the page, run `node --env-file=.env.production <path>/set-pictures.mjs super-karting-gp` with Node 22 or newer in `convex/` of a devslistened checkout.

Four more wait in `screenshots-new/` until Tadhg says yes: Melbourne, San Francisco, Pittsburgh and New Castle, drawn by the game at 64d37e9 with the plans of the same names in `tools/shots`. Move them to `screenshots/` to put them on the page.

To make them again, copy `tools/ad.gd` to `godot/test/` and see `tools/run.sh`. Each `.json` is one race and the moments to keep. The old still cover, which the moving one opens on, is 24 pictures of one moment while the karts move on, averaged by `tools/avg.py`, so the wheels and the kerb blur as in a photo.

## The moving cover

One drive in about 9 seconds: it opens on the cover picture, goes round the kart into the helmet, and then the kart, hands and speed stay while the track, the hour and the weather change. It ends on a burst tyre. `tools/cover/render.sh <work folder> <godot 4.8> <ffmpeg>` draws it all and leaves `master.mkv`, and `cover.sh` in devslistened's `recording/` makes the four files of that, which go in `cover/`.

- `plan.py` lists the pieces: which race, from which moment, how long. `cover.gd` drives the camera and draws.
- The opening comes from commit 6c06ea3, like the cover picture, and the rest from df1818a, except Melbourne, which comes from b665eb5. `ending.py` looks for the moment of the ending on the machine that draws, where the kart backfires, slides round and bursts its tyres, and `moments.json` can move the others.
- `art/` has the textures with the name Super Karting GP, made by `rename.py`, for as long as the game's own still say the old name.
- `set-pictures.mjs super-karting-gp cover` puts only the cover on the page, and `screenshots` only those.
