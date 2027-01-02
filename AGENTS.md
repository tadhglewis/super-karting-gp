# Working on this game

A Godot 4.8 kart racing game that is exported for browsers. The code is in `godot/game`, and each file says at its top what it does. [docs/physics.md](docs/physics.md) explains how the kart works.

## Check a change quickly

- `npm run build` takes under a minute after the first time, and half a minute more for each track that changed. It makes `dist`, and stops at a script that doesn't work.
- Players don't get the files in `art/`, `models/` and `world/`, but smaller ones that `tools/small.gd` makes of them during the build. `game/packed.gd` reads those, or the originals where there are none, as in the tests. Load a picture with `World.tex` and a model with `Packed.model`, never with `load`.
- `npm test` takes one to three minutes: a whole race, hits between players, and what can happen in an online room. Run it once, at the end.
- Before that, run only what your change touches. Every test says at its top how to run it. `G` is `godot`, or the path to your own Godot 4.8:

| Change | Test, from the folder `godot` |
|---|---|
| Computer drivers, hits, flags, penalties: `race.gd`, `driver.gd`, `temper.gd` | `$G --headless -s test/race.gd -- 3 0 2 8` |
| A computer driver that spun on a hill: `steer_to()` and `speed_to()` in `driver.gd` | `$G --headless -s test/uphill.gd` |
| How good each bot is, and how a race unfolds: `craft.gd`, `_script()` and `_think()` in `race.gd` | `$G --headless -s test/craft.gd`, and `test/field.gd -- 5 2 3 0`, which says how far apart they are, whether you can win, and how often they hit each other. Compare it with main |
| The way home after the finish, and how the engine sounds on it: `go_home()` in `driver.gd` | `$G --headless -s test/home.gd` |
| The engine where something else holds your speed: `_limits()` in `kart_sim.gd`, `top` in `driver.gd`, the pit lane in `race.gd` | `$G --headless -s test/held.gd`. Nothing may stay on one note |
| The safety kart: `safety.gd` | `$G --headless -s test/safetyhit.gd`, and `test/net/rooms.gd -- safety` |
| How the kart drives: `kart_sim.gd` | `$G --headless --fixed-fps 60 -s test/gears.gd`, and `test/laps.gd` |
| How easily a kart tips over on a kerb: `TIPS` and `LEANS_OUT` in `kart_sim.gd` | `$G --headless -s test/flip.gd`, and `-- mooresville 350 all` for every driving style. It must stay possible, but rare, and steering back must save it |
| What the steering help does with your gas in a corner: `_feed` in `controls.gd` | `$G --headless -s test/turn.gd` |
| The driver's hands on the wheel and the gear lever: `_arm()`, `_feel()` and what follows in `kart_view.gd` | `$G --headless --fixed-fps 60 -s test/hold.gd`, and `test/grip.gd` for the lever. Pictures, also of a real lap: `test/hold.gd`'s top says how |
| Gears, and the hand on the lever, where something else holds your speed: `_gears()` in `kart_view.gd`, `settle()` in `kart_sim.gd`, `_roll()` in `race.gd` | `$G --headless -s test/holdshift.gd`. Every gear has its pull |
| Pit stops: `pit_lane.gd`, `pit_boxes.gd` | `$G --headless -s test/pits.gd`. Pictures of a real stop: `test/realstop.gd`. One new tyre, with the real key or finger: `test/stop.gd` |
| What the pits do to a kart, the green to hit, tyre wear and fuel: `_plan()`, `tap()` and `rate()` in `race.gd` | `$G --headless -s test/wear.gd` |
| When bots come in for rain tyres or slicks, and when you are told to: `_sky_stop()` in `race.gd`, `gain()` and `swap()` in `weather.gd` | `$G --headless -s test/sky.gd`, and with numbers, such as `-- 8 0 0 4`, for who was right and what a stop costs |
| Hot tyres, what the ground does to them, and a tyre that got a knock: `_tyres()` and `_strain()` in `kart_sim.gd` | `$G --headless -s test/heat.gd`, and `test/burst.gd`. Then `test/field.gd` says how often the computer drivers have a hot tyre |
| How a torn or burst tyre looks: `rags.gd`, `tread()` in `wreck.gd`, the burst parts of `tyre.gdshader` | `$G --headless -s test/rags.gd`. Pictures: `test/tyres.gd -- <folder> burst 3`, and with `wet` after it |
| Campaign and championships: `season.gd` | `$G --headless -s test/season.gd` |
| What is saved: `saves.gd`, `save()` in `main.gd` | `$G --headless --fixed-fps 60 -s test/saves.gd` |
| Qualifying: `qualifying.gd` | `$G --headless --fixed-fps 60 -s test/quali.gd -- 8 1` |
| What makes a lap not count, and what you hear and see about it: `spoil()` and `_wheels_out()` in `race.gd`, `_lap()` in `main.gd` | `$G --headless --fixed-fps 60 -s test/deleted.gd`, and `test/edge.gd`, which runs along the kerbs of every track |
| Menus: `menu.gd` and the pages in `main.gd`, `season_pages.gd` | `$G --headless --fixed-fps 60 -s test/menu.gd -- phone,upright,desk,hands`. The test's top lists the other screens |
| Who is in a room, on its page and behind it: `lineup.gd` | `$G --headless --fixed-fps 60 -s test/lineup.gd`. Pictures: `ROOM=5 $G --fixed-fps 60 -s test/phones.gd -- <folder> desk,big,big_up room` |
| Who says what, and when: `talk.gd`. The lines themselves: `tools/script.py`, which writes `voice/script.json` | `$G --headless --fixed-fps 60 -s test/talk.gd -- 4 0 7 2` prints everything said in a race. Read it: does it make sense, is it fun? The test's top says how to make more go wrong |
| Who is angry with whom, and what they do about it: `temper.gd` | `$G --headless -s test/feud.gd` for two bots who fall out with each other, `test/revenge.gd` for those I hit |
| The clips, and what waits while the race is paused: `sound.gd` | `$G --headless -s test/pause.gd` |
| The names over the karts: `_name_them()` in `hud.gd`. The shapes of a wheel from near and far: `_hubbed()` in `kart_view.gd` | `$G --headless --fixed-fps 60 -s test/names.gd` |
| The view from behind the kart, and how it leans on hills: `_camera()` in `main.gd`, `climb()` and `lean()` in `track.gd` | `$G --headless --fixed-fps 60 -s test/hills.gd`, also with `TRACK=melbourne` before it. The test's top says how to take pictures |
| The map in the corner: `minimap.gd` | `$G --headless --fixed-fps 60 -s test/minimap.gd`. The test's top says how to take pictures |
| Playing online: `net.gd`, `far_kart.gd` | `$G --headless -s test/net/rooms.gd -- friends`, and `late`, `drop`, `finish`, `away`, `host`, `lobby`, `public`, `cheat`, `late_cheat`, `shortcut`. `test/net/after.gd` shows how others look after a hit |

