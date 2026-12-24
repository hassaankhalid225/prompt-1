#!/usr/bin/env bash
# Installs the build toolchain on a fresh Linux machine (cloud session or CI runner):
# Flutter stable, Android command-line tools + SDK, and a Gradle mirror for Maven Central.
# Safe to run more than once.
set -euo pipefail

FLUTTER_VERSION="${FLUTTER_VERSION:-3.50.4}"
FLUTTER_SHA256="${FLUTTER_SHA256:-42e2c5ae1fb14b1653570b17d5f7b30d11cc3fb412d03e695ef8150bb8abf468}"
ANDROID_CLT_BUILD="${ANDROID_CLT_BUILD:-17093898}"
SDK_ROOT="${SDK_ROOT:-/opt/sdk}"

mkdir -p "$SDK_ROOT"

if [ ! -x "$SDK_ROOT/flutter/bin/flutter" ]; then
  echo "Installing Flutter $FLUTTER_VERSION"
  curl -sS -m 1500 -o "$SDK_ROOT/flutter.tar.xz" \
    "https://storage.googleapis.com/flutter_infra_release/releases/stable/linux/flutter_linux_${FLUTTER_VERSION}-stable.tar.xz"
  echo "${FLUTTER_SHA256}  $SDK_ROOT/flutter.tar.xz" | sha256sum -c -
  tar xf "$SDK_ROOT/flutter.tar.xz" -C "$SDK_ROOT"
  rm "$SDK_ROOT/flutter.tar.xz"
fi
git config --global --add safe.directory "$SDK_ROOT/flutter"
"$SDK_ROOT/flutter/bin/flutter" config --no-analytics >/dev/null
"$SDK_ROOT/flutter/bin/flutter" precache --web >/dev/null

export ANDROID_HOME="$SDK_ROOT/android"
export ANDROID_SDK_ROOT="$ANDROID_HOME"
if [ ! -x "$ANDROID_HOME/cmdline-tools/latest/bin/sdkmanager" ]; then
  echo "Installing Android command-line tools"
  mkdir -p "$ANDROID_HOME/cmdline-tools"
  curl -sS -m 600 -o "$ANDROID_HOME/clt.zip" \
    "https://dl.google.com/android/repository/commandlinetools-linux-${ANDROID_CLT_BUILD}_latest.zip"
  unzip -q "$ANDROID_HOME/clt.zip" -d "$ANDROID_HOME/cmdline-tools"
  mv "$ANDROID_HOME/cmdline-tools/cmdline-tools" "$ANDROID_HOME/cmdline-tools/latest"
  rm "$ANDROID_HOME/clt.zip"
fi
yes | "$ANDROID_HOME/cmdline-tools/latest/bin/sdkmanager" --licenses >/dev/null 2>&1 || true
"$ANDROID_HOME/cmdline-tools/latest/bin/sdkmanager" \
  "platform-tools" "platforms;android-36" "build-tools;36.0.0" >/dev/null
"$SDK_ROOT/flutter/bin/flutter" config --android-sdk "$ANDROID_HOME" >/dev/null

# Maven Central rate-limits some shared egress addresses (HTTP 404/429 at random).
# Google hosts an official mirror; route Maven Central lookups through it.
mkdir -p "$HOME/.gradle/init.d"
cat > "$HOME/.gradle/init.d/central-mirror.gradle" <<'EOF'
def mirrorUrl = "https://maven-central.storage-download.googleapis.com/maven2/"
def rewrite = { repos ->
    repos.configureEach { r ->
        if (r instanceof org.gradle.api.artifacts.repositories.MavenArtifactRepository) {
            def u = r.url?.toString() ?: ""
            if (u.contains("repo.maven.apache.org") || u.contains("repo1.maven.org")) {
                r.url = uri(mirrorUrl)
            }
        }
    }
}
gradle.beforeSettings { settings ->
    settings.pluginManagement.repositories {
        maven { url = uri(mirrorUrl); name = "CentralMirrorFirst" }
        gradlePluginPortal()
    }
    rewrite(settings.pluginManagement.repositories)
    settings.buildscript.repositories {
        maven { url = uri(mirrorUrl); name = "CentralMirrorFirst" }
    }
}
gradle.settingsEvaluated { settings ->
    rewrite(settings.pluginManagement.repositories)
    rewrite(settings.dependencyResolutionManagement.repositories)
}
gradle.allprojects { project ->
    project.buildscript.repositories {
        maven { url = uri(mirrorUrl); name = "CentralMirrorFirst" }
    }
    rewrite(project.buildscript.repositories)
    rewrite(project.repositories)
}
EOF

echo "Toolchain ready. Add to PATH: $SDK_ROOT/flutter/bin"
"$SDK_ROOT/flutter/bin/flutter" --version
