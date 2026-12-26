# 30_HUEBridge mit https

Geändertes Hue-Bridge-Modul auf Basis von Rev. 26438 von justme1968.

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

## Patch anwenden

Die Änderung liegt auch als Patch gegen das FHEM-SVN bei. Im Verzeichnis oberhalb von `fhem/` eines SVN-Checkouts:

```
patch -p1 < 30_HUEBridge-https.patch
```

Das Modul in diesem Ordner enthält gegenüber dem Patch zusätzlich eine Kommentarzeile, die es als geändert kennzeichnet.

## Credits und Lizenz

Siehe [Haupt-README](../README.md). GPL Version 2.
