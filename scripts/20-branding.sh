#!/bin/bash
# Läuft IM chroot. Erwartet Assets unter /tmp/branding
set -e
B=/tmp/branding
S=/usr/share/virtualschool
mkdir -p $S /usr/share/backgrounds/virtualschool /opt/virtualschool/crafter/installers
cp $B/logo-*.png $S/
# Logo „make IT simple and secure“ und Bildmarke (wie ServerApp Web) für Programme und Dokumente
cp $B/quelle/virtualschool-logo-secure.png $B/quelle/virtualschool-logo.png $B/quelle/virtualschool-mark-weiss.svg $S/
cp $B/wallpaper.png /usr/share/backgrounds/virtualschool/virtualschool.png
cp $B/logo-256.png /usr/share/pixmaps/virtualschool.png

# GNOME-Erweiterung „Virtualschool Start“: Logo + „Start“ statt Aktivitäten, Leiste im Virtualschool-Grün
mkdir -p /usr/share/gnome-shell/extensions
cp -r "$B/gnome-extension/virtualschool-start@virtualschool.at" /usr/share/gnome-shell/extensions/
chmod -R a+rX /usr/share/gnome-shell/extensions/virtualschool-start@virtualschool.at
# GNOME-Erweiterung „Virtualschool Uhr“: Uhrzeit und Datum unten links auf dem Hintergrund
cp -r "$B/gnome-extension/virtualschool-uhr@virtualschool.at" /usr/share/gnome-shell/extensions/
chmod -R a+rX /usr/share/gnome-shell/extensions/virtualschool-uhr@virtualschool.at

# --- Systemname ---
dpkg-divert --local --rename --add /usr/lib/os-release >/dev/null 2>&1 || true
ln -sfn ../usr/lib/os-release /etc/os-release
cat > /usr/lib/os-release <<'EOF'
PRETTY_NAME="Virtualschool OS 24.04"
NAME="Virtualschool OS"
VERSION_ID="24.04"
VERSION="24.04 LTS (basiert auf Ubuntu Noble)"
VERSION_CODENAME=noble
ID=ubuntu
ID_LIKE=debian
HOME_URL="https://www.virtualschool.at/"
SUPPORT_URL="https://www.virtualschool.at/"
BUG_REPORT_URL="https://www.virtualschool.at/"
UBUNTU_CODENAME=noble
LOGO=virtualschool
EOF
cat > /etc/lsb-release <<'EOT'
DISTRIB_ID=Ubuntu
DISTRIB_RELEASE=24.04
DISTRIB_CODENAME=noble
DISTRIB_DESCRIPTION="Virtualschool OS 24.04"
EOT
echo "Virtualschool OS 24.04 \\n \\l" > /etc/issue
echo "Virtualschool OS 24.04" > /etc/issue.net

# --- Live-Benutzer ---
cat > /etc/casper.conf <<'EOF'
export USERNAME="schule"
export USERFULLNAME="Virtualschool"
export HOST="virtualschool"
export BUILD_SYSTEM="Ubuntu"
export FLAVOUR="Virtualschool"
EOF

# --- GNOME-Standards (dconf) ---
mkdir -p /etc/dconf/profile /etc/dconf/db/local.d
printf 'user-db:user\nsystem-db:local\n' > /etc/dconf/profile/user
cat > /etc/dconf/db/local.d/00-virtualschool <<'EOF'
[org/gnome/desktop/background]
picture-uri='file:///usr/share/backgrounds/virtualschool/virtualschool.png'
picture-uri-dark='file:///usr/share/backgrounds/virtualschool/virtualschool.png'
picture-options='zoom'
primary-color='#1D2A12'

[org/gnome/desktop/screensaver]
picture-uri='file:///usr/share/backgrounds/virtualschool/virtualschool.png'

[org/gnome/desktop/interface]
color-scheme='prefer-dark'
accent-color='green'
clock-show-weekday=true

[org/gnome/desktop/input-sources]
sources=[('xkb', 'at+nodeadkeys')]

[org/gnome/shell]
favorite-apps=['firefox.desktop', 'microsoft-edge.desktop', 'google-chrome.desktop', 'vs-teams.desktop', 'vs-copilot.desktop', 'org.gnome.Evolution.desktop', 'org.gnome.Nautilus.desktop', 'ai.storyteller.wordcraft.desktop', 'libreoffice-writer.desktop', 'libreoffice-calc.desktop', 'libreoffice-impress.desktop', 'vs-crafter.desktop', 'vs-netztest.desktop', 'org.gnome.Terminal.desktop']
enabled-extensions=['ubuntu-appindicators@ubuntu.com', 'ding@rastersoft.com', 'virtualschool-start@virtualschool.at', 'virtualschool-uhr@virtualschool.at']
welcome-dialog-last-shown-version='99'

