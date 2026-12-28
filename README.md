# Day Out Radar

A native iPhone app that checks the weekend weather across Northern Ireland and picks one trip to suit it.

## How it picks

- **Weather:** rain, wind, cold, fog and sunset at each place, from Open-Meteo. No key or account needed.
- **You:** longest drive, who's coming, what you like, and where you've been lately.
- **Safety:** exposed places are ruled out in strong gusts, hills in snow, and long climbs that would finish in the dark.

Drive times and places to eat come live from Apple Maps. Your data stays on the phone.

## Layout

- `Sources/Core`: the planning logic, with tests in `Tests/CoreTests`
- `Sources/App`: saving, weather, Apple Maps and notifications
- `Sources/Views`: the screens
- `scripts/places.py`: the list of places. Edit it, then run `python3 scripts/places.py`

## Building

GitHub Actions does everything, so no Mac is needed.

- **Every push:** runs the tests and compiles.
- **Build iOS app, run by hand:** uploads to TestFlight. Needs the secrets `ASC_KEY_ID`, `ASC_ISSUER_ID`, `ASC_KEY_P8` and `APPLE_TEAM_ID`, plus an App Store Connect app record for `uk.teampr.dayoutradar`.
- **Simulator screenshots, run by hand:** pictures of each screen.
