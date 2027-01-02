# How the kart works

The numbers are for a senior class kart with a 125 cc two-stroke, like a Rotax Senior MAX: about 165 kg with the driver, top speed about 107 km/h on this track, which is short on straights.

## No suspension
A kart has no springs or dampers. The tyres give a few millimetres and the steel frame bends. When the driver turns the front wheels, caster and kingpin angle push the inside front wheel down and lift the inside rear wheel. That matters because both rear wheels sit on one axle: with both on the ground the kart wants to go straight. `kart_sim.gd` has this: a frame that twists, tyres that give, steering that jacks the inside wheel, and one solid axle. The shaking comes from the same place: tyres on the scanned ground and kerbs, with nothing between.

## Kerbs
The inner half is nearly flat: riding it costs no speed and makes the corner wider. The outer half rises 2 cm to a hump that lifts the wheels, has less grip and turns the kart by about 12 degrees at 80 km/h with steering help, for 1 m/s. `test/kerb.gd` measures this. What you hear and feel grows with speed.

A kart corners so hard that the smallest push from a kerb can tip it: at 2.4 g it is nearly on two wheels already, and without help it would be over in 0.2 seconds. Changed for fun: from 6 degrees of lean the tyres hold less and the driver leans out against it, so it takes more than half a second. Steer to the side it falls to, and it comes back down. Keep turning, and it can still go over.

