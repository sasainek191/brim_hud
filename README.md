# brim_hud

Free roleplay HUD by Brimvark Studio for **Qbox, QBCore, ESX and standalone** servers. No dependencies, no build step.

![Brim HUD](https://raw.githubusercontent.com/sasainek191/brim_hud/main/docs/cover.jpg)

Help and news: [Brimvark Discord](https://discord.gg/24RhsnDbhD)

## Install

1. Download `brim_hud.zip` from the [latest release](https://github.com/sasainek191/brim_hud/releases/latest) and unpack it into `resources`. Keep the folder name.
2. Remove or stop your old HUD (`qbx_hud`, `qb-hud`, `esx_hud`, ...).
3. Add `ensure brim_hud` to `server.cfg` after your framework.
4. Optional language: `setr brim:locale "cs"`. Without it the HUD uses `ox:locale`, `esx:locale`, then the txAdmin language.

## Features

- Voice, health, armour, hunger, thirst, stress, stamina and oxygen. Tiles that do not matter right now stay hidden.
- Cash, bank, job, player ID and server name
- Compass with street and area
- Speed, RPM, gear, fuel, lights, indicators, door lock, seatbelt and engine warnings
- Own layout for cars, motorcycles, bicycles, boats, submarines, helicopters, planes, trains and parachutes
- Built-in seatbelt with sound that turns itself off when another seatbelt script runs. Belted players have to unbuckle before they can get out (`Config.Seatbelt.lockExit`)
- Indicators on the arrow keys, visible to other players
- Every player can move and resize the HUD, change colour, units and minimap, or turn on streamer mode
- Czech, English, French, German, Polish, Portuguese, Slovak, Spanish

| Command | What it does |
| --- | --- |
| `/hud` | Settings |
| `/cinema` | Black bars, HUD hidden |
| `B` | Seatbelt |
| `←` `→` | Indicators, driver only |

Keys can be rebound in the GTA settings.

Server options are in `config.lua`. `Config.Minimap.playersCanChange = false` locks the minimap for everyone. To add a language, copy `locales/en.json` and translate the values.

## Screenshots

| | |
| --- | --- |
| ![Car](https://raw.githubusercontent.com/sasainek191/brim_hud/main/docs/car.jpg)<br>Car | ![Night drive](https://raw.githubusercontent.com/sasainek191/brim_hud/main/docs/night.jpg)<br>Night drive |
| ![Plane](https://raw.githubusercontent.com/sasainek191/brim_hud/main/docs/plane.jpg)<br>Plane | ![Helicopter](https://raw.githubusercontent.com/sasainek191/brim_hud/main/docs/helicopter.jpg)<br>Helicopter |
| ![Boat](https://raw.githubusercontent.com/sasainek191/brim_hud/main/docs/boat.jpg)<br>Boat | ![Submarine](https://raw.githubusercontent.com/sasainek191/brim_hud/main/docs/submarine.jpg)<br>Submarine |
| ![Parachute](https://raw.githubusercontent.com/sasainek191/brim_hud/main/docs/parachute.jpg)<br>Parachute | ![On foot](https://raw.githubusercontent.com/sasainek191/brim_hud/main/docs/status.jpg)<br>On foot |
| ![Settings, opened with /hud](https://raw.githubusercontent.com/sasainek191/brim_hud/main/docs/settings.jpg)<br>Settings, opened with /hud | ![Moving elements](https://raw.githubusercontent.com/sasainek191/brim_hud/main/docs/move.jpg)<br>Moving elements |

## Where the data comes from

| Data | Source |
| --- | --- |
| Money, job | qbx_core, qb-core, es_extended |
| Hunger, thirst, stress | Qbox state bags, QBCore metadata and `hud:client:*` events, `esx_status` |
| Voice | pma-voice, SaltyChat, YACA, mumble-voip, TokoVOIP, others through `setVoice` |
| Fuel | ox_fuel state bag, otherwise the game's own fuel level (`Config.GetFuel`) |
| Seatbelt | built in, qbx_seatbelt, qb-smallresources, esx_cruisecontrol |

The HUD only displays stress. It does not add or remove it.

## Client exports

```lua
exports.brim_hud:setVisible(false)      -- hide the HUD, for example in a character creator
exports.brim_hud:isVisible()
exports.brim_hud:set('hunger', 80)      -- cash, bank, job, grade, hunger, thirst, stress
exports.brim_hud:setVoice({ range = 2, ranges = 3, talking = true, radio = false, muted = false })
exports.brim_hud:setSeatbelt(true)
exports.brim_hud:isSeatbeltOn()
```

`set` is meant for standalone servers. A framework overwrites the value with its next update.

## License

The code is licensed under [GPL-3.0](LICENSE). The seatbelt sounds come from [qbx_seatbelt](https://github.com/Qbox-project/qbx_seatbelt) (GPL-3.0). The Brimvark Sans font and the Brimvark name and logo are not part of that license. Please don't use them outside brim_hud, and use your own name and logo if you publish a modified version.

---
Brimvark Studio is not approved, sponsored or endorsed by Rockstar Games.
