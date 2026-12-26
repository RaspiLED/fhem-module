# FHEM-Erweiterungen für Nanoleaf und Philips Hue

Ergänzungen zu zwei Modulen der Hausautomatisierung [FHEM](https://fhem.de/).
Dies ist kein offizielles FHEM-Repository. Die Änderungen sind auch als Patches für den Entwickler der Originalmodule gedacht.

## Inhalt

| Datei | Zweck | Stand |
|---|---|---|
| `FHEM/98_AuroraEvents.pm` | Neues Zusatzmodul: meldet Änderungen am Nanoleaf (an/aus, Helligkeit, Farbe, Effekt) sofort statt erst bei der nächsten Abfrage | Version 0.1 |
| `FHEM/30_HUEBridge.pm` | Geändertes Hue-Bridge-Modul: spricht die v1-API per https statt http an | Basis Rev. 26438, an echter Bridge getestet |
| `patches/` | Dieselben Änderungen als Patch gegen das FHEM-SVN | |

## Nanoleaf: AuroraEvents

Das Modul ergänzt das offizielle `31_Aurora.pm`, das unverändert bleibt. IP-Adresse und Token übernimmt es vom vorhandenen Aurora-Gerät.

1. `98_AuroraEvents.pm` in den Ordner `FHEM` der eigenen Installation kopieren.
2. In FHEM anlegen, `nano` ist dabei der Name des vorhandenen Aurora-Geräts:

```
define nanoEvents AuroraEvents nano
```

Alle Befehle, Readings und Attribute stehen in der Hilfe am Ende der Moduldatei.

## Hue: https für 30_HUEBridge

Neue Firmware der Hue Bridge soll laut Ankündigung des Herstellers kein http mehr unterstützen. Das geänderte Modul bringt dafür das Attribut `https` mit:

- `1`: immer https
- `0`: immer http
- nicht gesetzt: https, wenn die Bridge die v2-API hat oder nicht auf http antwortet, sonst http (zum Beispiel v1-Bridge oder deCONZ)

Für https wird das Perl-Modul `IO::Socket::SSL` gebraucht. Das Zertifikat der Bridge wird nicht geprüft, wie schon bisher bei den v2-Zugriffen.

**Teststand:** An einer echten Hue Bridge (v2) getestet: Schalten, Dimmen und Weißton, https automatisch gewählt sowie http und https per Attribut erzwungen. Dazu Tests mit FHEM 6.4 und simulierten Bridges (v1, v2, v2 nur mit https, deCONZ). Nicht getestet: Pairing, eine echte v1-Bridge, echtes deCONZ und die Hue Bridge Pro.

Installation: Original sichern, `30_HUEBridge.pm` in den Ordner `FHEM` kopieren und in FHEM ausführen:

```
reload 30_HUEBridge.pm
```

Ein FHEM-Update kann die Datei wieder überschreiben. Dagegen hilft das `global`-Attribut `exclude_from_update`.

## Patches anwenden

Im Verzeichnis oberhalb von `fhem/` eines SVN-Checkouts:

```
patch -p1 < 98_AuroraEvents.patch
patch -p1 < 30_HUEBridge-https.patch
```

Das Modul unter `FHEM/` enthält gegenüber dem Hue-Patch zusätzlich eine Kommentarzeile, die es als geändert kennzeichnet.

## Credits

- **justme1968** ([GitHub: justme-1968](https://github.com/justme-1968)) ist laut FHEM-[MAINTAINER.txt](https://svn.fhem.de/trac/browser/trunk/fhem/MAINTAINER.txt) der Betreuer der Originalmodule `30_HUEBridge.pm` und `31_Aurora.pm`. Ohne diese Module gäbe es die Erweiterungen hier nicht.
- **Rudolf König** hat FHEM gegründet und hält das Copyright an `fhem.pl` (seit 2005).
- Danke auch an die FHEM-Community und den FHEM e.V.
- **RaspiLED**: Idee, Test und Betrieb der Erweiterungen, entstanden mit Hilfe von Claude (KI).

Die genannten Entwickler sind an diesem Repository nicht beteiligt. Fehler in den Erweiterungen bitte hier melden, nicht bei ihnen.

## Kontakt

RaspiLED, hier auf GitHub oder unter demselben Namen im [FHEM-Forum](https://forum.fhem.de/).

## Lizenz

[GNU General Public License, Version 2](LICENSE), wie FHEM selbst. Ohne jede Gewährleistung.

„Hue“ und „Nanoleaf“ sind Marken der jeweiligen Inhaber. Es besteht keine Verbindung zu den Herstellern.
