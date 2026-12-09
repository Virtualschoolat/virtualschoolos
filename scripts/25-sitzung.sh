#!/bin/bash
# Läuft IM chroot. Zentrale Sitzungsrichtlinie: nach Leerlauf sperren oder abmelden.
set -e
B=/tmp/branding
install -m 755 $B/vs-sitzung-waechter  /usr/local/bin/vs-sitzung-waechter
install -m 755 $B/vs-sitzung-einstellen /usr/local/bin/vs-sitzung-einstellen
install -m 755 $B/vs-sitzung-anwenden  /usr/local/sbin/vs-sitzung-anwenden

DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends libnotify-bin pkexec >/dev/null 2>&1 \
  || DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends libnotify-bin policykit-1

mkdir -p /etc/virtualschool
cat > /etc/virtualschool/sitzung.conf <<'EOF'
# Virtualschool Sitzungsrichtlinie
# AKTION: sperren | abmelden | aus
AKTION=sperren
LEERLAUF_MINUTEN=15
# Vorwarnung vor dem Abmelden in Sekunden
WARNUNG_SEKUNDEN=60
# Mitglieder dieser Gruppe sind ausgenommen (leer = niemand)
AUSNAHME_GRUPPE=
EOF

cat > /etc/xdg/autostart/vs-sitzung-waechter.desktop <<'EOF'
[Desktop Entry]
Type=Application
Name=Virtualschool Sitzungswächter
Exec=/usr/local/bin/vs-sitzung-waechter
NoDisplay=true
X-GNOME-Autostart-enabled=true
OnlyShowIn=GNOME;
EOF

cat > /usr/share/applications/vs-sitzung-einstellen.desktop <<'EOF'
[Desktop Entry]
Type=Application
Name=Sitzung bei Inaktivität (Admin)
Comment=Festlegen, ob nach Leerlauf gesperrt oder abgemeldet wird
Exec=/usr/local/bin/vs-sitzung-einstellen
Icon=system-lock-screen
Terminal=false
Categories=Settings;System;
Keywords=Sperren;Abmelden;Leerlauf;Inaktivität;Timeout;
EOF

/usr/local/sbin/vs-sitzung-anwenden
