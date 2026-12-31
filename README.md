# Super Karting GP

A realistic go-kart racing game that runs in the browser, made with [Godot](https://godotengine.org) 4.8. It has a kart without suspension whose frame bends, tracks from public laser scans of real places, pit stops, rain, a campaign, and races online with up to 20 karts.

It was called Kerb Weight until December 2026. The folder with your settings and best laps still has the old name, so that nobody lost theirs.

## Run it

Open `godot/` in Godot 4.8 and press play. Racing alone works right away. Playing with others needs the web build and [Devs Listened](https://devslistened.tadhglewis.com), which runs the rooms.

- For a desktop app, add a preset for it in Godot under **Project > Export**. Take `data/*,world/*,models/*,tracks/*,voice/script.json` as the filter for files to include, and `engine/*,build/*,test/*,tools/*` as the one to leave out. It has no online races, and keeps the save on the device.
- `npm run build` makes the web build in `dist`. It needs Node and [Godot 4.8](https://godotengine.org/download), as `godot` on Linux.
- `npm test` tests a race and the online rooms in about a minute.

## What is where

| Folder | What |
|---|---|
| `godot/` | The game |
| `geo/` | From laser scans and maps to tracks |
| `art/`, `tools/` | Scripts that make the models, pictures, sounds and voices |
| `web/` | The page around the game |
| `docs/` | [How the kart works](docs/physics.md), and [where everything comes from](docs/credits.md) |

## Licence

Our code, art and sounds are under the [MIT licence](LICENSE), © 2026 Tadhg Lewis.

Some files are other people's work and keep their own licences. [docs/credits.md](docs/credits.md) lists each one. The ones that ask for something:

- **Map data**: © [OpenStreetMap contributors](https://www.openstreetmap.org/copyright), Microsoft and Overture Maps Foundation, under the Open Database License 1.0. Some building footprints are by Esri Community Maps contributors, under CC BY 4.0.
- **Barlow Condensed**, the font: © 2017 The Barlow Project Authors, under the SIL Open Font License 1.1.