[org/gnome/desktop/wm/preferences]
button-layout='appmenu:minimize,maximize,close'

[org/gnome/desktop/privacy]
report-technical-problems=false
EOF
dconf update

# --- Anmeldebildschirm ---
mkdir -p /etc/gdm3
cat > /etc/gdm3/greeter.dconf-defaults <<'EOF'
[org/gnome/login-screen]
logo='/usr/share/virtualschool/logo-gdm.png'
disable-user-list=false

[org/gnome/desktop/interface]
color-scheme='prefer-dark'
EOF

# --- Plymouth-Bootsplash ---
T=/usr/share/plymouth/themes/virtualschool
mkdir -p $T
cp $S/logo-160.png $T/logo.png
cat > $T/virtualschool.plymouth <<'EOF'
[Plymouth Theme]
Name=Virtualschool
Description=Virtualschool Bootsplash
ModuleName=script

[script]
ImageDir=/usr/share/plymouth/themes/virtualschool
ScriptFile=/usr/share/plymouth/themes/virtualschool/virtualschool.script
EOF
cat > $T/virtualschool.script <<'EOF'
Window.SetBackgroundTopColor(0.2, 0.282, 0.059);
Window.SetBackgroundBottomColor(0.114, 0.165, 0.071);
logo.image = Image("logo.png");
logo.sprite = Sprite(logo.image);
logo.x = Window.GetWidth()/2 - logo.image.GetWidth()/2;
logo.y = Window.GetHeight()/2 - logo.image.GetHeight()/2 - 30;
logo.sprite.SetPosition(logo.x, logo.y, 1);
t = Image.Text("make IT simple", 0.6, 0.749, 0.224, 1, "Sans 18");
ts = Sprite(t); ts.SetPosition(Window.GetWidth()/2 - t.GetWidth()/2, logo.y + logo.image.GetHeight() + 24, 1);
logo.sprite.SetOpacity(1);
EOF
update-alternatives --install /usr/share/plymouth/themes/default.plymouth default.plymouth $T/virtualschool.plymouth 200
update-alternatives --set default.plymouth $T/virtualschool.plymouth

# --- Wine / Crafter ---
install -m 755 $B/vs-crafter /usr/local/bin/vs-crafter
cat > /usr/share/applications/vs-crafter.desktop <<'EOF'
[Desktop Entry]
Type=Application
Name=Windows-Programme installieren
Comment=Worksheet Crafter und andere Windows-Lernprogramme per Wine einrichten
Exec=/usr/local/bin/vs-crafter
Icon=virtualschool
Terminal=false
Categories=Education;System;
Keywords=Crafter;Worksheet;Wine;Windows;
EOF
cat > /opt/virtualschool/crafter/installers/LIESMICH.txt <<'EOF'
Hier die Windows-Installer (.exe/.msi) der Crafter-Programme ablegen,
z. B. Worksheet Crafter. Beim Image-Bau werden sie mit ins ISO übernommen.
Installation am Gerät: App „Windows-Programme installieren“ starten.
EOF
# .exe/.msi per Doppelklick mit Wine öffnen
cat > /usr/share/applications/vs-wine-open.desktop <<'EOF'
[Desktop Entry]
Type=Application
Name=Mit Wine installieren/öffnen
Exec=/usr/local/bin/vs-crafter %f
Icon=wine
NoDisplay=true
MimeType=application/x-ms-dos-executable;application/x-msdownload;application/x-msi;application/x-ms-installer;
EOF
update-desktop-database /usr/share/applications || true

# --- Netzwerk testen (ping) ---
install -m 755 $B/vs-netztest /usr/local/bin/vs-netztest
cat > /usr/share/applications/vs-netztest.desktop <<'EOF'
[Desktop Entry]
Type=Application
Name=Netzwerk testen
Comment=Verbindung zu Router, Internet und Namensauflösung prüfen (ping)
Exec=/usr/local/bin/vs-netztest
Icon=network-workgroup
Terminal=false
Categories=Network;System;
Keywords=ping;Netzwerk;Internet;WLAN;Verbindung;
EOF
update-desktop-database /usr/share/applications || true

# --- Kein Ubuntu-Pro/Motd-Werbung ---
rm -f /etc/update-motd.d/10-help-text /etc/update-motd.d/50-motd-news 2>/dev/null || true

# --- initramfs mit Plymouth-Theme neu bauen ---
update-initramfs -u -k all
