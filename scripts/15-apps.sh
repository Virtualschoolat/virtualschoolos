#!/bin/bash
# Läuft IM chroot nach 10-packages.sh: Firefox (Mozilla-APT, ohne Snap), Microsoft Edge, Google Chrome, Teams, Outlook und Copilot (Web-App), Evolution,
# alle 17 Crafting Apps von ArtCraft (native .deb, u. a. WordCraft) und Medienbearbeitung (GIMP, Shotcut, Audacity)
set -e
export DEBIAN_FRONTEND=noninteractive LC_ALL=C

apt-get install -y --no-install-recommends gnupg curl ca-certificates

# --- Firefox aus dem offiziellen Mozilla-APT-Repo ---
# Ubuntus "firefox" ist nur ein Snap-Platzhalter, daher Mozilla-Paket mit Vorrang
MOZ_FP=35BAA0B33E9EB396F59CA838C0BA5CE6DC6315A3
install -d -m 0755 /etc/apt/keyrings
curl -fsSL https://packages.mozilla.org/apt/repo-signing-key.gpg -o /etc/apt/keyrings/packages.mozilla.org.asc
FP=$(GNUPGHOME=$(mktemp -d) gpg -n -q --import --import-options import-show /etc/apt/keyrings/packages.mozilla.org.asc 2>/dev/null \
     | awk '/^pub/{getline; gsub(/ /,""); print; exit}')
[ "$FP" = "$MOZ_FP" ] || { echo "Mozilla-Schlüssel: Fingerabdruck stimmt nicht ($FP)"; exit 1; }
echo "deb [signed-by=/etc/apt/keyrings/packages.mozilla.org.asc] https://packages.mozilla.org/apt mozilla main" \
  > /etc/apt/sources.list.d/mozilla.list
cat > /etc/apt/preferences.d/mozilla <<'EOF'
Package: *
Pin: origin packages.mozilla.org
Pin-Priority: 1000
EOF
apt-get update
apt-get install -y firefox firefox-l10n-de

# Richtlinien: kein Standardbrowser-Dialog, keine Telemetrie, Sprache Deutsch
mkdir -p /etc/firefox/policies
cat > /etc/firefox/policies/policies.json <<'EOF'
{
  "policies": {
    "DontCheckDefaultBrowser": true,
    "DisableTelemetry": true,
    "DisableFirefoxStudies": true,
    "OverrideFirstRunPage": "",
    "RequestedLocales": ["de"]
  }
}
EOF
# Standardbrowser systemweit
cat > /etc/xdg/mimeapps.list <<'EOF'
[Default Applications]
x-scheme-handler/http=firefox.desktop
x-scheme-handler/https=firefox.desktop
text/html=firefox.desktop
application/vnd.openxmlformats-officedocument.wordprocessingml.document=ai.storyteller.wordcraft.desktop
EOF

# --- Microsoft Edge aus dem offiziellen Microsoft-APT-Repo ---
MS_FP=BC528686B50D79E339D3721CEB3E94ADBE1229CF
curl -fsSL https://packages.microsoft.com/keys/microsoft.asc -o /tmp/microsoft.asc
FP=$(GNUPGHOME=$(mktemp -d) gpg -n -q --import --import-options import-show /tmp/microsoft.asc 2>/dev/null \
     | awk '/^pub/{getline; gsub(/ /,""); print; exit}')
[ "$FP" = "$MS_FP" ] || { echo "Microsoft-Schlüssel: Fingerabdruck stimmt nicht ($FP)"; exit 1; }
gpg --dearmor < /tmp/microsoft.asc > /usr/share/keyrings/microsoft-edge.gpg
rm -f /tmp/microsoft.asc
# Dateiname wie vom Edge-Paket selbst verwendet, damit es keine doppelte Quelle anlegt
echo "deb [arch=amd64 signed-by=/usr/share/keyrings/microsoft-edge.gpg] https://packages.microsoft.com/repos/edge stable main" \
  > /etc/apt/sources.list.d/microsoft-edge.list
