# AuroraEvents: Nanoleaf-Änderungen sofort in FHEM

Zusatzmodul (Version 0.1), das an/aus, Helligkeit, Farbe und Effekt sofort meldet statt erst bei der nächsten Abfrage.

Das Modul ergänzt das offizielle `31_Aurora.pm`, das unverändert bleibt. IP-Adresse und Token übernimmt es vom vorhandenen Aurora-Gerät.

1. `98_AuroraEvents.pm` in den Ordner `FHEM` der eigenen Installation kopieren.
2. In FHEM anlegen, `nano` ist dabei der Name des vorhandenen Aurora-Geräts:

```
define nanoEvents AuroraEvents nano
```

Alle Befehle, Readings und Attribute stehen in der Hilfe am Ende der Moduldatei.

## Patch anwenden

Die Änderung liegt auch als Patch gegen das FHEM-SVN bei. Im Verzeichnis oberhalb von `fhem/` eines SVN-Checkouts:

```
patch -p1 < 98_AuroraEvents.patch
```

## Credits und Lizenz

Siehe [Haupt-README](../README.md). GPL Version 2.
