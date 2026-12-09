# Virtualschool OS 24.04 – Build-Projekt

Live-System auf Basis Ubuntu 24.04 LTS (GNOME), Deutsch/Österreich, mit Virtualschool-Branding und Wine 9.0 für Windows-Lernprogramme (Worksheet Crafter u. a.).

Fertiges ISO (nicht im Repo, zu groß): SharePoint/OneDrive `Virtualschool_Workspace/Daten/ISOs/Virtualschool OS/`.

## Inhalt

| Pfad | Zweck |
|---|---|
| `scripts/10-packages.sh` | Pakete im chroot: Kernel, casper, GNOME, LibreOffice, Wine (64+32 Bit), ping/ip, Sprache de_AT |
| `scripts/15-apps.sh` | Firefox (Mozilla-APT, deutsch, Richtlinien) und WordCraft (natives .deb, SHA256-geprüft) |
| `scripts/25-sitzung.sh` | Sitzungsrichtlinie: nach Leerlauf sperren oder abmelden |
| `scripts/20-branding.sh` | Systemname, Live-Benutzer, Hintergrund, Dock, GDM-Logo, Plymouth-Bootsplash, Wine-Werkzeug, „Netzwerk testen“ |
| `scripts/30-iso.sh` | squashfs + hybrides BIOS/UEFI-ISO (grub-mkrescue) |
| `branding/` | Logo (SVG/PNG), Hintergrund, GRUB-Hintergrund, `vs-crafter`, `vs-netztest` |

## Bauen (Ubuntu 24.04 Host, als root)

```bash
apt install debootstrap squashfs-tools xorriso grub-pc-bin grub-efi-amd64-bin mtools librsvg2-bin
debootstrap --arch=amd64 --variant=minbase --components=main,restricted,universe,multiverse noble chroot http://archive.ubuntu.com/ubuntu/
for d in dev dev/pts proc sys run; do mount --bind /$d chroot/$d; done
cp /etc/resolv.conf chroot/etc/
cp scripts/10-packages.sh chroot/tmp/ && chroot chroot bash /tmp/10-packages.sh
cp scripts/15-apps.sh chroot/tmp/ && chroot chroot bash /tmp/15-apps.sh
# Optional: Crafter-Installer mitliefern
mkdir -p chroot/opt/virtualschool/crafter/installers && cp /pfad/*.exe chroot/opt/virtualschool/crafter/installers/
cp -r branding chroot/tmp/ && cp scripts/20-branding.sh chroot/tmp/ && chroot chroot bash /tmp/20-branding.sh
cp scripts/25-sitzung.sh chroot/tmp/ && chroot chroot bash /tmp/25-sitzung.sh
bash scripts/30-iso.sh      # -> out/virtualschool-os-24.04-amd64.iso
```

## Programme

| Programm | Quelle | Hinweis |
|---|---|---|
| Firefox (deutsch) | Mozilla-APT `packages.mozilla.org`, Vorrang vor Ubuntus Snap-Platzhalter | Standardbrowser, Richtlinien in `/etc/firefox/policies/policies.json` |
| WordCraft 0.18.1 | GitHub-Release `storytold/wordcraft`, Prüfsumme fest in `15-apps.sh` | natives Linux-Programm (kein Wine), inkl. `wordcraft-cli`; öffnet .docx standardmäßig. Neue Version: `WC_VER`/`WC_SHA` anpassen (SHA256SUMS.txt des Releases) |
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

## Logo tauschen

`branding/logo.svg` ist ein Nachbau. Originaldatei (SVG oder PNG ≥ 512 px) dort ablegen, PNGs neu rendern (`rsvg-convert`), Schritt 20 und 30 erneut ausführen.

## Live-System

- Benutzer `schule`, ohne Passwort, Hostname `virtualschool`
- Tastatur AT (nodeadkeys), Zeitzone Europe/Vienna
- Kein snapd. Browser: Firefox (Mozilla-APT)

## Offen für den Schulbetrieb

- Festplatten-Installer (z. B. Calamares) bzw. Ausrollen per Image
- Benutzer-/Rechte-Lockdown für Schülerkonten, Anmeldung gegen Entra ID/M365
