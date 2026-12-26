#!/bin/bash
cd "$(dirname "$0")"; O=/tmp/probe; mkdir -p $O; sw_vers
A=$O/ShadowProbe.app/Contents; mkdir -p $A/MacOS; xcrun swiftc -swift-version 5 app.swift -o $A/MacOS/ShadowProbe || exit 1
cat > $A/Info.plist <<P
<?xml version="1.0" encoding="UTF-8"?><plist version="1.0"><dict><key>CFBundleName</key><string>ShadowProbe</string>
<key>CFBundleExecutable</key><string>ShadowProbe</string><key>CFBundleIdentifier</key><string>probe.shadow</string>
<key>CFBundlePackageType</key><string>APPL</string><key>NSHighResolutionCapable</key><true/></dict></plist>
P
codesign -s - -f $O/ShadowProbe.app; xcrun swiftc -swift-version 5 act.swift -o $O/act || exit 1
X=$O/act; mark() { echo "== $1"; echo "$1" > $O/cmd; sleep 0.15; }; shot() { screencapture -x $O/$1.png; }
burst() { for i in 1 2 3 4 5; do screencapture -x $O/$1-$i.png; done; }
mc() { open -a "Mission Control"; }
open $O/ShadowProbe.app; sleep 3; shot 0-desktop; $X size
mark "app switch to Finder"; open -a Finder; sleep 1.5; mark front; sleep 1.5
for i in 1 2; do mark "mc open $i"; mc; [ $i = 2 ] && burst mc-open; sleep 2; shot mc-$i; [ $i = 1 ] && $X ax; mark "mc close $i"; mc; sleep 2; done
shot 1-after-mc
mark "mc add a desktop"; mc; sleep 1.5; $X move 500 20; sleep 1; shot mc-bar; $X ax mc.spaces.add | tail -3; sleep 1.5; shot mc-added; $X ax nth 1 | tail -2; sleep 2; shot 2-desktop2
mark "back by key"; $X key 123 ctrl; sleep 2; shot 3-back
for i in 1 2 3; do
  mark "pick desktop 2, $i"; mc; sleep 1.5; $X move 500 20; sleep .8; $X ax nth 1 | tail -1; burst pick-$i; sleep 1.5; shot 4-on-desktop2-$i
  mark "mc on desktop 2, $i"; mc; sleep 1.2; shot 5-mc-on-desktop2-$i; mc; sleep 1.5
  mark "back, $i"; $X key 123 ctrl; sleep 2; shot 6-back-$i
done
mark mainfull; burst full; sleep 2; shot 7-full; mark mainfull; sleep 2.5; shot 8-unfull
mark "app expose"; $X key 125 ctrl; sleep 1.5; shot 9-expose; $X key 53; sleep 1
echo ok
