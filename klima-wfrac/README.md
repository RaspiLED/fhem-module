# WFRAC: Mitsubishi-Heavy-Klimageräte lokal in FHEM

[English manual](README.en.md)

FHEM-Modul `72_WFRAC.pm` für Klimageräte von Mitsubishi Heavy Industries mit dem WLAN-Modul WF-RAC (App „Smart M-Air“). Es spricht direkt im Heimnetz mit dem Gerät (Port 51443, https oder bei älterer Firmware http), ohne Cloud.

**Teststand:** In Betrieb an zwei Klimageräten mit WF-RAC-Firmware 033/222. Dort sind auch Lamellen links/rechts, 3D-Auto und Timer getestet (31.12.2026). Mit der älteren Firmware 010/131 funktioniert das Modul laut Rückmeldung im FHEM-Forum ebenfalls. 010/142 ist bisher nur mit simulierten Geräten getestet.

## Einrichten

1. `72_WFRAC.pm` in den Ordner `FHEM` der eigenen Installation kopieren.
2. Für Firmware mit https wird das Perl-Modul IO::Socket::SSL gebraucht (Debian-Paket `libio-socket-ssl-perl`).
3. In FHEM anlegen. Das Intervall in Sekunden ist optional (mindestens 30, sonst 120):

```
define klima WFRAC <IP-Adresse> [<Intervall>]
```

### Ältere Firmware (z. B. 010/131)

Protokoll und Anmeldeverfahren erkennt das Modul selbst. Lesen geht sofort. Zum Schalten braucht ältere Firmware eine angemeldete Operator-ID, dafür gibt es zwei Wege:

- **Neu anmelden:** einmal `set klima register`. Das Gerät hat nur vier Plätze und gibt sie nie selbst frei. Vor dem Löschen in FHEM deshalb `set klima unregister` ausführen.
- **Vorhandene ID nutzen:** `attr klima operatorId <ID>`, bei Bedarf auch `attr klima deviceId <ID>`. Beide dürfen höchstens 36 Zeichen lang sein.

Ab MCU-Firmware 140 bis 199 oder 220 bis 299 (ZT-Reihe: ab WLAN-Firmware 40) ist das nicht nötig, dort dient die MAC des Geräts als Konto.

Wer zuerst nur mitlesen möchte, sperrt mit `attr klima readonly 1` alle Schaltbefehle.

## Befehle

| Befehl | Werte |
|---|---|
| `on`, `off` | |
| `mode` | auto, cool, heat, dry, fan |
| `desired-temp` | 18 bis 30 in Schritten von 0,5 |
| `fan` | auto, 1 bis 4 |
| `swingUD` | Lamelle oben/unten: on (schwenken), 1 (oben) bis 4 (unten) |
| `swingLR` | Lamellen links/rechts: on (schwenken), 1 links/links, 2 links/Mitte, 3 Mitte/Mitte, 4 Mitte/rechts, 5 rechts/rechts, 6 links/rechts, 7 rechts/links |
| `auto3D` | on, off. `swingUD` und `swingLR` beenden 3D-Auto |
| `on-for-timer`, `off-for-timer` | Sekunden |
| `on-till`, `off-till` | Uhrzeit, z. B. 22:30 |
| `register`, `unregister` | Operator-ID am Gerät anmelden oder wieder abmelden |
| `statusRequest` | fragt den Zustand sofort ab |

Die Timer laufen in FHEM, nicht im Klimagerät. `on-for-timer` und `off-for-timer` gehen bei einem FHEM-Neustart verloren.

## Readings

- **Zustand:** `state`, `power`, `mode`, `desired-temp`, `fan`, `swingUD`, `swingLR`, `auto3D`, `hvacAction`
- **Messwerte:** `temperature`, `outdoorTemp`, `energyRun`
- **Gerät:** `compressor`, `defrost`, `error`, `firmware`, `presence`, `lastError`, `account`
- **Unbestätigt:** `selfClean` und `timerActive`. Die Bedeutung dieser Bits ist nicht gesichert.

Manche Geräte melden Lamellen links/rechts und 3D-Auto nicht zurück. Dann zeigen `swingLR` und `auto3D` den zuletzt von FHEM gesendeten Wert, vorher `unknown`.

Eine Filterwarnung gibt es noch nicht, weil das passende Bit nicht bekannt ist. Das Internal `RAW` zeigt dafür die Rohdaten des Zustands.

## Attribute

- `readonly 1`: alle Schaltbefehle gesperrt
- `disable 1`: keine Abfragen und keine Befehle
- `protocol auto|https|http`: Vorgabe auto
- `account auto|V1|V2`: Anmeldeverfahren, Vorgabe auto (nach Firmware)
- `operatorId`, `deviceId`: siehe „Ältere Firmware“

Das WLAN-Modul verträgt nur eine Verbindung gleichzeitig. Das Zertifikat des Geräts wird nicht geprüft.

## Credits und Lizenz

Protokoll und Temperaturtabellen stammen aus [pywfrac](https://github.com/blues-sechseck/pywfrac) und der [Mitsubishi-WF-RAC-Integration für Home Assistant](https://github.com/jeatheak/Mitsubishi-WF-RAC-Integration) von **jeatheak** und **blues-sechseck**. Beide stehen unter der MIT-Lizenz, der Text liegt in [LICENSE-pywfrac-MIT.txt](LICENSE-pywfrac-MIT.txt).

Der Hinweis auf die ältere Firmware 010/131 und das Timer-Bit stammt von **Bison** aus dem FHEM-Forum.

Das FHEM-Modul selbst steht unter der GPL Version 2, siehe [Haupt-README](../README.md).
