#!/bin/sh
set -eu
cd "$(dirname "$0")"
mkdir -p build/classes dist
javac --release 21 -encoding UTF-8 -d build/classes src/main/java/*.java
cp -R src/main/resources/. build/classes/
jar --create --file dist/app.jar --main-class Main -C build/classes .
