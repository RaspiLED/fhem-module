# WFRAC: Mitsubishi-Heavy-Klimageräte lokal in FHEM

FHEM-Modul `72_WFRAC.pm` für Klimageräte von Mitsubishi Heavy Industries mit dem WLAN-Modul WF-RAC (App „Smart M-Air“). Es spricht direkt im Heimnetz mit dem Gerät (https, Port 51443), ohne Cloud.

**Teststand:** Frühe Fassung, in Betrieb an zwei Klimageräten mit WF-RAC-Firmware 033/222. Andere Firmwarestände sind nicht getestet. Schaltbefehle nutzen das Format ab dieser Firmware.

## Einrichten

1. `72_WFRAC.pm` in den Ordner `FHEM` der eigenen Installation kopieren.
2. In FHEM anlegen. Das Intervall in Sekunden ist optional (mindestens 30, sonst 120):

```
define klima WFRAC <IP-Adresse> [<Intervall>]
```

Wer zuerst nur mitlesen möchte, sperrt mit `attr klima readonly 1` alle Schaltbefehle.

## Befehle

| Befehl | Werte |
|---|---|
| `on`, `off` | |
| `mode` | auto, cool, heat, dry, fan |
| `desired-temp` | 18 bis 30 in Schritten von 0,5 |
| `fan` | auto, 1 bis 4 |
| `swingUD` | on, 1 bis 4 |
| `statusRequest` | fragt den Zustand sofort ab |

## Readings

- **Zustand:** `state`, `power`, `mode`, `desired-temp`, `fan`, `swingUD`, `hvacAction`
- **Messwerte:** `temperature`, `outdoorTemp`, `energyRun`
- **Gerät:** `compressor`, `defrost`, `error`, `firmware`, `presence`, `lastError`

## Attribute

- `readonly 1`: alle Schaltbefehle gesperrt
- `disable 1`: keine Abfragen und keine Befehle

Das WLAN-Modul verträgt nur eine Verbindung gleichzeitig. Das Zertifikat des Geräts wird nicht geprüft.

## Credits und Lizenz

Protokoll und Temperaturtabellen stammen aus [pywfrac](https://github.com/blues-sechseck/pywfrac) und der [Mitsubishi-WF-RAC-Integration für Home Assistant](https://github.com/jeatheak/Mitsubishi-WF-RAC-Integration) von **jeatheak** und **blues-sechseck**. Beide stehen unter der MIT-Lizenz, der Text liegt in [LICENSE-pywfrac-MIT.txt](LICENSE-pywfrac-MIT.txt).

Das FHEM-Modul selbst steht unter der GPL Version 2, siehe [Haupt-README](../README.md).
