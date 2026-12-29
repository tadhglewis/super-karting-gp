# Pictures for the page on Devs Listened

The cover and six screenshots, all drawn by the game at commit 6c06ea3. To put them on the page, run `node --env-file=.env.production <path>/set-pictures.mjs kerb-weight` with Node 22 or newer in `convex/` of a devslistened checkout.

To make them again, copy `tools/ad.gd` to `godot/test/` and see `tools/run.sh`. Each `.json` is one race and the moments to keep. The cover is 24 pictures of one moment while the karts move on, averaged by `tools/avg.py`, so the wheels and the kerb blur as in a photo.
