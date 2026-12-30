# DuckDick Dogfight

Arcade aircraft combat game in Godot 4.3, built for touch (mobile-first) play.

## Current prototype: Ocean Flight

Empty procedural ocean, one aircraft: the **Curtiss BF2C-1 Goshawk** (USA, Rank I),
a real War Thunder Rank I reserve aircraft.

Open the project in Godot 4.3 and press F5 (the ocean scene is the main scene).
On desktop, the mouse emulates touch; right-drag looks around.

### Controls

- **One finger drag** — steering cursor; the plane flies toward it and banks.
  Releasing recenters the cursor. Full 360° loops and rolls are possible.
- **Two fingers drag** (or **right-mouse drag** on desktop) — free-look camera,
  unclamped 360° yaw/pitch, independent of the aircraft. The plane does not turn
  to follow the camera.
- **VIEW button** (top right) — toggle chase / cockpit camera. Cockpit is rigidly
  attached to the airframe; look offsets work in both views.
- **Right-side throttle lever** — 0–100% throttle, top red zone = WEP (arcade
  overboost: +8% power, engine heat builds over ~50 s, overheat cuts power).
- **RESET button** or **R** after a splash — restart. **Esc** — quit.

### Flight model (`scripts/flight_model.gd`)

Aerodynamic speed model using the BF2C-1's real mass (2,066 kg) and power
(770 hp): thrust = power / airspeed, parasitic + induced drag, gravity along the
flight path (climb bleeds speed, dives gain it), lift vs. weight with stall and
sink. Top speed emerges from drag (~100 m/s), it does not snap to a target value.
Wing/engine damage feeds back into thrust, drag, lift and roll bias.

### Destructible components (`scripts/damage_system.gd`)

Fuselage, engine, prop, left/right wing assemblies (with struts and ailerons),
stabilizer/elevator, fin/rudder — each with integrity, attachments and dependent
children. Destroyed components detach as falling debris; children detach with
their parent. Consequences: wing loss reduces lift and adds roll bias, engine
damage cuts thrust and produces smoke/fire, control-surface damage reduces the
matching control authority. Hitting the water triggers a splash (ring, column,
spray) and breaks the aircraft apart.

Damage test keys (no weapons yet): **1** left wing, **2** right wing,
**3** engine damage, **4** elevator, **5** rudder, **6** fuselage destruction.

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
sections and NACA airfoil wings with procedural panel-line textures (not a
Blender-grade replica). Sources: historyofwar.org, en.wikipedia.org/wiki/Curtiss_BF2C_Goshawk,
wiki.warthunder.com/unit/bf2c_1, warbirdsresourcegroup.org.

## Previous prototype: Arena Dogfight

The original keyboard dogfight is preserved at `scenes/Main.tscn`
(`godot --path . res://scenes/Main.tscn`). WASD/QE flight, Space guns, 3 enemy AI planes.

## Structure

- `scenes/OceanFlight.tscn` + `scripts/ocean_flight.gd` — ocean prototype: steering, free-look/chase/cockpit cameras, throttle/WEP lever, damage and crash handling
- `scripts/flight_model.gd` — aerodynamic thrust/drag/lift/stall model
- `scripts/damage_system.gd` — component damage, detachment hierarchy, debris, flight modifiers
- `scripts/ocean_hud.gd` — touch HUD: telemetry, throttle lever, VIEW/RESET buttons, damage warnings
- `scripts/bf2c_model.gd` — procedural BF2C-1 with destructible groups and cockpit detail
- `scripts/mesh_tools.gd`, `scripts/textures.gd` — loft/airfoil mesh generation and panel-line textures
- `shaders/ocean.gdshader` — ocean: swell, per-pixel ripples, Fresnel reflection, sun glint, foam, horizon fade
- `data/` — aircraft data resources (specs + sources)
- `scenes/Main.tscn`, `scripts/main.gd`, `scripts/player.gd`, `scripts/enemy.gd` — previous arena dogfight
- `scripts/plane_factory.gd`, `scripts/bullet.gd`, `scripts/hud.gd` — shared effects and arena systems

## Tests

```bash
godot --headless --path . res://tests/OceanControlsTest.tscn   # 28 checks: steering, look, cameras, aero, damage, crash
godot --headless --path . res://tests/SmokeTest.tscn           # arena: combat and death path
godot --headless --path . res://tests/SmokeTest.tscn -- victory # arena: victory path
```
