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
  grep -Fq 'name="android:windowSplashScreenAnimatedIcon">@drawable/noor_splash_mark' "$style" || fail "Missing system splash mark"
  grep -Fq 'name="android:windowSplashScreenBrandingImage">@drawable/noor_splash_brand' "$style" || fail "Missing splash branding"
done
for variant in drawable drawable-v21; do
  grep -Fq '@drawable/noor_splash_brand' "$resources/$variant/launch_background.xml" || fail "Missing legacy splash branding"
done

grep -Fq "assets/images/noor_mosque_roundel.webp" "lib/shared/widgets/islamic_logo_widget.dart" || fail "In-app logo widget does not use the gold mosque badge"
version="$(awk '/^version:/{print $2; exit}' pubspec.yaml)"
[[ "$version" =~ ^[0-9]+[.][0-9]+[.][0-9]+[+]([0-9]+)$ ]] || fail "Missing or invalid app version"
(( 10#${BASH_REMATCH[1]} >= 8 )) || fail "App build number predates the launcher refresh policy"

echo "Brand assets verified: approved crescent-and-lantern emblem, five legacy densities, adaptive and round launcher mappings, and app version."
