#!/bin/bash
set -euo pipefail

cd "$(dirname "$0")"

PROJECT_DIR="$(pwd)"
ARCHIVE_PATH="$PROJECT_DIR/build/Aura.xcarchive"
ENTITLEMENTS="$PROJECT_DIR/build/aura_entitlements.plist"
STAGE_DIR="/private/tmp/aura_ipa_stage"

rm -rf Payload build DerivedData Aura.ipa "$STAGE_DIR"
mkdir -p build "$STAGE_DIR/Payload"

cat << 'EOF' > "$ENTITLEMENTS"
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
	<key>platform-application</key>
	<true/>
	<key>proc_info-allow</key>
	<true/>
	<key>com.apple.private.persona-mgmt</key>
	<true/>
	<key>com.apple.private.tcc.allow</key>
	<array>
		<string>kTCCServiceSystemPolicyAllFiles</string>
	</array>
	<key>com.apple.private.security.storage-exempt.heritable</key>
	<true/>
	<key>com.apple.private.security.storage.AppBundles</key>
	<true/>
	<key>com.apple.private.security.no-sandbox</key>
	<true/>
	<key>com.apple.springboard.CFUserNotification</key>
	<true/>
	<key>com.apple.springboard.launchapplications</key>
	<true/>
	<key>com.apple.security.network.client</key>
	<true/>
	<key>com.apple.developer.kernel.extended-virtual-addressing</key>
	<true/>
	<key>com.apple.developer.kernel.increased-memory-limit</key>
	<true/>
</dict>
</plist>
EOF

plutil -lint "$ENTITLEMENTS"

xcodebuild \
  -project "Aura.xcodeproj" \
  -scheme "Aura" \
  -configuration Release \
  -destination "generic/platform=iOS" \
  -archivePath "$ARCHIVE_PATH" \
  CODE_SIGN_IDENTITY="" \
  CODE_SIGNING_REQUIRED=NO \
  CODE_SIGNING_ALLOWED=NO \
  CODE_SIGN_ENTITLEMENTS="$ENTITLEMENTS" \
  archive

# Подпись и упаковку делаем в /private/tmp: Finder/FileProvider не трогает эту папку
# и не возвращает com.apple.FinderInfo, из-за которого codesign падает с
# "resource fork, Finder information, or similar detritus not allowed".
APP_PATH="$STAGE_DIR/Payload/Aura.app"
cp -R "$ARCHIVE_PATH/Products/Applications/Aura.app" "$STAGE_DIR/Payload/"

xattr -cr "$STAGE_DIR/Payload"
find "$STAGE_DIR/Payload" -name ".DS_Store" -delete
find "$STAGE_DIR/Payload" -name "._*" -delete

codesign -f -s - --entitlements "$ENTITLEMENTS" "$APP_PATH/Frameworks/libgrabkernel2.dylib"
codesign -f -s - --entitlements "$ENTITLEMENTS" "$APP_PATH/Frameworks/libxpf.dylib"
codesign -f -s - --entitlements "$ENTITLEMENTS" "$APP_PATH"

(cd "$STAGE_DIR" && zip -qry Aura.ipa Payload)
cp "$STAGE_DIR/Aura.ipa" "$PROJECT_DIR/Aura.ipa"

ls -lh "$PROJECT_DIR/Aura.ipa"
