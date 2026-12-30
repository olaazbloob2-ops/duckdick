# DuckDick Dogfight

An arcade 3D aircraft dogfight game built with Godot 4.3.

You fly a interceptor against 3 enemy AI planes. Destroy all of them before they
shoot you down — or before you crash into the ground.

## Run

Open the project folder in Godot 4.3 and press F5, or run:

```bash
godot --path .
```

## Controls

| Key | Action |
| --- | --- |
| W / S | Pitch down / up |
| A / D | Roll left / right |
| Q / E | Yaw left / right |
| Shift / Ctrl | Throttle up / down |
| Space | Machine guns |
| R | Restart (after game over) |
| Esc | Quit |

## Structure

- `scenes/Main.tscn` — single entry scene; the world is built in code
- `scripts/main.gd` — game setup, chase camera, combat-area bounds, game state
- `scripts/player.gd` — arcade flight model and guns
- `scripts/enemy.gd` — enemy AI: pursue, orbit, break off, ground avoidance
- `scripts/bullet.gd` — projectile movement and hit detection
- `scripts/plane_factory.gd` — procedural multi-part aircraft models and explosions
- `scripts/hud.gd` — hull/throttle/speed/altitude telemetry, crosshair, messages
- `tests/` — headless smoke test (spawning, bullet hits, deaths, win/lose flows)

## Smoke test

```bash
godot --headless --path . res://tests/SmokeTest.tscn            # player-death path
godot --headless --path . res://tests/SmokeTest.tscn -- victory # victory path
```
