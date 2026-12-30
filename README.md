# DuckDick Dogfight

Arcade aircraft combat game in Godot 4.3, built for touch (mobile-first) play.

## Current prototype: Ocean Flight

Empty procedural ocean, one aircraft: the **Curtiss BF2C-1 Goshawk** (USA, Rank I),
a real War Thunder Rank I reserve aircraft. The goal of this milestone is control
feel and performance — no weapons yet.

Open the project in Godot 4.3 and press F5 (the ocean scene is the main scene).
On desktop, the mouse emulates touch.

### Controls

- **Drag anywhere on the screen** — moves the steering cursor; the plane flies
  toward it and banks into the turn. Releasing recenters the cursor.
- **Right-side throttle lever** — drag up/down: 0–100% throttle, top red zone = WEP
  (arcade overboost: +8% top speed, engine heat builds over ~50 s of continuous use,
  overheat cuts power until it cools)
- **RESET button** (top right) or **R** after a splash — restart.
- **Esc** — quit.

### BF2C-1 data (`data/bf2c1.tres`)

| Spec | Value | Source |
| --- | --- | --- |
| Engine | Wright R-1820-04 Cyclone, 9-cylinder radial, 770 hp | historyofwar.org |
| Span / length | 31 ft 6 in / 23 ft 0 in (9.60 / 7.01 m) | historyofwar.org |
| Max speed | 225 mph at 8,000 ft (362 km/h) | historyofwar.org |
| Climb | 2,150 ft/min (10.9 m/s) | historyofwar.org |
| Armament | 2 x .30 cal Brownings; 4 x 100 lb bomb provision | Wikipedia / WT |

Cruise, stall and ceiling values are in-game tuning estimates, not historical data.
The WEP red zone is an arcade mechanic, not a historical BF2C-1 feature.
The model is a procedural approximation built from lofted elliptical fuselage
sections and NACA airfoil wings (not a Blender-grade replica). Sources: historyofwar.org, en.wikipedia.org/wiki/Curtiss_BF2C_Goshawk,
wiki.warthunder.com/unit/bf2c_1, warbirdsresourcegroup.org.

## Previous prototype: Arena Dogfight

The original keyboard dogfight is preserved at `scenes/Main.tscn`
(`godot --path . res://scenes/Main.tscn`). WASD/QE flight, Space guns, 3 enemy AI planes.

## Structure

- `scenes/OceanFlight.tscn` + `scripts/ocean_flight.gd` — ocean prototype: cursor steering, camera follow, throttle/WEP lever, flight model
- `scripts/ocean_hud.gd` — touch HUD: telemetry, throttle lever with red WEP zone, cursor, RESET
- `scripts/bf2c_model.gd` — procedural BF2C-1 biplane: lofted fuselage, NACA airfoil wings, articulated ailerons/elevator/rudder, spinning prop
- `scripts/mesh_tools.gd` — loft/airfoil/ellipse mesh generation with smooth analytic normals
- `shaders/ocean.gdshader` — unshaded ocean: swell displacement, per-pixel ripple normals, Fresnel sky reflection, sun glint, crest foam, horizon fade
- `data/` — aircraft data resources (specs + sources)
- `scenes/Main.tscn`, `scripts/main.gd`, `scripts/player.gd`, `scripts/enemy.gd` — previous arena dogfight
- `scripts/plane_factory.gd`, `scripts/bullet.gd`, `scripts/hud.gd` — shared model/effects and arena systems

## Tests

```bash
godot --headless --path . res://tests/OceanControlsTest.tscn   # touch steering, throttle/WEP, crash
godot --headless --path . res://tests/SmokeTest.tscn           # arena: combat and death path
godot --headless --path . res://tests/SmokeTest.tscn -- victory # arena: victory path
```
