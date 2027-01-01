# Here Comes the Horde – 10 Prestige-Herzen für Spielstand 1

Kleiner Mod für **Here Comes the Horde** (Steam, Version 1.2.4).
Er gibt Spielstand 1 (Slot 1) **10 Prestige-Herzen** (Corrupted Hearts, `moriana_hearts=10`).
Der Spielstand wird nicht gelöscht: Stufe 30, Talente, Seelen und alles andere bleiben, wie sie sind.

## Benutzung

1. **Spiel schließen** (wichtig, sonst überschreibt das Spiel den Stand).
2. `give_10_hearts.bat` doppelklicken.
3. Spiel starten. Im Talent-Bildschirm stehen 10 Prestige-Herzen zur Verfügung.

Der Mod legt vorher eine Sicherung in
`%LOCALAPPDATA%\HereComesTheHorde\backups\slot1-<Datum-Uhrzeit>\` an.
Zum Rückgängigmachen die Dateien von dort zurückkopieren.

## Was der Mod macht

- Ändert in `%LOCALAPPDATA%\HereComesTheHorde\Campaign.ini` nur den Eintrag `moriana_hearts=10`.
- Zieht den `[profile]`-Schnappschuss in `CampaignRun.ini` mit, falls die Datei existiert.
- Berechnet die Prüfsummen neu (FNV-1a 64, Offset `0x14650FB0739D0383`), damit das Spiel den Stand akzeptiert.
- Alle anderen Zeilen und die Stufe bleiben unverändert.

## Optionen

`give_prestige_hearts.ps1` kann auch direkt aufgerufen werden:

```
powershell -NoProfile -ExecutionPolicy Bypass -File give_prestige_hearts.ps1 -Slot 1 -Hearts 10
```

- `-Slot 1` = `Campaign.ini`, `-Slot N` (N > 1) = `Campaign-N.ini`.
- `-Hearts` setzt die Anzahl der Prestige-Herzen (Standard: 10).
- `-SaveDir` überschreibt den Speicherordner (z. B. für Tests).
