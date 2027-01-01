# FHEM-Module und Erweiterungen

Module und Modulerweiterungen für die Hausautomatisierung [FHEM](https://fhem.de/).
Dies ist kein offizielles FHEM-Repository. Änderungen an vorhandenen Modulen liegen auch als Patch für deren Entwickler bei.

## Inhalt

Jedes Modul hat einen eigenen Ordner mit eigener Anleitung.

| Ordner | Zweck | Stand |
|---|---|---|
| [`nanoleaf-auroraevents`](nanoleaf-auroraevents/) | Neues Zusatzmodul `98_AuroraEvents.pm`: meldet Änderungen am Nanoleaf sofort | Version 0.1 |
| [`hue-https`](hue-https/) | Geändertes `30_HUEBridge.pm`: spricht die v1-API der Hue Bridge per https an | Basis Rev. 26438, an echter Bridge getestet |
| [`klima-wfrac`](klima-wfrac/) | Neues Modul `72_WFRAC.pm`: steuert Mitsubishi-Heavy-Klimageräte mit WF-RAC-WLAN-Modul lokal | Frühe Fassung, in Betrieb mit Firmware 033/222 |

## Credits

- **justme1968** ([GitHub: justme-1968](https://github.com/justme-1968)) ist laut FHEM-[MAINTAINER.txt](https://svn.fhem.de/trac/browser/trunk/fhem/MAINTAINER.txt) der Betreuer der Originalmodule `30_HUEBridge.pm` und `31_Aurora.pm`. Ohne diese Module gäbe es die Erweiterungen für Nanoleaf und Hue nicht.
- **jeatheak** und **blues-sechseck** haben mit [pywfrac](https://github.com/blues-sechseck/pywfrac) und der [WF-RAC-Integration für Home Assistant](https://github.com/jeatheak/Mitsubishi-WF-RAC-Integration) Protokoll und Temperaturtabellen für das Klima-Modul geliefert.
- **Rudolf König** hat FHEM gegründet und hält das Copyright an `fhem.pl` (seit 2005).
- Danke auch an die FHEM-Community und den FHEM e.V.
- **RaspiLED**: Idee, Test und Betrieb der Erweiterungen, entstanden mit Hilfe von Claude (KI).

Die genannten Entwickler sind an diesem Repository nicht beteiligt. Fehler in den Erweiterungen bitte hier melden, nicht bei ihnen.

## Kontakt

RaspiLED, hier auf GitHub oder unter demselben Namen im [FHEM-Forum](https://forum.fhem.de/).

## Lizenz

[GNU General Public License, Version 2](LICENSE), wie FHEM selbst. Ohne jede Gewährleistung.
Für die übernommenen Teile im Klima-Modul gilt zusätzlich die [MIT-Lizenz](klima-wfrac/LICENSE-pywfrac-MIT.txt) der Ursprungsprojekte.

„Hue“, „Nanoleaf“ und „Mitsubishi“ sind Marken der jeweiligen Inhaber. Es besteht keine Verbindung zu den Herstellern.

## Tests

In `<Modul>/t` liegen Tests im FHEM-Testformat. Sie laufen gegen nachgebaute Geräte auf `127.0.0.1` und brauchen keine Hardware. Im FHEM-Verzeichnis, mit dem Modul in `FHEM/` und den Dateien aus `t/` in `t/`, startet man einen Test so (in `t/fhem.cfg` genügt die Zeile `attr global modpath .`): `perl fhem.pl -t t/01_datenblock.t`. Dafür ein Test-FHEM nehmen, nicht das laufende.
