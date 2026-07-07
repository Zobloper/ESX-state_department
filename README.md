# State Department — U.S. Passport Issuance for FiveM (ESX)

A complete State Department resource for ESX. Citizens apply for an **American
passport** at a clerk's office, or a State Dept employee issues one by hand.
Every passport is a real `ox_inventory` item with metadata — and **using it opens
a faithful U.S. passport book**: a proper data page plus an ICAO 9303 machine-readable
zone with correct check digits.

![Passport preview](docs/preview.svg)

![License](https://img.shields.io/badge/license-MIT-blue)
![Framework](https://img.shields.io/badge/framework-ESX-orange)
![Built with](https://img.shields.io/badge/built%20with-ox__lib%20%7C%20ox__inventory-green)

## Features
- **Self-service kiosk** — citizens apply, pay a fee, and receive a passport built from their character record.
- **Clerk-issued passports** — `statedept` staff fill out an application for a nearby citizen, with per-field overrides.
- **Inspect & revoke** — view someone's document read-only, or seize and invalidate it.
- **Real item + NUI book** — the passport lives in `ox_inventory`; using it opens the passport UI.
- **ICAO-correct MRZ** — TD3 machine-readable zone generated with proper 7-3-1 check digits.
- **`/showpassport`** — present your document to the nearest player's screen.
- **Boss menu** — `esx_society` integration with a society account.
- **One config file** — locations, fee, validity, issue mode, birthplaces, and more.

## Requirements
- [es_extended](https://github.com/esx-framework/esx_core) (ESX)
- [ox_lib](https://github.com/overextended/ox_lib)
- [ox_inventory](https://github.com/overextended/ox_inventory)
- [oxmysql](https://github.com/overextended/oxmysql)

## Installation
1. Clone into your `resources` folder:
   ```bash
   cd resources
   git clone https://github.com/YOURNAME/state_department.git
   ```
2. Import **`install/state_department.sql`** into your database (creates the passport table, the `statedept` job + grades, and the society account).
3. Add the item from **`install/ox_inventory_items.lua`** into `ox_inventory/data/items.lua`.
4. Add to your `server.cfg`:
   ```
   ensure state_department
   ```
5. Restart. Walk to the marker (default near Mission Row) and press **E**.

## Usage
| Action | Who | How |
| --- | --- | --- |
| Apply for a passport | Any citizen | Kiosk at the office — pick a birthplace, pay the fee |
| Issue passport to citizen | `statedept` staff | Stand next to them, fill the form (blanks use their record) |
| Inspect a passport | Anyone | Stand in front of a person, "Inspect" |
| Revoke a passport | `statedept` staff | "Revoke" — seizes and invalidates it |
| Open your passport | Holder | Use the item in your inventory |
| Present your passport | Holder | `/showpassport` to the nearest player |

## Configuration
All settings live in [`config.lua`](config.lua):

| Setting | Default | Description |
| --- | --- | --- |
| `Config.Job` | `statedept` | Employee job name (matches the SQL) |
| `Config.IssueMode` | `both` | `self`, `employee`, or `both` |
| `Config.Fee` | `75` | Passport processing fee |
| `Config.PaymentAccount` | `bank` | `bank` or `money` |
| `Config.ValidYears` | `10` | Validity length |
| `Config.OneActiveOnly` | `true` | Limit to one active passport per citizen |
| `Config.Locations` | Mission Row | Ped, blip, kiosk/boss toggles per office |
| `Config.BirthPlaces` | list | Selectable places of birth |
| `Config.DefaultPhoto` | URL | Headshot shown on the passport |

### Photos
By default the passport shows a placeholder silhouette. If you run a mugshot
resource, edit `getPhoto()` in `server.lua` to return your headshot URL.

## Commands
| Command | Description |
| --- | --- |
| `/showpassport` | Present your passport to the nearest player |
| `/passportclose` | Manually release the UI if a cursor ever gets stuck |

## Adapting to legacy ESX / other stacks
This targets the modern **ox** stack. To run on older setups:
- **No ox_inventory** → swap the `exports.ox_inventory` calls for your inventory's API and trigger the NUI from your "use item" handler.
- **No ox_lib** → replace `lib.callback`, `lib.inputDialog`, `lib.registerContext`, `lib.notify`, `lib.showTextUI`. The NUI in `html/` is framework-agnostic — it just needs `SendNUIMessage({ action = 'open', data = meta })`.

## Uninstall
Run [`install/uninstall.sql`](install/uninstall.sql) to remove the job, grades,
society account, and passport table.

## License
[MIT](LICENSE) © 2026 Zobeir

## Credits
Built on [Overextended](https://github.com/overextended)'s ox libraries and the ESX framework.
