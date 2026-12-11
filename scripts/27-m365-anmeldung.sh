#!/bin/bash
# Läuft IM chroot nach 26-fernwartung.sh: Anmeldung mit Microsoft-365-Konten (Entra ID) über Himmelblau.
# - Anmeldebildschirm (GDM), Sperrbildschirm, sudo, Terminal: Benutzername@schule.at + Kennwort, MFA nach Schulrichtlinie
# - Gerät tritt beim ersten Anmelden Entra ID bei (join_type = join)
# - Einmalanmeldung (SSO) in Edge, Chrome und Firefox
# Die Schule legt ihre Domain mit der App „Microsoft-365-Anmeldung (Admin)“ fest (vs-m365-einrichten).
set -e
export DEBIAN_FRONTEND=noninteractive
B=/tmp/branding

apt-get install -y --no-install-recommends gnupg curl ca-certificates patch jq dconf-cli tpm2-tools

# --- Himmelblau-Paketquelle (signiertes APT-Repo des Projekts, Kanal „latest“ = aktuelle stabile Version) ---
HB_FP=E87FD8D463A5E4814B9CDBA90CC0D4002C425E03
G=$(mktemp -d)
curl -fsSL https://packages.himmelblau-idm.org/himmelblau.asc -o $G/himmelblau.asc
GNUPGHOME=$G gpg -q --import $G/himmelblau.asc 2>/dev/null
GNUPGHOME=$G gpg --list-keys --with-colons $HB_FP | grep -q "^fpr:::::::::$HB_FP:" \
  || { echo "Himmelblau-Schlüssel $HB_FP nicht gefunden"; exit 1; }
GNUPGHOME=$G gpg --export $HB_FP > /usr/share/keyrings/himmelblau.gpg
rm -rf $G
echo "deb [arch=amd64 signed-by=/usr/share/keyrings/himmelblau.gpg] https://packages.himmelblau-idm.org/stable/latest/deb/ubuntu24.04/ ./" \
  > /etc/apt/sources.list.d/himmelblau.list
apt-get update

# nscd verträgt sich nicht mit dem Himmelblau-NSS-Modul
if dpkg -s nscd >/dev/null 2>&1; then
  systemctl disable nscd 2>/dev/null || true
  systemctl mask nscd 2>/dev/null || ln -sf /dev/null /etc/systemd/system/nscd.service
fi

# Grundkonfiguration vor der Installation, damit die Pakete sie vorfinden
mkdir -p /etc/himmelblau
cat > /etc/himmelblau/himmelblau.conf <<'EOF'
# Virtualschool OS – Anmeldung mit Microsoft 365 (Himmelblau)
# Einstellen am Gerät: App „Microsoft-365-Anmeldung (Admin)“ oder diese Datei bearbeiten,
# danach: systemctl restart himmelblaud himmelblaud-tasks
# Alle Optionen: man himmelblau.conf
[global]
# Domain der Schule, mit der sich Benutzer anmelden (Teil nach dem @). Ohne Eintrag gilt die Domain
# des ersten Benutzers, der sich anmeldet – deshalb vor der Ausgabe an Schüler festlegen.
# domain = schule.at

# Nur diese Benutzer (UPN) bzw. Entra-Gruppen (Objekt-ID) dürfen sich anmelden; leer = alle der Domain
# pam_allow_groups =

# Mitglieder dieser Entra-Gruppen (Objekt-ID) bekommen Administratorrechte (sudo)
# sudo_groups =

# Pflicht unter Debian/Ubuntu: Benutzerordner und lokale Gruppen
local_groups = users
home_attr = CN
home_alias = CN
use_etc_skel = true

# Gerät beim ersten Anmelden in Entra ID aufnehmen
join_type = join
EOF

# himmelblau-apparmor bringt eigene Fassungen von Dateien unter /etc/apparmor.d/local mit (z. B. usr.sbin.cupsd),
# die Ubuntu leer anlegt – ohne --force-confnew fragt dpkg nach und der Bau bleibt stehen
apt-get install -y --no-install-recommends -o Dpkg::Options::=--force-confnew \
  himmelblau nss-himmelblau pam-himmelblau himmelblau-apparmor \
  himmelblau-qr-greeter himmelblau-broker himmelblau-sso himmelblau-sso-policies

# PAM (Anmeldung) und NSS (Benutzer auflösen) – die Pakete richten das ein, hier nur absichern
pam-auth-update --enable himmelblau
grep -q 'himmelblau' /etc/nsswitch.conf || /usr/share/nss-himmelblau/update-nss add
systemctl enable himmelblaud.socket himmelblaud-tasks.socket 2>/dev/null || true
systemctl enable himmelblaud.service himmelblaud-tasks.service 2>/dev/null || true

# Anmeldebildschirm: keine Benutzerliste, Schüler tippen ihren Microsoft-365-Benutzernamen ein
# (Hinweistext ergänzt die Admin-App um die Domain der Schule)
mkdir -p /etc/dconf/db/gdm.d /etc/dconf/profile
[ -f /etc/dconf/profile/gdm ] || printf 'user-db:user\nsystem-db:gdm\nfile-db:/usr/share/gdm/greeter-dconf-defaults\n' > /etc/dconf/profile/gdm
cat > /etc/dconf/db/gdm.d/10-virtualschool-m365 <<'EOF'
[org/gnome/login-screen]
disable-user-list=true
banner-message-enable=true
banner-message-text='Anmeldung mit dem Schulkonto (Microsoft 365)'
EOF
dconf update

# Admin-App zum Festlegen von Domain, erlaubten Gruppen und Admin-Gruppen
install -m 755 $B/vs-m365-einrichten /usr/local/bin/vs-m365-einrichten
cat > /usr/share/applications/vs-m365-einrichten.desktop <<'EOF'
[Desktop Entry]
Type=Application
Name=Microsoft-365-Anmeldung (Admin)
Comment=Domain der Schule und erlaubte Gruppen für die Anmeldung mit Microsoft 365 festlegen
Exec=/usr/local/bin/vs-m365-einrichten
Icon=system-users
Terminal=false
Categories=Settings;System;
Keywords=Microsoft;365;Entra;Anmeldung;Login;Domain;Schulkonto;
EOF

apt-get clean
