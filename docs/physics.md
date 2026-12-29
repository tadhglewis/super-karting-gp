# How the kart works

The numbers are for a senior class kart with a 125 cc two-stroke, like a Rotax Senior MAX: about 165 kg with the driver, top speed about 107 km/h on this track, which is short on straights.

## No suspension
A kart has no springs or dampers. The tyres give a few millimetres and the steel frame bends. When the driver turns the front wheels, caster and kingpin angle push the inside front wheel down and lift the inside rear wheel. That matters because both rear wheels sit on one axle: with both on the ground the kart wants to go straight. `kart_sim.gd` has this: a frame that twists, tyres that give, steering that jacks the inside wheel, and one solid axle. The shaking comes from the same place: tyres on the scanned ground and kerbs, with nothing between.

## Where the numbers come from
- Weight distribution, track widths, frame twist: [IDETC2019-98112, Oxford Brookes](https://radar.brookes.ac.uk)
- Engine: Rotax Senior MAX data sheet, [rotax-racing.com](https://rotax-racing.com)
- Tyre temperature and pressure: [an article on kart tyre temperature](https://teletype.in/@yevhenii-panenko/tyretemperature)
- Race rules, flags and penalties: [CIK-FIA rules](https://www.fiakarting.com), simplified
- General: [Kart racing](https://en.wikipedia.org/wiki/Kart_racing)

## Changed for fun
- Tyres and fuel run down in minutes, so that a short race has a pit stop. In real sprint racing there is none.
- Steering help (Settings) catches slides. "None" is the bare kart.
- With steering help the kart keeps the pace before the lights by itself.
- Damage slows you, but marshals can always put you back.
- Penalties are 3 to 10 seconds. Nobody is thrown out of a race.
- Not in the game: a slowed race after a crash, a stopped race (red flag), slippery-track flag, rain, weighing.
