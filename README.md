# Virtualschool OS 24.04 – Build-Projekt

Live-System auf Basis Ubuntu 24.04 LTS (GNOME), Deutsch/Österreich, mit Virtualschool-Branding, Office-, Medien- und Microsoft-365-Programmen, Fernwartung und Wine 9.0 für Windows-Lernprogramme (Worksheet Crafter u. a.).

Fertiges ISO (nicht im Repo, zu groß): SharePoint/OneDrive `Virtualschool_Workspace/Daten/ISOs/Virtualschool OS/`.

## Inhalt

| Pfad | Zweck |
|---|---|
| `scripts/10-packages.sh` | Pakete im chroot: Kernel, casper, GNOME, LibreOffice, Wine (64+32 Bit), ping/ip, Sprache de_AT |
| `scripts/15-apps.sh` | Firefox (Mozilla-APT), Microsoft Edge (Microsoft-APT), Teams/Outlook/Copilot als Web-Apps, Evolution (Mail, Exchange/M365), GIMP, Shotcut, Audacity, alle 17 Crafting Apps von ArtCraft (WordCraft, PhotoCraft, VectorCraft …) |
| `scripts/25-sitzung.sh` | Sitzungsrichtlinie: nach Leerlauf sperren oder abmelden |
| `scripts/27-m365-anmeldung.sh` | Anmeldung mit Microsoft-365-Konten (Himmelblau): GDM, sudo, Entra-Beitritt, SSO in Edge/Chrome/Firefox; Admin-App `vs-m365-einrichten` |
| `scripts/26-fernwartung.sh` | Xorg statt Wayland, Fernwartungsagent (`vs-agent_*.deb` aus dem Repo fernwartung) |
| `scripts/branding-render.py` | rendert Hintergrund, GRUB-Bild, Anmelde-Logo und Symbole aus `branding/quelle` (einmalig, Ergebnis im Repo) |
| `scripts/20-branding.sh` | Systemname, Live-Benutzer, Hintergrund, Dock, GDM-Logo, Plymouth-Bootsplash, Wine-Werkzeug, „Netzwerk testen“ |
| `scripts/30-iso.sh` | squashfs + hybrides BIOS/UEFI-ISO (grub-mkrescue) |
| `branding/` | gerenderte Logos, Hintergrund, GRUB-Hintergrund, `vs-crafter`, `vs-netztest` |
| `branding/quelle/` | Logo „make IT simple and secure“, Bildmarke, Hintergrundbild und Schriften der ServerApp Web, Vorlage `branding.html` |

## Bauen (Ubuntu 24.04 Host, als root)

```bash
apt install debootstrap squashfs-tools xorriso grub-pc-bin grub-efi-amd64-bin mtools librsvg2-bin
debootstrap --arch=amd64 --variant=minbase --components=main,restricted,universe,multiverse noble chroot http://archive.ubuntu.com/ubuntu/
for d in dev dev/pts proc sys run; do mount --bind /$d chroot/$d; done
cp -L /etc/resolv.conf chroot/etc/   # nur für den Build; 30-iso.sh stellt auf systemd-resolved um
cp scripts/10-packages.sh chroot/tmp/ && chroot chroot bash /tmp/10-packages.sh
cp scripts/15-apps.sh chroot/tmp/ && chroot chroot bash /tmp/15-apps.sh
# Optional: Crafter-Installer mitliefern
mkdir -p chroot/opt/virtualschool/crafter/installers && cp /pfad/*.exe chroot/opt/virtualschool/crafter/installers/
cp -r branding chroot/tmp/ && cp scripts/20-branding.sh chroot/tmp/ && chroot chroot bash /tmp/20-branding.sh
cp scripts/25-sitzung.sh chroot/tmp/ && chroot chroot bash /tmp/25-sitzung.sh
# Fernwartung: Paket aus der Pipeline „Linux“ im Repo fernwartung (Artefakt vs-agent-linux)
mkdir -p chroot/tmp/pakete && cp /pfad/vs-agent_*.deb chroot/tmp/pakete/
cp scripts/26-fernwartung.sh chroot/tmp/ && chroot chroot bash /tmp/26-fernwartung.sh
cp scripts/27-m365-anmeldung.sh chroot/tmp/ && chroot chroot bash /tmp/27-m365-anmeldung.sh
bash scripts/30-iso.sh      # -> out/virtualschool-os-24.04-amd64.iso
```

