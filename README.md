# FHEM-Erweiterungen für Nanoleaf und Philips Hue

Ergänzungen zu zwei Modulen der Hausautomatisierung [FHEM](https://fhem.de/).
Dies ist kein offizielles FHEM-Repository. Die Änderungen sind auch als Patches für den Entwickler der Originalmodule gedacht.

## Inhalt

| Datei | Zweck | Stand |
|---|---|---|
| `FHEM/98_AuroraEvents.pm` | Neues Zusatzmodul: meldet Änderungen am Nanoleaf (an/aus, Helligkeit, Farbe, Effekt) sofort statt erst bei der nächsten Abfrage | Version 0.1 |
| `FHEM/30_HUEBridge.pm` | Hue-Bridge-Modul, künftig mit https statt http | noch die unveränderte Originalfassung (Rev. 26438), Patch in Arbeit |
| `patches/` | Dieselben Änderungen als Patch gegen das FHEM-SVN | |

## Nanoleaf: AuroraEvents

Das Modul ergänzt das offizielle `31_Aurora.pm`, das unverändert bleibt. IP-Adresse und Token übernimmt es vom vorhandenen Aurora-Gerät.

1. `98_AuroraEvents.pm` in den Ordner `FHEM` der eigenen Installation kopieren.
2. In FHEM anlegen, `nano` ist dabei der Name des vorhandenen Aurora-Geräts:

```
define nanoEvents AuroraEvents nano
```

Alle Befehle, Readings und Attribute stehen in der Hilfe am Ende der Moduldatei.

## Patches anwenden

Im Verzeichnis oberhalb von `fhem/` eines SVN-Checkouts:

```
patch -p1 < 98_AuroraEvents.patch
```

## Credits

- **justme1968** ([GitHub: justme-1968](https://github.com/justme-1968)) ist laut FHEM-[MAINTAINER.txt](https://svn.fhem.de/trac/browser/trunk/fhem/MAINTAINER.txt) der Betreuer der Originalmodule `30_HUEBridge.pm` und `31_Aurora.pm`. Ohne diese Module gäbe es die Erweiterungen hier nicht.
- **Rudolf König** hat FHEM gegründet und hält das Copyright an `fhem.pl` (seit 2005).
- Danke auch an die FHEM-Community und den FHEM e.V.
- **RaspiLED**: Idee, Test und Betrieb der Erweiterungen, entstanden mit Hilfe von Claude (KI).

Die genannten Entwickler sind an diesem Repository nicht beteiligt. Fehler in den Erweiterungen bitte hier melden, nicht bei ihnen.

## Lizenz

[GNU General Public License, Version 2](LICENSE), wie FHEM selbst. Ohne jede Gewährleistung.

„Hue“ und „Nanoleaf“ sind Marken der jeweiligen Inhaber. Es besteht keine Verbindung zu den Herstellern.
