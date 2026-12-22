#!/bin/sh
# Rebuilds the build machine used for Release 1 on a fresh Ubuntu container. Needs root.
# dl.google.com was not reachable there, so signing uses Ubuntu's apksigner and zipalign
# with Godot's prebuilt Android template (no Gradle, no NDK).
set -e
V=4.8; G=/opt/godot; S=/opt/android-sdk
U=https://github.com/godotengine/godot/releases/download/$V-stable
apt-get update -qq || true
DEBIAN_FRONTEND=noninteractive apt-get install -y -qq mesa-vulkan-drivers libgl1-mesa-dri libxcursor1 libxinerama1 \
	libxrandr2 libxi6 libxkbcommon0 apksigner zipalign aapt xvfb ffmpeg imagemagick openjdk-21-jdk-headless unzip python3-numpy python3-scipy python3-pil
mkdir -p $G && cd $G
[ -x Godot_v$V-stable_linux.x86_64 ] || { curl -sSLO $U/Godot_v$V-stable_linux.x86_64.zip; unzip -qo Godot_v$V-stable_linux.x86_64.zip; }
ln -sf $G/Godot_v$V-stable_linux.x86_64 /usr/local/bin/godot
T=$HOME/.local/share/godot/export_templates/$V.stable
if [ ! -f $T/android_debug.apk ]; then
	mkdir -p $T; curl -sSLo t.tpz $U/Godot_v$V-stable_export_templates.tpz
	unzip -qoj t.tpz templates/android_debug.apk templates/android_release.apk templates/version.txt -d $T; rm t.tpz
fi
# Godot checks that these SDK folders exist, but a template export without Gradle never reads them.
mkdir -p $S/build-tools/36.1.0 $S/platform-tools $S/platforms/android-36 $S/cmdline-tools/latest/bin $S/ndk/29.0.14206865 $S/cmake/3.22.1
ln -sf /usr/bin/apksigner /usr/bin/zipalign /usr/bin/aapt $S/build-tools/36.1.0/
[ -e $S/platform-tools/adb ] || { printf '#!/bin/sh\nexit 0\n' > $S/platform-tools/adb; chmod +x $S/platform-tools/adb; }
[ -f $S/debug.keystore ] || keytool -genkeypair -keyalg RSA -alias androiddebugkey -keypass android \
	-keystore $S/debug.keystore -storepass android -dname "CN=Android Debug,O=Android,C=US" -validity 9999
J=$(dirname $(dirname $(readlink -f $(command -v java))))
mkdir -p $HOME/.config/godot
cat > $HOME/.config/godot/editor_settings-$V.tres <<X
[gd_resource type="EditorSettings" format=3]

[resource]
export/android/java_sdk_path = "$J"
export/android/android_sdk_path = "$S"
export/android/debug_keystore = "$S/debug.keystore"
export/android/debug_keystore_user = "androiddebugkey"
export/android/debug_keystore_pass = "android"
X
godot --version
