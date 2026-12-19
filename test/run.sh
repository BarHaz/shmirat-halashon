#!/bin/bash
# Run after build.sh. Needs libandroid-json-java and node.
set -e; cd "$(dirname "$0")/.."; J=/usr/share/java/com.android.json.jar; S=app/src/il/shmirat/halashon
mkdir -p build/t; node test/holidays.js
javac -nowarn -encoding UTF-8 -cp $J -d build/t $(find test/fake -name '*.java') $S/{Days,Daily,AlarmReceiver,BootReceiver}.java test/FlowTest.java
java -cp build/t:$J il.shmirat.halashon.FlowTest
