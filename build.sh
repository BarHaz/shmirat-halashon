#!/bin/bash
# Builds the install file (APK) and the store file (AAB) with Google's official tools.
# Needs: ANDROID_HOME with platforms;android-36 and build-tools;36.0.0, Java 17+, python3, and bundletool (set BUNDLETOOL to its classpath).
set -e
cd "$(dirname "$0")"
SDK=${ANDROID_HOME:-/opt/sdk}; BT=$SDK/build-tools/36.0.0; JAR=$SDK/platforms/android-36/android.jar
[ -f app/res/mipmap-xxxhdpi/ic_back.webp ] || { echo 'run tools/icons.js and then tools/icons.py'; exit 1; }
# A different key cannot update an app that is already installed, so it is never created here.
[ -f signing/key.jks ] || { echo 'signing/key.jks is missing. Restore it from the backup.'; exit 1; }
chmod 700 signing; chmod 600 signing/*
python3 tools/build_data.py && python3 tools/build_web.py
rm -rf build && mkdir -p build/gen build/cls build/dex
"$BT/aapt2" compile --dir app/res -o build/res.zip
link() { "$BT/aapt2" link -I "$JAR" --manifest app/AndroidManifest.xml -A app/assets "$@" build/res.zip; }
link --java build/gen -o build/app.apk
javac -nowarn -Xlint:-options -encoding UTF-8 -source 8 -target 8 -cp "$JAR" -d build/cls $(find build/gen app/src -name '*.java')
"$BT/d8" --release --min-api 24 --lib "$JAR" --output build/dex $(find build/cls -name '*.class')
(cd build/dex && zip -q ../app.apk classes.dex)
"$BT/zipalign" -f 4 build/app.apk build/aligned.apk
"$BT/apksigner" sign --ks signing/key.jks --ks-pass file:signing/password.txt --v4-signing-enabled false --out shmirat-halashon.apk build/aligned.apk
"$BT/apksigner" verify shmirat-halashon.apk && echo "APK ok"
if [ -n "$BUNDLETOOL" ]; then
  link --proto-format -o build/base.apk
  mkdir -p build/m && (cd build/m && unzip -q ../base.apk && mkdir -p manifest dex && mv AndroidManifest.xml manifest/ && cp ../dex/classes.dex dex/ && zip -qr ../base.zip .)
  rm -f shmirat-halashon.aab
  java -cp "$BUNDLETOOL" com.android.tools.build.bundletool.BundleToolMain build-bundle --modules=build/base.zip --output=shmirat-halashon.aab
  jarsigner -keystore signing/key.jks -storepass:file signing/password.txt -sigalg SHA256withRSA -digestalg SHA-256 shmirat-halashon.aab app > /dev/null
  java -cp "$BUNDLETOOL" com.android.tools.build.bundletool.BundleToolMain validate --bundle=shmirat-halashon.aab > build/validate.txt && echo "AAB ok"
fi
