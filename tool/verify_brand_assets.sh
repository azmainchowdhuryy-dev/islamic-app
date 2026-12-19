#!/usr/bin/env bash
set -euo pipefail

fail() {
  echo "Launcher/logo validation failed: $1" >&2
  exit 1
}

manifest="android/app/src/main/AndroidManifest.xml"
grep -Fq 'android:icon="@mipmap/ic_launcher_v4"' "$manifest" || fail "Manifest icon resource is not ic_launcher_v4"
grep -Fq 'android:roundIcon="@mipmap/ic_launcher_v4_round"' "$manifest" || fail "Manifest round icon resource is not ic_launcher_v4_round"

# Pin the approved crescent-and-lantern emblem, adaptive foreground, and launcher variants.
sha256sum --check --strict tool/noor_launcher_v4.sha256 || fail "One or more approved brand images changed"

resources="android/app/src/main/res"
for density in mdpi hdpi xhdpi xxhdpi xxxhdpi; do
  for name in ic_launcher_v4 ic_launcher_v4_round; do
    file="$resources/mipmap-$density/$name.webp"
    [[ -f "$file" ]] || fail "Missing fallback $file"
    grep -Fq "  $file" tool/noor_launcher_v4.sha256 || fail "No hash for $file"
  done
done

adaptive="$resources/mipmap-anydpi-v26"
for name in ic_launcher_v4 ic_launcher_v4_round; do
  file="$adaptive/$name.xml"
  [[ -f "$file" ]] || fail "Missing adaptive icon $file"
  grep -Fq 'android:drawable="@drawable/ic_launcher_v4_foreground"' "$file" || fail "$name is not using the gold mosque foreground"
  grep -Fq 'android:drawable="@drawable/noor_launcher_background"' "$file" || fail "$name is not using the green background"
done
grep -Fq 'android:startColor="#07553C"' "$resources/drawable/noor_launcher_background.xml" || fail "Wrong upper launcher background color"
grep -Fq 'android:endColor="#05291E"' "$resources/drawable/noor_launcher_background.xml" || fail "Wrong lower launcher background color"
for variant in values-v31 values-night-v31; do
  style="$resources/$variant/styles.xml"
  grep -Fq 'name="android:windowSplashScreenAnimatedIcon">@drawable/noori_splash_mark' "$style" || fail "Missing system splash mark"
done
for variant in drawable drawable-v21; do
  grep -Fq 'android:drawable="@drawable/noori_splash_mark"' "$resources/$variant/launch_background.xml" || fail "Missing legacy splash emblem"
done

splash="$resources/drawable/noori_splash_mark.xml"
# Android masks the system splash icon. Keep the approved emblem inside
# the safe area and reject text layers that would be clipped on launch.
python3 - "$splash" <<'PYTHON'
import sys
import xml.etree.ElementTree as ET

android = "{http://schemas.android.com/apk/res/android}"
layers = ET.parse(sys.argv[1]).getroot()
items = layers.findall("item")
if layers.tag != "layer-list" or len(items) != 3:
    sys.exit("Expected a transparent canvas with the Noori emblem and wordmark")
size = items[0].find("shape/size")
solid = items[0].find("shape/solid")
if (size is None or solid is None
        or solid.get(android + "color") != "@android:color/transparent"
        or any(size.get(android + axis) != "288dp" for axis in ("width", "height"))):
    sys.exit("Incorrect Noori splash canvas")
expected = {"drawable": "@mipmap/ic_launcher_v4", "gravity": "center",
            "width": "88dp", "height": "88dp", "bottom": "56dp"}
if items[1].attrib != {android + k: v for k, v in expected.items()}:
    sys.exit("Noori splash emblem or placement changed")
word = {"drawable": "@drawable/noori_splash_wordmark", "gravity": "center",
        "width": "144dp", "height": "43dp", "top": "80dp"}
if items[2].attrib != {android + k: v for k, v in word.items()}:
    sys.exit("Incorrect Noori wordmark")
for layer in items[1:]:
    def dp(key):
        return int(layer.get(android + key, "0dp")[:-2])
    if dp("width")**2 + (dp("height")+abs(dp("top")-dp("bottom")))**2 > 192**2:
        sys.exit("Splash content exceeds the Android icon mask")
PYTHON
grep -Fq 'Noori: Quran &amp; Prayer Times' "$resources/drawable/noori_splash_wordmark.xml" || fail "Wrong Noori splash identity"
if grep -Fq '@drawable/noor_splash_mark' "$resources/drawable/launch_background.xml" "$resources/drawable-v21/launch_background.xml" "$resources/values-v31/styles.xml" "$resources/values-night-v31/styles.xml"; then
  fail "Startup wiring still references the legacy Noor artwork"
fi

grep -Fq "assets/images/noor_mosque_roundel.webp" "lib/shared/widgets/islamic_logo_widget.dart" || fail "In-app logo widget does not use the gold mosque badge"
version="$(awk '/^version:/{print $2; exit}' pubspec.yaml)"
[[ "$version" =~ ^[0-9]+[.][0-9]+[.][0-9]+[+]([0-9]+)$ ]] || fail "Missing or invalid app version"
(( 10#${BASH_REMATCH[1]} >= 8 )) || fail "App build number predates the launcher refresh policy"

echo "Brand assets verified: approved crescent-and-lantern emblem, five legacy densities, adaptive and round launcher mappings, and app version."
