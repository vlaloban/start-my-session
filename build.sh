#!/bin/bash
set -eu
cd "$(dirname "$0")"
app="${BUILD_DIR:-$HOME/Applications}/Start My Session.app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
swiftc -swift-version 5 -parse-as-library -target "$(uname -m)"-apple-macosx14.0 Sources/*.swift -o "$app/Contents/MacOS/StartMySession"
cp Resources/{*.svg,session.zsh,LICENSE,AppIcon.icns} "$app/Contents/Resources/"
for provider in openai anthropic; do
cat > "$app/Contents/Resources/$provider.command" <<SCRIPT
#!/bin/zsh -f
exec /usr/bin/env -i HOME="\$HOME" USER="\$USER" /bin/zsh -f "\${0:h}/session.zsh" $provider login
SCRIPT
chmod +x "$app/Contents/Resources/$provider.command"
done
cat > "$app/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<plist version="1.0"><dict>
<key>CFBundleIconFile</key><string>AppIcon.icns</string>
<key>CFBundleExecutable</key><string>StartMySession</string>
<key>CFBundleName</key><string>Start My Session</string>
<key>CFBundleIdentifier</key><string>app.startmysession.mac</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleVersion</key><string>1</string>
<key>LSUIElement</key><true/>
<key>LSMultipleInstancesProhibited</key><true/>
<key>NSHighResolutionCapable</key><true/>
</dict></plist>
PLIST
codesign --force --sign - "$app"
