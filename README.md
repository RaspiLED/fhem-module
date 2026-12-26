# FHEM-Module und Erweiterungen

Module und Modulerweiterungen für die Hausautomatisierung [FHEM](https://fhem.de/).
Dies ist kein offizielles FHEM-Repository. Änderungen an vorhandenen Modulen liegen auch als Patch für deren Entwickler bei.

## Inhalt

Jedes Modul hat einen eigenen Ordner mit eigener Anleitung.

| Ordner | Zweck | Stand |
|---|---|---|
| [`nanoleaf-auroraevents`](nanoleaf-auroraevents/) | Neues Zusatzmodul `98_AuroraEvents.pm`: meldet Änderungen am Nanoleaf sofort | Version 0.1 |
| [`hue-https`](hue-https/) | Geändertes `30_HUEBridge.pm`: spricht die v1-API der Hue Bridge per https an | Basis Rev. 26438, an echter Bridge getestet |

## Credits

- **justme1968** ([GitHub: justme-1968](https://github.com/justme-1968)) ist laut FHEM-[MAINTAINER.txt](https://svn.fhem.de/trac/browser/trunk/fhem/MAINTAINER.txt) der Betreuer der Originalmodule `30_HUEBridge.pm` und `31_Aurora.pm`. Ohne diese Module gäbe es die Erweiterungen für Nanoleaf und Hue nicht.
- **Rudolf König** hat FHEM gegründet und hält das Copyright an `fhem.pl` (seit 2005).
- Danke auch an die FHEM-Community und den FHEM e.V.
- **RaspiLED**: Idee, Test und Betrieb der Erweiterungen, entstanden mit Hilfe von Claude (KI).

Die genannten Entwickler sind an diesem Repository nicht beteiligt. Fehler in den Erweiterungen bitte hier melden, nicht bei ihnen.

## Kontakt

RaspiLED, hier auf GitHub oder unter demselben Namen im [FHEM-Forum](https://forum.fhem.de/).

## Lizenz

[GNU General Public License, Version 2](LICENSE), wie FHEM selbst. Ohne jede Gewährleistung.

„Hue“ und „Nanoleaf“ sind Marken der jeweiligen Inhaber. Es besteht keine Verbindung zu den Herstellern.
