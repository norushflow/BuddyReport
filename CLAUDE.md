# BuddyReport

Ein Addon für Retail und Forever. `BuddyReport.toc` bestimmt Interfaces, Version und Ladefolge. Eigenständig, lokale SavedVariables, ein Berichtsfenster. Lizenzierte lokale Schriften nie in Git oder ZIP.

- Prüfen: `./tools/check.sh` (mit WoW-Pfad als Argument auch gegen `.build.info`). ZIP: `./tools/release.sh`.
- `.pkgmeta` muss zur ZIP-Dateiliste passen, `CHANGELOG.md` ist der CurseForge-Changelog.

## Fehlererfassung

BuddyReport nutzt die Lua-Error-Handler-API des Clients und verkettet den vorhandenen Handler. Blizzard schützt `AddLuaErrorHandler` mit `issecure()` ([Retail-Quelle](https://github.com/Gethe/wow-ui-source/blob/297d7aa/Interface/AddOns/Blizzard_ScriptErrors/Blizzard_ScriptErrors.lua)). BugGrabber übernimmt seinen Handler selbst und meldet `BugGrabber.BugGrabbed`; das wird ohne Abhängigkeit beobachtet. Fehler vor dem Laden oder privat behandelte Fehler sind nicht garantiert erfassbar.

## Spieltest

Je Client einzeln, nur BuddyReport aktiv; in Forever vor `/br` einloggen. Lua-Tests simulieren nur die API.

1. Addon-Liste (Name, Icon, Version), Minimap-Icon mit Tooltip, Öffnen per Klick und `/br`, Icon verschieben und nach Reload prüfen.
2. `/console scriptErrors 0`, leeren Bericht erzeugen: Edition, Build, Sprache, Addon-Liste.
3. Zweimal getrennt `/run error("BuddyReport smoke test")`: Meldung, Stack, Zähler 2, rotes Icon bis zum Löschen.
4. Bericht mit Strg+A, Strg+C kopieren, letzte Stack-Zeile prüfen; bei langem Bericht Scrollen und Auswahl.
5. Fehler übersteht Reload; nach Löschen leer. Mit `scriptErrors 1` das Blizzard-Popup prüfen, Einstellung zurücksetzen.
6. Mit BugGrabber: Erfassungsquelle und Zähler prüfen.

## Release

CurseForge 1804151, Wago ZKbq0461. Release (nur nach Freigabe): TOC-Version und `CHANGELOG.md` (Englisch, erster Abschnitt `## VERSION`) auf `main`, dann Tag `vVERSION` pushen. `-beta.N` in Version und Tag veröffentlicht im Beta-Kanal. Der Workflow „Release“ lädt mit dem BigWigs-Packager zu CurseForge, Wago und GitHub; „Run workflow“ baut und prüft nur. Läufe nie wiederholen, ohne die drei Plattformen zu prüfen. Der alte CurseForge-Webhook muss aus bleiben.
