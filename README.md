# Pictures for the page on Devs Listened

The cover and six screenshots, all drawn by the game at commit 6c06ea3. To put them on the page, run `node --env-file=.env.production <path>/set-pictures.mjs kerb-weight` with Node 22 or newer in `convex/` of a devslistened checkout.

To make them again, copy `tools/ad.gd` to `godot/test/` and see `tools/run.sh`. Each `.json` is one race and the moments to keep. The cover is 24 pictures of one moment while the karts move on, averaged by `tools/avg.py`, so the wheels and the kerb blur as in a photo.

## The moving cover

One drive in about 9 seconds: it opens on the cover picture, goes round the kart into the helmet, and then the kart, hands and speed stay while the track, the hour and the weather change. It ends on a burst tyre. `tools/cover/render.sh <work folder> <godot 4.8> <ffmpeg>` draws it all and leaves `master.mkv`, and `cover.sh` in devslistened's `recording/` makes the four files of that, which go in `cover/`.

- `plan.py` lists the pieces: which race, from which moment, how long. `cover.gd` drives the camera and draws.
- The opening comes from commit 6c06ea3, like the cover picture, and the rest from 940f256.
- `art/` has the textures with the name Super Karting GP, made by `rename.py`, for as long as the game's own still say the old name.
- `set-pictures.mjs kerb-weight cover` puts only the cover on the page.