### Bauen über GitHub Actions

Workflow **„ISO bauen“** (Actions › ISO bauen › Run workflow) baut dieselben Schritte auf einem GitHub-Runner und legt
`virtualschool-os-24.04-amd64.iso` als Artefakt ab (14 Tage). Für den Fernwartungsagenten braucht das Repo das Secret
`FERNWARTUNG_TOKEN` (Lesezugriff auf Virtualschoolat/fernwartung); fehlt es, wird ohne Fernwartung gebaut.

## Programme

| Programm | Quelle | Hinweis |
|---|---|---|
| Firefox (deutsch) | Mozilla-APT `packages.mozilla.org`, Vorrang vor Ubuntus Snap-Platzhalter | Standardbrowser, Richtlinien in `/etc/firefox/policies/policies.json` |
| Crafting Apps (17) | GitHub-Releases `storytold/<app>` (PhotoCraft, VectorCraft, FilmCraft, LightCraft, PDFCraft, EffectCraft, AniCraft, DesignCraft, FigCraft, TextureCraft, MaterialCraft, SoundCraft, WordCraft, DeckCraft, CADCraft, GridCraft, Craft Anything), Prüfsummen fest in `15-apps.sh` (`CRAFT_APPS`) | native Linux-Programme (kein Wine), eigener App-Ordner „Crafting Apps“; WordCraft öffnet .docx standardmäßig. Neue Version: Zeile in `CRAFT_APPS` anpassen (Version + sha256 aus dem Release) |
| Google Chrome | Google-APT `dl.google.com` (nur der Schlüssel EB4C 1BFD … D38B 4796 wird übernommen) | Richtlinien in `/etc/opt/chrome/policies/managed/virtualschool.json` |
| Microsoft Edge | Microsoft-APT `packages.microsoft.com` (Schlüssel-Fingerabdruck geprüft) | Richtlinien in `/etc/opt/edge/policies/managed/virtualschool.json` |
| Microsoft Teams, Outlook, Copilot | Starter `vs-teams`, `vs-outlook`, `vs-copilot` | für Linux gibt es keine Desktop-Apps; Web-App als eigenes Fenster in Edge |
| Evolution | Ubuntu | Mail, Kalender, Kontakte; `evolution-ews` für Exchange/Microsoft 365 (OAuth2) |
| GIMP, Shotcut, Audacity | Ubuntu | Medienbearbeitung: Bild, Video, Audio (mit ffmpeg) |
| Netzwerk testen | `vs-netztest` | pingt Gateway, 1.1.1.1 und www.virtualschool.at; im Terminal `vs-netztest <ziel>` |

## Crafter-Programme (Wine)

- App **„Windows-Programme installieren“** (im Dock) richtet eine Wine-Umgebung (Windows 10, 64 Bit) unter `~/.local/share/virtualschool/wine` ein.
- Liegen Installer in `/opt/virtualschool/crafter/installers`, werden sie zur Auswahl angeboten, sonst Dateiauswahl.
- `.exe`/`.msi` lassen sich auch per Doppelklick installieren.
- Installierte Programme erscheinen im App-Menü (Wine legt die Starter an).
- Lizenzpflichtige Installer sind nicht enthalten.

## Sitzung bei Inaktivität (zentrale Richtlinie)

Zentral in `/etc/virtualschool/sitzung.conf`, für Benutzer gesperrt (dconf-Locks):

