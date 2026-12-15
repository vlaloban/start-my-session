#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"

version=${1:?Usage: ./notarize.sh 1.0.1}
[[ "$version" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || exit 2
profile=${NOTARY_PROFILE:-start-my-session}
identities=$(security find-identity -v -p codesigning | awk -F '"' '/"Developer ID Application: / {print $2}')
identity=${SIGNING_IDENTITY:-$identities}
if [[ -z "$identity" || "$identity" == *$'\n'* ]] || ! grep -Fxq "$identity" <<< "$identities"; then
    echo "Select one valid Developer ID Application certificate with SIGNING_IDENTITY." >&2
    exit 1
fi

mkdir -p .build
work=$(mktemp -d "$PWD/.build/release.XXXXXXXX")
app="$work/Start My Session.app"
binary="$app/Contents/MacOS/StartMySession"
plist="$app/Contents/Info.plist"
./check.sh
BUILD_DIR="$work" ./build.sh
case "$(uname -m)" in
    arm64) other=x86_64 ;;
    x86_64) other=arm64 ;;
    *) exit 2 ;;
esac
swiftc -swift-version 5 -parse-as-library -target "$other-apple-macosx14.0" Sources/*.swift -o "$work/other"
lipo -create "$binary" "$work/other" -output "$work/universal"
mv "$work/universal" "$binary"
architectures=$(lipo -archs "$binary")
[[ "$architectures" == *arm64* && "$architectures" == *x86_64* ]]
plutil -insert CFBundleShortVersionString -string "$version" "$plist"
plutil -replace CFBundleVersion -string "$version" "$plist"
plutil -insert LSMinimumSystemVersion -string 14.0 "$plist"
codesign --force --options runtime --timestamp --sign "$identity" "$app"
codesign --verify --all-architectures --deep --strict "$app"

ditto -c -k --norsrc --keepParent "$app" "$work/submission.zip"
echo "Submission details: $work/result.json"
xcrun notarytool submit "$work/submission.zip" --keychain-profile "$profile" --wait --output-format json | tee "$work/result.json"
if [[ $(plutil -extract status raw -o - "$work/result.json") != Accepted ]]; then
    id=$(plutil -extract id raw -o - "$work/result.json")
    xcrun notarytool log "$id" --keychain-profile "$profile" "$work/log.json"
    echo "Review $work/log.json" >&2
    exit 1
fi

xcrun stapler staple "$app"
ditto -c -k --keepParent "$app" "$work/Start-My-Session.zip"
ditto -x -k "$work/Start-My-Session.zip" "$work/verify"
verified="$work/verify/Start My Session.app"
codesign --verify --all-architectures --deep --strict "$verified"
xcrun stapler validate "$verified"
spctl --assess --type execute --verbose "$verified"
shasum -a 256 "$work/Start-My-Session.zip"