## The sound of the engine
A single-cylinder two-stroke fires once a turn, so the note is the revs divided by 60: 225 Hz at 13,500. `tools/sounds.py` computes the pressure waves in a tuned pipe and hits that note within 1 Hz. A [study of racing and rental karts](https://mdpi.com/2624-599X/6/4/64) finds that racing karts are only 3 to 4 dB louder at low pitches but about 20 dB louder at middle and high ones; ours has half of what you hear between 1 and 5 kHz. The [FIA limit](https://www.fia.com/news/noise-limitation-and-control-karting-directions-use) for a passing kart is 108 dB, far more than a game can or should play.

## The kart with six gears
Pick it with "Kart" on YOUR KART. Everyone in the race then drives it. The numbers follow a KZ kart: a 125 cc two-stroke of nearly 50 hp, 175 kg with the driver, brakes on both axles and a six-speed gearbox ([FIA](https://www.fia.com/events/karting/season-2022/fia-karting-kz-championships)). The gears are those of a homologated gearbox: 18/70, then 13/33, 16/29, 18/27, 21/26, 29/31 and 31/29 ([homologation papers](https://www.motorsport.co.za/wp-content/uploads/2026/01/TM-HOMOLOGATION.pdf)). The shape of the power curve is our own guess: most torque at 12,500, most power at 13,500, and the limiter at 14,700.

`test/gears.gd` measures 0 to 100 km/h in 4.0 s (6.3 s without gears) and 1.35 g of braking (0.92 g). A computer driver laps Mooresville 3.7 to 4.9 seconds quicker and reaches 124 km/h there. [Kart Class](https://kartclass.com/blogs/technical-guides/different-types-of-shifter-karts) gives just over 3 s to 60 mph and 90 to 95 mph on long straights, so ours is a little slower off the line.

Changed for fun: the gears change by themselves unless you ask for them (E and Q, the shoulder buttons, or two buttons on the screen). A gear that would burst the engine waits until the kart is slow enough. The engine never stalls, and first is in when you stand still. The front wheels never lock. A kart that tips up on two wheels loses grip and comes down again. The steering help holds back some gas in a tight corner, most in first gear and none from fourth up, and feeds it in on the way out. The kart still gains speed while you turn, about as fast as the one without gears (`test/turn.gd`).

## Where the numbers come from
- Weight distribution, track widths, frame twist: [IDETC2019-98112, Oxford Brookes](https://radar.brookes.ac.uk)
- Engine: Rotax Senior MAX data sheet, [rotax-racing.com](https://rotax-racing.com)
- Tyre temperature and pressure: [an article on kart tyre temperature](https://teletype.in/@yevhenii-panenko/tyretemperature)
- Race rules, flags and penalties: [CIK-FIA rules](https://www.fiakarting.com), simplified
- General: [Kart racing](https://en.wikipedia.org/wiki/Kart_racing)

## Changed for fun
- The way into and out of the pits is 5.6 m wide. In the laser scan it is about 3 m. The boxes and the second lane behind them are ours (`tools/pits.py`).
- In the pit lane the kart steers itself, along a line that its rear axle follows, so it never slides (`test/pits.gd` measures this). It rolls at up to 54 km/h, and turns into its box at 18.
- In the box one thing is done after the other: each wheel, each broken part, then the fuel. A wheel takes 1.3 seconds, or as long as you need to hit the green.
- In an endurance race tyres and fuel run down in minutes, so that a short one has a pit stop. One set is worn out near the end, and the kart starts with 70% of the fuel it needs. In a sprint both wear as slowly as on a real kart and last to the end (`test/wear.gd` measures this).
- Sliding heats a tyre much faster than cornering does. A tyre that is hot right through (from about 104 degrees) stays hot for as long as you keep up the pace of a good driver, and cools in 10 to 50 seconds at 85% of it, depending on the track. Hot tyres hold less and wear faster: twice as fast at 108 degrees. The flat part of a kerb wears them a little, the hump and grass a lot more, most of all in an endurance race. A tyre that got a hard knock from the side lasts about a third of a lap at full pace, and more than one if you nurse it. Computer drivers follow the same rules and ease off too. These numbers are our estimates, made for a good race; `test/heat.gd` measures them.
- The pits do only what a kart needs. Tyres stay on unless they burst, are wrong for the weather or won't last to the end. Hot ones stay too: they cool on the way through the pits, and new ones are cold. The one stop of an endurance race always brings new tyres and fuel. With an empty tank the engine still pulls a little, so that you can reach the pits.
- Steering help (Settings) catches slides. "None" is the bare kart.
- With steering help the kart keeps the pace before the lights by itself.
- Damage slows you, but marshals can always put you back.
- A bent nose, side pod or rear bumper stays on. Past half it hangs loose, drags, hops over the bumps, and works itself free in 20 to 40 seconds of driving. Without its nose the kart holds a little less grip in front (`test/shed.gd` measures this, `test/crash.gd` makes pictures of it).
- Penalties are 3 to 10 seconds. Nobody is thrown out of a race.
- Rain (`game/weather.gd`): showers come from a seed, and water on the road grows with the rain and dries afterwards, first on the racing line, where the karts sweep it away. Slicks lose up to 46% of their grip in deep water; rain tyres hold 16% less than slicks in the dry, hardly change in the wet, and overheat on a dry road. The two are even with the road about a third wet. In the wet the rubber on the line is the slippery part, wet kerb paint is worse, and karts float over puddles, which lie where the scan of the track is low. `test/rain.gd` measures laps for any amount of water. These numbers are our estimates, set so that a wet lap costs 3 to 4 seconds on rain tyres and 20 on slicks.
- Other tyres for the weather: a bot comes in when it expects to win more on them, from the box to the finish, than the stop costs, about 23 seconds (`test/sky.gd`). So in a short sprint that dries, staying out on rain tyres is usually right. The bots, the crew and the message to you go by one forecast that sees a minute ahead, and a bot stays out after all when the weather turns on its way in. You are told a few corners before the pits. The bots don't judge it equally well: each has its own idea of what a stop costs, further off the less steady it is, and brave ones wait longer.
- Not in the game: a slowed race after a crash, a stopped race (red flag), slippery-track flag, weighing.

## The bots
- They drive the same kart with the same controls and the same grip as you. They only differ in how much of the grip they dare to use, and where. `game/craft.gd` has that for all 32: pace, slow and quick corners, late braking, rain, starts, a favourite track and one they hate, how often they make mistakes, how soon they try to pass and how hard they defend. Each also has a good or a bad day.
- A field always has someone very good and someone bad. Up to Quick, `_script()` in `race.gd` gives the race a shape: the best get away and can be caught near the end, the middle fights with you, and the slow ones drop back. In the last quarter no bot is helped to catch you. Fast and Alien go without any of it.
- This follows what other games found: [Pure](https://gamedeveloper.com/design/the-pure-advantage-advanced-racing-game-ai) moves the skill of its drivers instead of their speed, and aims each at a place in the race. [Game AI Pro](https://www.gameaipro.com/GameAIPro/GameAIPro_Chapter38_An_Architecture_Overview_for_AI_in_Racing_Games.pdf) gives them a personality, good and bad spells, and a pause after a try to pass that came to nothing.
- `test/field.gd` races them against a stand-in for you, on any track and level.