apt-get update
apt-get install -y microsoft-edge-stable
mkdir -p /etc/opt/edge/policies/managed
cat > /etc/opt/edge/policies/managed/virtualschool.json <<'EOF'
{
  "HideFirstRunExperience": true,
  "DefaultBrowserSettingEnabled": false,
  "ApplicationLocaleValue": "de"
}
EOF

# --- Google Chrome aus dem offiziellen Google-APT-Repo ---
# Nur den Google-Signaturschlüssel (Linux Packages Signing Authority) übernehmen, nichts sonst aus der Datei
GOOGLE_FP=EB4C1BFD4F042F6DDDCCEC917721F63BD38B4796
G=$(mktemp -d)
curl -fsSL https://dl.google.com/linux/linux_signing_key.pub -o $G/key.pub
GNUPGHOME=$G gpg -q --import $G/key.pub 2>/dev/null
GNUPGHOME=$G gpg --list-keys --with-colons $GOOGLE_FP | grep -q "^fpr:::::::::$GOOGLE_FP:" \
  || { echo "Google-Schlüssel $GOOGLE_FP nicht in linux_signing_key.pub"; exit 1; }
GNUPGHOME=$G gpg --export $GOOGLE_FP > /usr/share/keyrings/google-chrome.gpg
rm -rf $G
# Das Chrome-Paket soll die Quelle nicht selbst (ohne signed-by) neu anlegen
printf 'repo_add_once="false"\nrepo_reenable_on_distupgrade="false"\n' > /etc/default/google-chrome
echo "deb [arch=amd64 signed-by=/usr/share/keyrings/google-chrome.gpg] https://dl.google.com/linux/chrome/deb/ stable main" \
  > /etc/apt/sources.list.d/google-chrome.list
apt-get update
apt-get install -y google-chrome-stable
mkdir -p /etc/opt/chrome/policies/managed
cat > /etc/opt/chrome/policies/managed/virtualschool.json <<'EOF'
{
  "DefaultBrowserSettingEnabled": false,
  "MetricsReportingEnabled": false,
  "PromotionalTabsEnabled": false
}
EOF

# --- Microsoft Teams: für Linux gibt es nur die Web-App, Start als eigenes Fenster über Edge ---
cat > /usr/share/applications/vs-teams.desktop <<'EOF'
[Desktop Entry]
Type=Application
Name=Microsoft Teams
Comment=Teams als Web-App (in Microsoft Edge)
Exec=microsoft-edge-stable --app=https://teams.microsoft.com/ --class=vs-teams
Icon=microsoft-edge
StartupWMClass=vs-teams
Terminal=false
Categories=Network;Chat;Office;
Keywords=Teams;Microsoft;Besprechung;Chat;Unterricht;
EOF

# --- Microsoft 365 Copilot Chat: für Linux nur als Web-App, Start als eigenes Fenster über Edge ---
cat > /usr/share/applications/vs-copilot.desktop <<'EOF'
[Desktop Entry]
Type=Application
Name=Microsoft Copilot
Comment=Microsoft 365 Copilot Chat als Web-App (in Microsoft Edge, Anmeldung mit dem Schulkonto)
Exec=microsoft-edge-stable --app=https://m365.cloud.microsoft/chat --class=vs-copilot
Icon=microsoft-edge
StartupWMClass=vs-copilot
Terminal=false
Categories=Network;Office;
Keywords=Copilot;KI;Microsoft;Chat;
EOF

# --- Mail: Evolution mit Exchange/Microsoft 365 (EWS, Anmeldung per OAuth2), dazu Outlook als Web-App ---
apt-get install -y --no-install-recommends evolution evolution-ews evolution-plugins
cat > /usr/share/applications/vs-outlook.desktop <<'EOF'
[Desktop Entry]
Type=Application
Name=Outlook (Web)
Comment=Outlook im Web als eigenes Fenster (in Microsoft Edge)
Exec=microsoft-edge-stable --app=https://outlook.office.com/mail/ --class=vs-outlook
Icon=microsoft-edge
StartupWMClass=vs-outlook
Terminal=false
Categories=Network;Email;Office;
Keywords=Outlook;Mail;E-Mail;Microsoft;
EOF

# --- Medienbearbeitung: Bilder, Video, Audio ---
apt-get install -y --no-install-recommends gimp gimp-help-de shotcut audacity ffmpeg

