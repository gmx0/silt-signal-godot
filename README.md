# Silt Signal

A close third-person Godot survival prototype. Keep the relay alive through three 14-second silt surges. Your suit pulses at the closest enemy in range without an attack key. Pink forms are fast and fragile; amber forms take more hits. Stay moving, and use the dash to leave a collapsing gap. Choose one upgrade after each of the first two surges.

| Key | Action |
| --- | --- |
| Enter | Start |
| WASD or arrows | Move relative to the camera |
| Space | Dash in your current or last direction |
| 1 / 2 / 3 | Quicker pulses / more damage and range / restore 48 suit points |
| R | Restart |

## Run

Import `project.godot` in Godot 4.8 and press F6 from the main scene or F5 from anywhere. The project uses the Compatibility renderer. Set up matching export templates for the Web and Linux presets.

For an exported Web build, extract the ZIP, run `python -m http.server 8000` in that directory, and open http://localhost:8000 in a desktop browser. Click the game to focus its keyboard controls. For the Linux x86-64 build, extract, make `SiltSignal.x86_64` executable if needed, and run it.

All gameplay code and geometric visuals are original to this prototype. No third-party gameplay assets or prior game code were used. The export setup follows the earlier daily prototypes. The engine and its built-ins are covered by the included Godot notices.
