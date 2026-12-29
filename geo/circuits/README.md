# The next circuits: scans, routes and traces

| Circuit | Scan (USGS 3DEP, public domain) | Middle (lon, lat) | Lap |
|---|---|---|---|
| Savannah | `GA_Statewide_B5_2018` | -81.0915, 32.0755 | 1.57 km, our own route |
| Chicago | `USGS_LPC_IL_4County_Cook_2017_LAS_2019` | -87.6225, 41.8800 | 1.65 km, our own route |
| New Castle, Indiana (`nc`) | `IN_Statewide_Opt1_B3_2017` | -85.40765, 39.85071 | 1.67 km, traced from the scan |
| Near Pittsburgh (`pk`) | `PA_WesternPA_2_2019` | -80.34309, 40.85006 | 1.30 km, traced from the scan |

New Castle and the one near Pittsburgh are built, in that order: `../city_scan.py`, `../kinds.py`, `../city.py`, `../../tools/circuit.py`, `../../tools/marks.py`. What stands where is in their `place.json`. Shapes and heights are from the scan. Colours, barriers and the shape of the water towers were matched by eye to photos of the real places; none of those photos is in the game. Light masts and the parked trailers near Pittsburgh are made up.

Work in an empty folder. `../ept.py` fetches a scan, `ov.py` streets and buildings from Overture Maps (ODbL), `route.py` rounds our corner points into a lap,
`gap.py` shows the room along it, `crop.py` and `trace.py` find the tarmac of a kart track. Side roads leave no edge, so `trace.py` carries the curve across them.