## Rules

- **It must stay fast on phones.** Nothing may be loaded, or drawn in a new way for the first time, during a race: the picture stands still while a graphics program is built. `picture.gd` prepares everything behind the loading screen, so a new material, light or effect has to be shown there too.
- Things that stand about in numbers share one mesh and one material. Few draws matter more than few triangles.
- Every browser drives its own kart. What others must know goes through `net.gd`. If you change what is sent, raise `VERSION` there, so that old and new pages don't meet in a room.
- The player's save is one piece, `{kart, season, laps}`: our site keeps it, on their account too. Only `game/site.gd` talks to the site, and the game has to work without it, such as in a desktop app. `game/saves.gd` says what goes in it. Call `save()` in `main.gd` after a change. Whatever suits one device, such as graphics, sound and steering, stays in `user://device.json`. Read what is missing as its default, and never rename a key: players would lose laps and paint.
- Every screen works with keys, a mouse, a controller and a thumb, on a phone both ways up. Use the rows of `menu.gd`. Only a tap may select: a swipe scrolls.
- The circuits in `godot/tracks` and `godot/data` are made from laser scans by `geo/` and `tools/`, with data that isn't here. Don't edit them by hand. The models in `.scn` can't be changed either.
- No real drivers, teams, makers or sponsors. The boards beside the track are for brands we made up.
- Players read simple English. No jargon, unless it's a racing word that a sign or race control would use.
