#!/bin/zsh
# tool/icon.sh   Draws the logo and writes it into every app icon.
cd "${0:A:h}/.."
export OUT=$(mktemp -d)/icon.png
flutter test --no-pub tool/icon_test.dart </dev/null || exit 1
# No transparency: the App Store refuses it.
sips -s format jpeg -s formatOptions 100 $OUT --out $OUT.jpg >/dev/null
sips -s format png $OUT.jpg --out $OUT >/dev/null
for f in ios/Runner/Assets.xcassets/AppIcon.appiconset/*.png android/app/src/main/res/mipmap-*/ic_launcher.png; do
  w=$(sips -g pixelWidth $f | awk '/pixelWidth/{print $2}')
  sips -z $w $w $OUT --out $f >/dev/null
done
