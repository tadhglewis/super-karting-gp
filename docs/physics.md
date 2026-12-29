# How the kart works

The numbers are for a senior class kart with a 125 cc two-stroke, like a Rotax Senior MAX: about 165 kg with the driver, top speed about 107 km/h on this track, which is short on straights.

## No suspension
A kart has no springs or dampers. The tyres give a few millimetres and the steel frame bends. When the driver turns the front wheels, caster and kingpin angle push the inside front wheel down and lift the inside rear wheel. That matters because both rear wheels sit on one axle: with both on the ground the kart wants to go straight. `kart_sim.gd` has this: a frame that twists, tyres that give, steering that jacks the inside wheel, and one solid axle. The shaking comes from the same place: tyres on the scanned ground and kerbs, with nothing between.

## Kerbs
The inner half is nearly flat: riding it costs no speed and makes the corner wider. The outer half rises 2 cm to a hump that lifts the wheels, has less grip and turns the kart by about 12 degrees at 80 km/h with steering help, for 1 m/s. `test/kerb.gd` measures this. What you hear and feel grows with speed.

## The sound of the engine
A single-cylinder two-stroke fires once a turn, so the note is the revs divided by 60: 225 Hz at 13,500. `tools/sounds.py` computes the pressure waves in a tuned pipe and hits that note within 1 Hz. A [study of racing and rental karts](https://mdpi.com/2624-599X/6/4/64) finds that racing karts are only 3 to 4 dB louder at low pitches but about 20 dB louder at middle and high ones; ours has half of what you hear between 1 and 5 kHz. The [FIA limit](https://www.fia.com/news/noise-limitation-and-control-karting-directions-use) for a passing kart is 108 dB, far more than a game can or should play.

## Where the numbers come from
- Weight distribution, track widths, frame twist: [IDETC2019-98112, Oxford Brookes](https://radar.brookes.ac.uk)
- Engine: Rotax Senior MAX data sheet, [rotax-racing.com](https://rotax-racing.com)
- Tyre temperature and pressure: [an article on kart tyre temperature](https://teletype.in/@yevhenii-panenko/tyretemperature)
- Race rules, flags and penalties: [CIK-FIA rules](https://www.fiakarting.com), simplified
- General: [Kart racing](https://en.wikipedia.org/wiki/Kart_racing)

## Changed for fun
- The way into and out of the pits is 5.6 m wide. In the laser scan it is about 3 m. The boxes and the second lane behind them are ours (`tools/pits.py`).
- In the pit lane the kart steers itself, along a line that its rear axle follows, so it never slides (`test/pits.gd` measures this).
- Tyres and fuel run down in minutes, so that a short race has a pit stop. In real sprint racing there is none.
- Steering help (Settings) catches slides. "None" is the bare kart.
- With steering help the kart keeps the pace before the lights by itself.
- Damage slows you, but marshals can always put you back.
- Penalties are 3 to 10 seconds. Nobody is thrown out of a race.
- Rain (`game/weather.gd`): showers come from a seed, and water on the road grows with the rain and dries afterwards, first on the racing line, where the karts sweep it away. Slicks lose up to 46% of their grip in deep water; rain tyres hold 16% less than slicks in the dry, hardly change in the wet, and overheat on a dry road. The two are even with the road about a third wet. In the wet the rubber on the line is the slippery part, wet kerb paint is worse, and karts float over puddles, which lie where the scan of the track is low. `test/rain.gd` measures laps for any amount of water. These numbers are our estimates, set so that a wet lap costs 3 to 4 seconds on rain tyres and 20 on slicks.
- Not in the game: a slowed race after a crash, a stopped race (red flag), slippery-track flag, weighing.
