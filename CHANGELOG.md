# Changelog

All notable changes to this resource are documented here.
This project follows [Semantic Versioning](https://semver.org/).

## [1.0.0] - 2026-07-07
### Added
- Citizen self-service kiosk to apply for a U.S. passport (fee + validity configurable).
- Employee-issued passports for `statedept` staff, with per-field overrides.
- Passport inspection and revocation.
- `ox_inventory` passport item carrying full metadata; using it opens the passport book NUI.
- Faithful passport data page with an ICAO 9303 TD3 machine-readable zone (correct 7-3-1 check digits).
- `/showpassport` to present your document to the nearest player.
- `esx_society` boss menu integration and society account.
- SQL install + uninstall scripts.

### Fixed
- NUI focus is now force-released on resource start/stop, and `Esc` always closes the book, preventing a stuck cursor. Added `/passportclose` as a manual recovery command.
