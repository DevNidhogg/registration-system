#!/bin/sh
set -eu
cd "$(dirname "$0")"
sh build.sh
mkdir -p build/test
javac --release 21 -encoding UTF-8 -cp build/classes -d build/test src/test/java/SmokeTest.java
java -cp build/classes:build/test SmokeTest