# --- Crafting Apps von ArtCraft (https://getartcraft.com/apps), natives Linux, kein Wine nötig ---
# .deb aus den GitHub-Releases von github.com/storytold/<app>, SHA-256 geprüft.
# Neue Version: Zeile anpassen (Version + sha256 aus dem Release, Feld „digest“ der Datei *-linux-x86_64.deb)
CRAFT_APPS="
photocraft 0.24.6 56588294050866c4918ef84c8b50f19002ee9f34f5e8e85d787da04f6b72e1c2
vectorcraft 0.25.3 5f6833ad9c996fb77666905ea4dc7ac757a5915ad7a0992646601720d63e4ec4
filmcraft 0.21.1 3644393db48d52ce300378ccbae477dd05d0c939b7503cd63b2c588aba8cba81
lightcraft 0.22.0 e386b65f7a064eee76441aa1894fe41e5f840e783d3a0c7ed6b5c9638bbb7b85
pdfcraft 0.23.2 a3bb94c645d0fa77fc948dacf21199bdd3fd9812f0d506268a97507635e344f8
effectcraft 0.26.0 b14ea7e47d32d7445e0d107373528b619c49bccf3a9715e400b6f5632b5ee0d5
anicraft 0.3.0 764c5950435a77f84322456edebbba76dd93e274bfce1e05e90a9ce247a28d08
designcraft 0.22.0 f8f15868641670ca866fa065e2d414d50b9d9c452ddea4ac2a892043c242d4c7
figcraft 0.20.0 f828022e813801f990fc06b57f1392bb4cb12b0aeb11ba9a009c2be885701a98
texturecraft 0.7.3 560987de47b5e85fd78ca92b6b46ba2fad8259458bf505f809b029ee5044a9b3
materialcraft 0.5.0 86ca2e9a3d1e040ed791ee696b4a3a332cb8c5592ad7310156691941a4e53d22
soundcraft 0.21.0 8e568993a46d357abe7f943f8584d239484828f070eb2dbc6ebc2f1d9f6c750e
wordcraft 0.21.0 139cc656e75fb1a4c945dece297877d0c24c09138f58e58a0431965ff4b7b356
deckcraft 0.20.0 523211d540a89bf9e9750ed08dfe5b00a35a7c33e8b0fba3175d542601be58b7
cadcraft 0.21.0 642805540e9ba9bc92aea901e7020c0f30e0843752327f41af160c5dc79b1eba
gridcraft 0.20.0 d1ef4643993a770c53bb9b884550dd991c79ba7e8f41174750b8769c6c062958
craft-anything 0.7.0 565658dd814e51b342c93af69190a303e72fe0941de11125b4614a39edeab4a6
"
CRAFT_IDS=()
while read -r app ver sha; do
  [ -n "$app" ] || continue
  deb=${app}-${ver}-linux-x86_64.deb
  curl -fsSL --retry 3 -o /tmp/$deb https://github.com/storytold/${app}/releases/download/v${ver}/$deb
  echo "$sha  /tmp/$deb" | sha256sum -c -
  apt-get install -y /tmp/$deb
  pkg=$(dpkg-deb -f /tmp/$deb Package)
  rm -f /tmp/$deb
  for f in $(dpkg -L "$pkg" | grep -E '^/usr/share/applications/[^/]+\.desktop$'); do
    CRAFT_IDS+=("'$(basename "$f")'")
  done
done <<< "$CRAFT_APPS"

# Eigener Ordner „Crafting Apps“ in der App-Übersicht (dconf update folgt in 20-branding.sh)
mkdir -p /etc/dconf/db/local.d
CRAFT_LISTE=$(IFS=,; echo "${CRAFT_IDS[*]}")
cat > /etc/dconf/db/local.d/10-crafting-apps <<EOF
[org/gnome/desktop/app-folders]
folder-children=['Utilities', 'YaST', 'Pardus', 'Crafting']

[org/gnome/desktop/app-folders/folders/Crafting]
name='Crafting Apps'
apps=[${CRAFT_LISTE//,/, }]
EOF

apt-get clean
