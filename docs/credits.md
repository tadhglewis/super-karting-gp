# Where everything comes from

| What | Source | Licence |
|---|---|---|
| Shape of the track and ground | USGS 3DEP laser scan `NC_Phase4_Iredell_2017`, traced by our own scripts in `geo/` | Public domain |
| Buildings, roads and the railway around the track (`geo/osm.txt`, `geo/around.json`, `geo/roads.json`) | [OpenStreetMap](https://www.openstreetmap.org/copyright) contributors and [Overture Maps](https://overturemaps.org) | ODbL 1.0, name them in the game |
| Shape of New Orleans: ground, roof heights and trees (`geo/new_orleans/`) | USGS 3DEP laser scan `LA_2021GNO_1_C22` | Public domain |
| Shape of Savannah: ground, roof heights and trees (`geo/savannah/`) | USGS 3DEP laser scan `GA_Statewide_B5_2018` | Public domain |
| Its houses and streets | [Overture Maps](https://overturemaps.org) 2026-12-16, with data of [OpenStreetMap](https://www.openstreetmap.org/copyright) contributors, Microsoft and others | ODbL 1.0, name them in the game |
| Its fronts, galleries and lanterns | Drawn by our own shaders and `tools/city.py`. They follow the style of the quarter, not photos of the real houses | Ours |
| Hills up to 3 km away (`geo/hills.npy`) | [Terrain Tiles](https://registry.opendata.aws/terrain-tiles/), from USGS 3DEP and others | Public domain in this area |
| Asphalt, grass, leaves, concrete, iron, shutter, cloth, trees, sky: `asphalt_pit_lane`, `sparse_grass`, `leafy_grass`, `forest_leaves_03`, `painted_concrete`, `corrugated_iron_02`, `painted_metal_shutter`, `denim_fabric_03`, `fir_tree_01`, `jacaranda_tree`, `tree_small_02`, `kloppenheim_06_puresky` | [Poly Haven](https://polyhaven.com) | CC0 |
| The other skies (`tools/skies.py`): `industrial_sunset_puresky` (morning), `kloofendal_48d_partly_cloudy_puresky` (midday), `belfast_sunset_puresky`, `kloppenheim_02_puresky` (night), `mud_road_puresky` (rain) | [Poly Haven](https://polyhaven.com) | CC0 |
| Things that stand about: `covered_car`, `Barrel_01`, `barrel_03`, `plastic_jerrycan`, `metal_jerrycan_green`, `cardboard_box_01`, `concrete_road_barrier_02`, `metal_tool_chest`, `tool_cart`, `plastic_monobloc_chair_01`, `metal_trash_can`, `old_tyre`, `portable_generator`, `korean_fire_extinguisher_01`, `wooden_picnic_table`, `propane_tank`, `trashbag`, `folding_wooden_stool`, `plastic_crate_01`, `metal_toolbox`, `exterior_aircon_unit`, `utility_box_01`, `painted_wooden_bench`, `byteOffset`, `byteOffset`, `scene` | [Poly Haven](https://polyhaven.com) | CC0 |
| The driver's body, before the suit and helmet; the sixteen people behind the barriers with their faces and clothes | [MakeHuman](http://www.makehumancommunity.org) | CC0 |
| Kart, helmet, suit, buildings, barriers, vans, cars and trailers | Modelled for this game in Blender and by script | Ours |
| Letters | Barlow Condensed | SIL Open Font License (`godot/fonts/OFL.txt`) |
| The voices of the engineer and the commentator, until the final ones are recorded. The lines and how to say them are in `godot/voice/script.json` | Made with [VoxCPM2](https://huggingface.co/openbmb/VoxCPM2) | Apache 2.0 |
| Engine, tyres and all other sounds | Computed by `tools/sounds.py` | Ours |
| Sponsors on the banners, driver names | Made up | Ours |
| Engine | [Godot](https://godotengine.org) 4.8 | MIT |

The track is a real one, Trackhouse Motorplex in Mooresville, North Carolina. The game only calls it "Mooresville" and shows no logo of it. Ask the owner before using its name.
