#!/usr/bin/env bash
set -euo pipefail
expected=5e954a47678b7b3f480fa9ac7779080156d208a5
for file in "Golden Crescent Mosque Emblem.png" assets/images/noor_golden_crescent.png android/app/src/main/res/drawable-nodpi/noor_golden_crescent.png; do
  test "$(git hash-object "$file")" = "$expected"
done
manifest=android/app/src/main/AndroidManifest.xml
grep -Fq 'android:icon="@mipmap/ic_launcher_v4"' "$manifest"
grep -Fq 'android:roundIcon="@mipmap/ic_launcher_v4_round"' "$manifest"
grep -Fq 'assets/images/noor_golden_crescent.png' lib/shared/widgets/islamic_logo_widget.dart
grep -Fq 'version: 1.0.8+9' pubspec.yaml
for name in ic_launcher_v4 ic_launcher_v4_round; do
  grep -Fq '@drawable/noor_golden_crescent' "android/app/src/main/res/mipmap-anydpi/$name.xml"
  grep -Fq '@drawable/noor_icon_foreground' "android/app/src/main/res/mipmap-anydpi-v26/$name.xml"
done
echo "Golden Crescent source and brand references verified."
