# Koop (bis zu vier Spieler)

Im Hauptmenü unter **Koop**. Der Einzelspieler ist davon unabhängig und hat seinen eigenen Spielstand.

## Sofort spielen: im selben Netzwerk (LAN)

1. Gastgeber: **Koop → Spiel hosten → Im selben Netzwerk**. Die Adresse steht kurz oben im Bild und im Pausenmenü.
2. Mitspieler: **Koop → Spiel beitreten**, Figur wählen, Adresse eingeben (z. B. `192.168.0.10`).

Windows fragt beim ersten Hosten nach einer Firewall-Freigabe (UDP-Port 7777). Bitte erlauben.

## Über das Internet: Epic Online Services einrichten (einmalig)

Kostenlos. Nur wer das Spiel zusammenstellt, braucht das Konto; Mitspieler brauchen keins.

1. Auf <https://dev.epicgames.com/portal> anmelden, eine Organisation und ein **Product** anlegen.
2. In **Product Settings** einen **Client** anlegen. Als Client Policy **Custom policy** wählen,
   **User is required** einschalten und unter Features mindestens **Lobbies** und **Peer2Peer**
   (mit allen ihren Aktionen) erlauben. Die Anmeldung läuft ohne Epic-Konto über die Geräte-ID ("Connect").
3. Im Projektordner eine Datei `eos_credentials.cfg` anlegen (neben `project.godot`):

```ini
[eos]
product_id="..."
sandbox_id="..."
deployment_id="..."
client_id="..."
client_secret="..."
```

Alle fünf Werte stehen in den Product Settings. Nimm für den Anfang die Werte der Live-Sandbox.

**Die Datei niemals ins Repository hochladen** (es ist öffentlich). Sie steht in `.gitignore`.
Beim Exportieren wird sie mit ins Spiel gepackt, Freunde brauchen also nur den exportierten Ordner.
Wer das Repository selbst klont, braucht eine Kopie der Datei.

Dann: **Koop → Spiel hosten → Über das Internet** und den sechsstelligen Code weitergeben.

Hinweis: Epic erkennt einen Spieler am Windows-Benutzer des PCs. Zum Testen über Epic braucht es
deshalb zwei PCs. Auf einem einzelnen PC geht der LAN-Weg mit `127.0.0.1`.

### Mitspieler auf dem Mac

Der Mac-Spieler braucht kein Epic-Konto, aber Godot 4.4.1, denselben Projektstand wie der Gastgeber
und eine Kopie von `eos_credentials.cfg` neben `project.godot`.

Wurde das Projekt als ZIP im Browser geladen, sperrt macOS die Epic-Bibliotheken. Einmal im Terminal
freigeben (Projektordner hinter den Befehl ziehen), danach Godot neu starten:

```
xattr -dr com.apple.quarantine 
```

Mit `git clone` geladene Projekte sind davon nicht betroffen.

## Regeln im Koop

- Die Gruppe bleibt zusammen: Reist einer in ein anderes Gebiet, kommen alle mit.
- Rasten heilt alle und bevölkert die Welt für alle neu.
- Gegner sind mit jedem Mitspieler 65 % zäher. Runen und Bossbelohnungen bekommt jeder.
- Parade, Ausweichen und Treffer rechnet der eigene Rechner.
- Menüs halten das Spiel nicht an.
- Wer fällt, kann von Mitspielern wiederbelebt werden. Außerhalb von Bosskämpfen steht man nach
  25 Sekunden selbst wieder auf. Fallen alle, geht es am Glutmal weiter.
- Die Welt speichert der Gastgeber (`coop_welt.json`), Mitspieler ihre Figur (`coop_figur.json`).
- Über das Ende der Geschichte entscheidet der Gastgeber.

## Level-Editor zu mehreren

Im Editor gibt es das Menü **Koop** (hosten oder beitreten). Maßgeblich sind die Karten des
Gastgebers, nur er speichert und legt Gebiete an. Kamera und Auswahl der anderen sind sichtbar.
Eigene Modelle und Materialien können während einer Sitzung nicht importiert oder geändert werden.

## Technik

`scripts/net/` enthält Verbindung (`net.gd`), Abgleich (`world_sync.gd`), Mitspielerfigur
(`remote_player.gd`), Menüs (`coop_menu.gd`) und Editor (`editor_sync.gd`).
Die Epic-Anbindung ist das Plugin [EOSG](https://github.com/3ddelano/epic-online-services-godot);
im Repository liegen die Bibliotheken für Windows und macOS (Intel und Apple Silicon).
