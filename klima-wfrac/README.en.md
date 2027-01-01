# WFRAC: local control of Mitsubishi Heavy air conditioners in FHEM

[Deutsche Anleitung](README.md)

FHEM module `72_WFRAC.pm` for air conditioners by Mitsubishi Heavy Industries with the WLAN module WF-RAC (app "Smart M-Air"). It talks to the unit directly in the local network (port 51443, https, or http with older firmware). No cloud is involved.

**Test status:** In use on two units with WF-RAC firmware 033/222. Horizontal vanes, 3D auto and timers were tested there as well (31 December 2026). A user in the FHEM forum reports that it also works with the older firmware 010/131. 010/142 has only been tested with simulated units so far.

## Setup

1. Copy `72_WFRAC.pm` into the `FHEM` folder of your installation.
2. Firmware that uses https requires the Perl module IO::Socket::SSL (Debian package `libio-socket-ssl-perl`).
3. Define the device in FHEM. The interval in seconds is optional (at least 30, default 120):

```
define ac WFRAC <IP address> [<interval>]
```

### Older firmware (e.g. 010/131)

The module detects protocol and account type by itself. Reading works right away. To accept commands, older firmware needs a registered operator id. There are two ways:

- **Register a new one:** call `set ac register` once. The unit has only four slots and never frees them by itself. Call `set ac unregister` before deleting the device in FHEM.
- **Use an existing id:** `attr ac operatorId <id>`, and `attr ac deviceId <id>` if needed. Both can be at most 36 characters long.

This is not necessary for MCU firmware 140 to 199 or 220 to 299 (ZT series: WLAN firmware 40 or later). There the MAC address of the unit serves as the account.

If you only want to read at first, block all commands with `attr ac readonly 1`.

## Commands

| Command | Values |
|---|---|
| `on`, `off` | |
| `mode` | auto, cool, heat, dry, fan |
| `desired-temp` | 18 to 30 in steps of 0.5 |
| `fan` | auto, 1 to 4 |
| `swingUD` | vertical vane: on (swinging), 1 (top) to 4 (bottom) |
| `swingLR` | horizontal vanes: on (swinging), 1 left/left, 2 left/center, 3 center/center, 4 center/right, 5 right/right, 6 left/right, 7 right/left |
| `auto3D` | on, off. `swingUD` and `swingLR` end 3D auto |
| `on-for-timer`, `off-for-timer` | seconds |
| `on-till`, `off-till` | time, e.g. 22:30 |
| `register`, `unregister` | register an operator id with the unit, or remove it |
| `statusRequest` | polls the unit immediately |

The timers run in FHEM, not in the air conditioner. `on-for-timer` and `off-for-timer` are lost when FHEM restarts.

## Readings

- **Status:** `state`, `power`, `mode`, `desired-temp`, `fan`, `swingUD`, `swingLR`, `auto3D`, `hvacAction`
- **Measurements:** `temperature`, `outdoorTemp`, `energyRun`
- **Unit:** `compressor`, `defrost`, `error`, `firmware`, `presence`, `lastError`, `account`
- **Unconfirmed:** `selfClean` and `timerActive`. The meaning of these bits is not certain.

Some units do not report the horizontal vanes and 3D auto. In that case `swingLR` and `auto3D` show the value last sent by FHEM, and `unknown` before that.

There is no filter warning yet because the matching bit is not known. The internal `RAW` shows the raw status data.

## Attributes

- `readonly 1`: blocks all commands
- `disable 1`: no polling and no commands
- `protocol auto|https|http`: default auto
- `account auto|V1|V2`: account type, default auto (chosen from the firmware)
- `operatorId`, `deviceId`: see "Older firmware"

The WLAN module can only handle one connection at a time. The certificate of the unit is not verified. Messages in `lastError` are in German.

## Credits and license

Protocol and temperature tables come from [pywfrac](https://github.com/blues-sechseck/pywfrac) and the [Mitsubishi WF-RAC integration for Home Assistant](https://github.com/jeatheak/Mitsubishi-WF-RAC-Integration) by **jeatheak** and **blues-sechseck**. Both are published under the MIT license, see [LICENSE-pywfrac-MIT.txt](LICENSE-pywfrac-MIT.txt).

The hint about the older firmware 010/131 and the timer bit came from **Bison** in the FHEM forum.

The FHEM module itself is licensed under the GPL version 2, see the [main README](../README.md).
