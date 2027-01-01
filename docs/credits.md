# Where everything comes from

The code and everything marked "Ours" are under the [MIT licence](../LICENSE). Everything else keeps the licence named here, and the MIT licence does not cover it.

## Under a licence that asks for something

| What | Files | Source and credit | Licence |
|---|---|---|---|
| Map: buildings, roads, railway | `geo/osm.txt`, `geo/around.json`, `geo/roads.json`, `buildings.json` and `streets.json` in the folders of `geo/`, and the shapes made from them in `godot/data/`, `godot/world/` and `godot/tracks/` | © [OpenStreetMap contributors](https://www.openstreetmap.org/copyright), Microsoft (building footprints) and [Overture Maps Foundation](https://overturemaps.org) (release 2026-12-16). Cut to the area, simplified, turned into metres, and given heights from the laser scans | [ODbL 1.0](https://opendatacommons.org/licenses/odbl/1-0/) |
| Some of the building footprints of New Orleans and Savannah | In the same files | Esri Community Maps contributors, through [Overture Maps](https://docs.overturemaps.org/attribution). Changed as above | [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/) |
| Letters: Barlow Condensed | `godot/fonts/`, the logo (`tools/logo.py`) | Copyright 2017 The Barlow Project Authors, [github.com/jpt/barlow](https://github.com/jpt/barlow) | SIL Open Font License 1.1 ([text](../godot/fonts/OFL.txt)) |
| Engine: Godot 4.8 | The web build that `npm run build` makes, from the template in `godot/engine` | Copyright 2014-present [Godot Engine contributors](https://godotengine.org), 2007-2014 Juan Linietsky and Ariel Manzur. It contains [other people's work](https://github.com/godotengine/godot/blob/master/COPYRIGHT.txt) too | MIT ([text](licences/Godot.txt)) |
| Godot's logo | `index.png` in the web build | Andrea Calabró | [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/) |

If you change the map files and share the result, the ODbL asks you to share the changed data under the ODbL as well. If you share a game made with them, keep the credit to OpenStreetMap where players can find it. This game has it under Settings, How to drive.

## Free of conditions

| What | Source | Licence |
|---|---|---|
| Shape of the ground, roof heights and trees: Mooresville | USGS 3DEP laser scan `NC_Phase4_Iredell_2017` | Public domain |
| The same: New Orleans | USGS 3DEP `LA_2021GNO_1_C22` | Public domain |
| The same: Savannah | USGS 3DEP `GA_Statewide_B5_2018` | Public domain |
| The same: Chicago | USGS 3DEP `IL_4County_Cook_2017_LAS_2019` | Public domain |
| The same: San Francisco | USGS 3DEP `CA_SanFrancisco_1_B23` | Public domain |
| The same, with the colours of walls and roofs: Melbourne (`geo/melbourne/`, `godot/tracks/melbourne/`) | [City of Melbourne 3D Point Cloud 2018](https://data.melbourne.vic.gov.au/explore/dataset/city-of-melbourne-3d-point-cloud-2018/), © City of Melbourne. Cut to the area and turned into heights, outlines and colours | [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/) |
| The same: New Castle, Pittsburgh and the traces of both (`geo/circuits/`) | USGS 3DEP `IN_Statewide_Opt1_B3_2017` and `PA_WesternPA_2_2019` | Public domain |
| Hills up to 3 km away (`geo/hills.npy`) | [Terrain Tiles](https://registry.opendata.aws/terrain-tiles/), from USGS 3DEP and others | Public domain in this area |
| Skies | Poly Haven: [`kloofendal_overcast_puresky`](https://polyhaven.com/a/kloofendal_overcast_puresky) (Greg Zaal), [`kloppenheim_06_puresky`](https://polyhaven.com/a/kloppenheim_06_puresky) (Greg Zaal, Jarod Guest), [`industrial_sunset_puresky`](https://polyhaven.com/a/industrial_sunset_puresky) (Jarod Guest, Sergej Majboroda), [`kloofendal_48d_partly_cloudy_puresky`](https://polyhaven.com/a/kloofendal_48d_partly_cloudy_puresky) (Greg Zaal, Jarod Guest), [`belfast_sunset_puresky`](https://polyhaven.com/a/belfast_sunset_puresky) (Greg Zaal, Dimitrios Savva, Jarod Guest), [`kloppenheim_02_puresky`](https://polyhaven.com/a/kloppenheim_02_puresky) (Greg Zaal, Jarod Guest), [`mud_road_puresky`](https://polyhaven.com/a/mud_road_puresky) (Sergey Rudavin, Jarod Guest) | CC0 |
| Surfaces | Poly Haven: [`asphalt_pit_lane`](https://polyhaven.com/a/asphalt_pit_lane) (Dimitrios Savva), [`sparse_grass`](https://polyhaven.com/a/sparse_grass) (Amal Kumar), [`leafy_grass`](https://polyhaven.com/a/leafy_grass) (Charlotte Baglioni), [`grass_ground`](https://polyhaven.com/a/grass_ground) (Charlotte Baglioni), [`forest_leaves_03`](https://polyhaven.com/a/forest_leaves_03) (Rob Tuytel, Dimitrios Savva), [`painted_concrete`](https://polyhaven.com/a/painted_concrete) (Dario Barresi, Dimitrios Savva), [`corrugated_iron_02`](https://polyhaven.com/a/corrugated_iron_02) (Jenelle van Heerden, Sergej Majboroda), [`painted_metal_shutter`](https://polyhaven.com/a/painted_metal_shutter) (Dario Barresi, Rico Cilliers, Charlotte Baglioni), [`denim_fabric_03`](https://polyhaven.com/a/denim_fabric_03) (colormass, Rico Cilliers) | CC0 |
| Trees and grass | Poly Haven: [`pine_tree_01`](https://polyhaven.com/a/pine_tree_01) (Rob Tuytel, Rico Cilliers), [`fir_tree_01`](https://polyhaven.com/a/fir_tree_01) (Rob Tuytel, Rico Cilliers), [`jacaranda_tree`](https://polyhaven.com/a/jacaranda_tree) (Rob Tuytel, Rico Cilliers), [`tree_small_02`](https://polyhaven.com/a/tree_small_02) (Rico Cilliers), [`island_tree_01`](https://polyhaven.com/a/island_tree_01) (Rob Tuytel, Rico Cilliers), [`island_tree_02`](https://polyhaven.com/a/island_tree_02) (Rob Tuytel, Rico Cilliers), [`shrub_02`](https://polyhaven.com/a/shrub_02) (Rico Cilliers), [`grass_medium_01`](https://polyhaven.com/a/grass_medium_01) (Rob Tuytel, Rico Cilliers) | CC0 |
| Things that stand about | Poly Haven: [`covered_car`](https://polyhaven.com/a/covered_car) (MP), [`Barrel_01`](https://polyhaven.com/a/Barrel_01) (Jorge Camacho), [`barrel_03`](https://polyhaven.com/a/barrel_03) (Serhii Khromov), [`plastic_jerrycan`](https://polyhaven.com/a/plastic_jerrycan) (Ulan Cabanilla), [`metal_jerrycan_green`](https://polyhaven.com/a/metal_jerrycan_green) (Ulan Cabanilla), [`cardboard_box_01`](https://polyhaven.com/a/cardboard_box_01) (Rahul Chaudhary), [`concrete_road_barrier_02`](https://polyhaven.com/a/concrete_road_barrier_02) (Amal Kumar), [`metal_tool_chest`](https://polyhaven.com/a/metal_tool_chest) (Yann Kervran, John Hutcheson), [`tool_cart`](https://polyhaven.com/a/tool_cart) (Savva Zakharov), [`plastic_monobloc_chair_01`](https://polyhaven.com/a/plastic_monobloc_chair_01) (Kuutti Siitonen), [`metal_trash_can`](https://polyhaven.com/a/metal_trash_can) (GurJas Studios), [`old_tyre`](https://polyhaven.com/a/old_tyre) (MP), [`portable_generator`](https://polyhaven.com/a/portable_generator) (James Ray Cock), [`korean_fire_extinguisher_01`](https://polyhaven.com/a/korean_fire_extinguisher_01) (UM JOORIN), [`wooden_picnic_table`](https://polyhaven.com/a/wooden_picnic_table) (Ulan Cabanilla), [`propane_tank`](https://polyhaven.com/a/propane_tank) (Slinc), [`trashbag`](https://polyhaven.com/a/trashbag) (Benny Weimer), [`folding_wooden_stool`](https://polyhaven.com/a/folding_wooden_stool) (Ulan Cabanilla), [`plastic_crate_01`](https://polyhaven.com/a/plastic_crate_01) (PierreB3D), [`metal_toolbox`](https://polyhaven.com/a/metal_toolbox) (Mateusz Sadek), [`exterior_aircon_unit`](https://polyhaven.com/a/exterior_aircon_unit) (Monsta3D), [`utility_box_01`](https://polyhaven.com/a/utility_box_01) (James Ray Cock), [`painted_wooden_bench`](https://polyhaven.com/a/painted_wooden_bench) (Kirill Sannikov) | CC0 |
| The driver's body under the suit and helmet, and the people beside the track with their faces and clothes. The base mesh and skeleton are in `art/mh/` | [MakeHuman](http://www.makehumancommunity.org) team, Data Collection AB, Joel Palmius, Jonas Hauquier | CC0 ([text](../art/mh/LICENSE.ASSETS.md)) |
| Rain on the road, rain on the helmet, and tyres on a wet road | Freesound, by way of [FSD50K](https://zenodo.org/records/4060432): [`rain_session_14sec_2006`](https://freesound.org/s/50059/) (vibe_crc), [`Rain on Canvas 01`](https://freesound.org/s/348024/) (mikala_oidua), [`Cars driving on a wet road (2)`](https://freesound.org/s/396489/) (macdaddyno1). `tools/rain.py` cuts them into loops | CC0 |

CC0 asks for no credit. We name the people because they earned it.

## Ours

| What | How it was made |
|---|---|
| Kart, helmet, suit, buildings, barriers, vans, cars and trailers | Modelled for this game in Blender and by script (`tools/`, `art/`) |
| Fronts, galleries and lanterns in the cities | Drawn by our own shaders and `tools/city.py`. No photo is in the game. Where houses look like the real ones, we only looked at photos on [Wikimedia Commons](https://commons.wikimedia.org) and street level pictures on [KartaView](https://kartaview.org) (© KartaView contributors, CC BY-SA 4.0) for things like the shape of a front, the number of storeys and the colours. `fronts.json` in the folder of a city names the photos |
| Engine, tyres on a dry road and all other sounds | Computed by `tools/sounds.py` |
| Sponsors, kart brands and driver names | Made up. Any likeness to a real one is chance |
| All voices | Computer voices from [ElevenLabs](https://elevenlabs.io), made by `tools/voice.py` on a paid plan, which allows use in a public game. The engineer and the commentator are ElevenLabs' own voices George and Daniel. The rivals' were made there from written descriptions, and copy nobody |
| Older voices, only in the history of this repository | Voices made with [VoxCPM2](https://huggingface.co/openbmb/VoxCPM2) and [Ming 3.0](https://huggingface.co/inclusionAI/Ming-3.0-tts-0.5B), and stock voices: "Reuben" and "Alfie" of [Phonon](https://huggingface.co/gradium/phonon-31m-en) by Gradium, and one of [Kokoro-82M](https://huggingface.co/hexgrad/Kokoro-82M) (both Apache 2.0) |
| Garden plants and hedges (`godot/art/plants.png`, `godot/art/hedge.png`) | Drawn by `tools/plants.py` |
| Shop signs in the cities (`godot/art/shops.png`) | Drawn by `tools/shops.py`. The names are made up |

## Real places

The first track is modelled on Trackhouse Motorplex in Mooresville, North Carolina. The game calls it only "Mooresville" and shows no logo of it. The game is not connected with the track, its owners, or any of the cities.