| Wert | Bedeutung |
|---|---|
| `AKTION=sperren` | Nach Leerlauf nur sperren, Programme bleiben offen (Standard) |
| `AKTION=abmelden` | Nach Leerlauf abmelden, vorher Warnung (`WARNUNG_SEKUNDEN`) |
| `AKTION=aus` | Nichts tun |
| `LEERLAUF_MINUTEN` | Zeit ohne Aktivität (Standard 15) |
| `AUSNAHME_GRUPPE` | Gruppe, die ausgenommen ist, z. B. `sudo` |

Ändern: App **„Sitzung bei Inaktivität (Admin)“** (Admin-Kennwort) oder Datei bearbeiten und `sudo vs-sitzung-anwenden` ausführen. Gilt ab der nächsten Anmeldung.

## Branding

Neues Logo und Gestaltung wie die Anmeldeseite der ServerApp Web: Hintergrundbild mit Ring, Bildmarke weiß,
„make IT simple“ mit „and secure“ in Schreibschrift (Figtree/Caveat). Quelle ist `wwwroot` im Repo serverapp-web-app.
Das Logo „make IT simple and secure“ liegt im System unter `/usr/share/virtualschool/virtualschool-logo-secure.png`.

Ändern: Dateien in `branding/quelle` tauschen bzw. `branding.html` anpassen, dann
`python3 scripts/branding-render.py` (braucht python3-playwright mit Chromium oder Chrome), Schritt 20 und 30 erneut ausführen.

## Anmeldung mit Microsoft 365

Über [Himmelblau](https://github.com/himmelblau-idm/himmelblau) (signiertes APT-Repo `packages.himmelblau-idm.org`, Kanal `latest`, Schlüssel E87F D8D4 … 2C42 5E03):

- Anmeldebildschirm, Sperrbildschirm, sudo und Terminal mit `name@domain` und Kennwort; MFA nach den Regeln der Schule (Conditional Access), QR-Code am Anmeldebildschirm
- Gerät tritt beim ersten Anmelden Entra ID bei (`join_type = join`), Benutzerordner wird angelegt
- Einmalanmeldung in Edge, Chrome und Firefox (`himmelblau-sso`, Erweiterung per Richtlinie)
- Lokale Konten (z. B. `schule`) funktionieren weiter

Einrichten an der Schule: App **„Microsoft-365-Anmeldung (Admin)“** oder `sudo vs-m365-einrichten --domain schule.at [--erlaubt <Gruppen-ID>] [--admins <Gruppen-ID>]`.
**Die Domain vor der Ausgabe an Schüler festlegen** – sonst gilt die Domain des ersten Benutzers, der sich anmeldet.
Konfiguration: `/etc/himmelblau/himmelblau.conf`, Status: `aad-tool status`. In Entra ID muss Benutzern der Gerätebeitritt erlaubt sein.

## Fernwartung

`vs-agent` (Repo fernwartung) läuft als systemd-Dienst und startet erst, wenn `/etc/virtualschool/agent.toml` mit
Gerätezertifikat abgelegt ist (Vorlage: `/usr/share/doc/vs-agent/agent.example.toml`). GDM ist auf Xorg gestellt,
weil Wayland keinen unbeaufsichtigten Zugriff erlaubt. Anmeldung der Lehrkräfte nur über Microsoft 365.

## Live-System

- Benutzer `schule`, ohne Passwort, Hostname `virtualschool`
- Tastatur AT (nodeadkeys), Zeitzone Europe/Vienna
- Kein snapd. Browser: Firefox (Standard), Microsoft Edge, Google Chrome
- Sitzung: GNOME auf Xorg (für die Fernwartung)

## Offen für den Schulbetrieb

- Festplatten-Installer (z. B. Calamares) bzw. Ausrollen per Image
- Benutzer-/Rechte-Lockdown für Schülerkonten, Anmeldung gegen Entra ID/M365
