# Hollowmarch

Medieval open-world RPG (werktitel). Godot 4.4, Forward+ renderer.

## Draaien
1. Download Godot 4.4.1 (standaard versie, geen .NET): https://godotengine.org/download
2. `git pull`, open `project.godot` in Godot, druk F5.

Startscherm: character creator (race, class). Daarna de wereld.

Besturing: WASD, Shift sprint, Spatie spring, muis kijken, **V** wisselt 1e/3e persoon, Esc muis vrij, **Tab** skills, F/G geven test-XP.

Tests (data en XP): `godot --headless -s tests/run_tests.gd`

## Structuur
- `docs/` design-docs (begin bij `GDD.md`)
- `scenes/`, `scripts/`, `assets/` Godot-project
- `archive/` referentie naar Wanderfal (inspiratie, niet doorbouwen)

## Assets
CC0-assets van Poly Haven (bomen, rotsen, texturen, lucht). Ophalen: `tools/polyhaven_fetch.py`, verkleinen voor de game: `tools/decimate_model.py` (Blender). Trage machine? Start met `HOLLOWMARCH_DENSITY=0.3` voor minder bomen.
