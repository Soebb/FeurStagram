#!/usr/bin/env bash
#
# Fetch pinned, public Morphe sources and prepare them as local Gradle builds.
# No GitHub account or package token is used.
#
set -euo pipefail

DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
CACHE="$DIR/build/morphe-sources"

PLUGIN_VERSION="v1.3.2"
PATCHER_VERSION="v1.5.2"
LIBRARY_VERSION="v1.2.0"

fetch_source() {
    local repo="$1" version="$2" target="$3"
    local archive="$CACHE/${repo}-${version}.tar.gz"
    local url="https://codeload.github.com/MorpheApp/$repo/tar.gz/refs/tags/$version"

    if [ -f "$target/.feurstagram-bootstrap-ready" ]; then
        echo "    cached: $repo $version"
        return
    fi

    rm -rf "$target"
    mkdir -p "$target" "$CACHE"
    echo "    fetching: $repo $version"
    curl --fail --location --retry 3 --retry-delay 2 \
        --output "$archive" "$url"
    tar -xzf "$archive" --strip-components=1 -C "$target"
    rm -f "$archive"
}

for tool in curl tar perl sed; do
    if ! command -v "$tool" >/dev/null 2>&1; then
        echo "Error: required tool not found: $tool" >&2
        exit 1
    fi
done

mkdir -p "$CACHE"
PLUGIN="$CACHE/morphe-patches-gradle-plugin"
PATCHER="$CACHE/morphe-patcher"
LIBRARY="$CACHE/morphe-patches-library"

echo "==> Preparing public Morphe source builds"
fetch_source "morphe-patches-gradle-plugin" "$PLUGIN_VERSION" "$PLUGIN"
fetch_source "morphe-patcher" "$PATCHER_VERSION" "$PATCHER"
fetch_source "morphe-patches-library" "$LIBRARY_VERSION" "$LIBRARY"

# The upstream settings plugin unconditionally registers the private GitHub
# Packages registry and eagerly reads gpr.user/gpr.key. Public repositories are
# configured by this project's settings.gradle.kts instead.
PLUGIN_SETTINGS="$PLUGIN/src/main/kotlin/app/morphe/patches/gradle/SettingsPlugin.kt"
if [ ! -f "$PLUGIN_SETTINGS" ]; then
    echo "Error: unexpected Morphe plugin source layout." >&2
    exit 1
fi
if grep -q 'settings.configureDependencies()' "$PLUGIN_SETTINGS"; then
    sed -i.bak '/settings\.configureDependencies()/d' "$PLUGIN_SETTINGS"
    rm -f "$PLUGIN_SETTINGS.bak"
fi

if grep -q 'settings.configureDependencies()' "$PLUGIN_SETTINGS"; then
    echo "Error: could not disable the upstream private registry hook." >&2
    exit 1
fi

# Give the library build only public plugin/dependency repositories. The patcher
# is included by the top-level build, so the upstream nested include is omitted.
cat > "$LIBRARY/settings.gradle.kts" <<'SETTINGS'
rootProject.name = "morphe-patches-library"

pluginManagement {
    repositories {
        gradlePluginPortal()
        google()
        mavenCentral()
    }
}

@Suppress("UnstableApiUsage")
dependencyResolutionManagement {
    repositories {
        mavenLocal()
        mavenCentral()
        google()
        maven {
            url = uri("https://jitpack.io")
            content {
                includeGroup("com.github.MorpheApp.smali")
                includeGroup("com.github.MorpheApp")
                includeGroup("com.github.REAndroid")
            }
        }
    }
}

include(":extension-library")
include(":patch-library")
SETTINGS

# The upstream patcher build declares the private registry as a dummy repository.
# It is not needed by this source build: its actual dependencies are public.
PATCHER_BUILD="$PATCHER/build.gradle.kts"
if grep -q 'maven.pkg.github.com/MorpheApp/registry' "$PATCHER_BUILD"; then
    perl -0pi -e 's/\n    maven \{\n        \/\/ A repository must be specified.*?\n    \}\n(?=\})/\n/s' "$PATCHER_BUILD"
fi

if grep -q 'maven.pkg.github.com/MorpheApp/registry' "$PATCHER_BUILD"; then
    echo "Error: could not remove the unused private registry from Morphe Patcher." >&2
    exit 1
fi

# Mark each prepared source tree so later builds reuse it without downloading.
touch "$PLUGIN/.feurstagram-bootstrap-ready"
touch "$PATCHER/.feurstagram-bootstrap-ready"
touch "$LIBRARY/.feurstagram-bootstrap-ready"

echo "    ready: plugin $PLUGIN_VERSION, patcher $PATCHER_VERSION, library $LIBRARY_VERSION"
