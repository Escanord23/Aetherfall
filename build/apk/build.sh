#!/usr/bin/env bash
# Build Aetherfall.apk from the finished single-file game.
# Needs: build/apk/tools/{jdk,android-14 (build-tools 34),android-34} and Node (for nothing here).
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
APK="$(cd "$(dirname "$0")" && pwd)"
TOOLS="$APK/tools"
APP="$APK/app"
BT="$TOOLS/android-14"
PLATFORM="$TOOLS/android-34/android.jar"
export JAVA_HOME="$TOOLS/jdk"
export PATH="$JAVA_HOME/bin:$PATH"

echo "== 1. Assets =="
mkdir -p "$APP/assets" "$APK/build"
python3 - "$ROOT/Aetherfall.html" "$APP/assets/index.html" <<'PY'
import sys
src, dst = sys.argv[1], sys.argv[2]
html = open(src, encoding='utf-8').read()
old = '<script src="https://cdnjs.cloudflare.com/ajax/libs/phaser/3.80.1/phaser.min.js"></script>'
new = '<script src="phaser.min.js"></script>'
assert html.count(old) == 1, 'Phaser CDN tag not found exactly once'
html = html.replace(old, new)
# In the APK, the native shell already owns landscape orientation and immersive fullscreen.
# Disable the browser's fullscreen/orientation-lock retry so it cannot show a fullscreen toast.
apk_hook = '<script>/* Aetherfall APK: fullscreen and landscape are handled by the Android shell. */ try { requestLandscape = async function () {}; } catch (e) {} try { if (typeof onFullscreenChange === "function") onFullscreenChange = function(){ try { onViewportChange(); } catch (e) {} }; } catch (e) {} try { fsFails = 99; lockFails = 99; landscapeLocked = true; } catch (e) {}</script>'
idx = html.rfind('</body>')
assert idx > 0
html = html[:idx] + apk_hook + '\n' + html[idx:]
assert 'http://' not in html.replace('http://www.w3.org', '') and 'https://' not in html.replace('https://www.w3.org', ''), 'Unexpected external URL left in game'
open(dst, 'w', encoding='utf-8').write(html)
print('index.html written (%d chars)' % len(html))
PY
cp "$TOOLS/phaser.min.js" "$APP/assets/phaser.min.js"
cmp -s "$TOOLS/phaser.min.js" "$APP/assets/phaser.min.js"

echo "== 2. Icon =="
python3 "$APK/make_icon.py"

echo "== 3. Link resources =="
rm -rf "$APK/build/res.zip" "$APK/build/gen" "$APK/build/classes" "$APK/build/dex" "$APK/build"/*.apk "$APK/build"/*.dex
"$BT/aapt2" compile --dir "$APP/res" -o "$APK/build/res.zip"
"$BT/aapt2" link -o "$APK/build/base.apk" -I "$PLATFORM" --manifest "$APP/AndroidManifest.xml" \
  -R "$APK/build/res.zip" -A "$APP/assets" --java "$APK/build/gen" \
  --min-sdk-version 24 --target-sdk-version 34 --version-code 1 --version-name 1.0

echo "== 4. Compile Java =="
mkdir -p "$APK/build/classes"
javac -source 8 -target 8 -bootclasspath "$PLATFORM" -encoding UTF-8 -d "$APK/build/classes" \
  $(find "$APK/build/gen" "$APP/java" -name '*.java')

echo "== 5. Dex =="
mkdir -p "$APK/build/dex"
"$BT/d8" --release --lib "$PLATFORM" --min-api 24 --output "$APK/build/dex" $(find "$APK/build/classes" -name '*.class')
cp "$APK/build/dex/classes.dex" "$APK/build/classes.dex"
(cd "$APK/build" && zip -q -j base.apk classes.dex)

echo "== 6. Align + sign =="
KS="$APK/aetherfall.keystore"
if [ ! -f "$KS" ]; then
  keytool -genkeypair -keystore "$KS" -storepass aetherfall -keypass aetherfall -alias aetherfall \
    -keyalg RSA -keysize 2048 -validity 10000 -dname "CN=Aetherfall, OU=Freebuff, O=Aetherfall, C=US" >/dev/null 2>&1
fi
"$BT/zipalign" -f 4 "$APK/build/base.apk" "$APK/build/aligned.apk"
"$BT/apksigner" sign --ks "$KS" --ks-key-alias aetherfall --ks-pass pass:aetherfall --key-pass pass:aetherfall \
  --v1-signing-enabled true --v2-signing-enabled true --v3-signing-enabled true \
  --out "$ROOT/Aetherfall.apk" "$APK/build/aligned.apk"
"$BT/apksigner" verify --verbose "$ROOT/Aetherfall.apk"
echo "BUILD_OK $(stat -c%s "$ROOT/Aetherfall.apk") bytes"
