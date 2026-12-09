#!/bin/sh

# Fail this script if any subcommand fails.
set -e

# The default execution directory of this script is the ci_scripts directory.
cd $CI_PRIMARY_REPOSITORY_PATH # change working directory to the root of your cloned repo.

# Install Flutter using git.
git clone https://github.com/flutter/flutter.git --depth 1 -b stable $HOME/flutter
export PATH="$PATH:$HOME/flutter/bin"

# fix for precache for Flutter v3.29.0, see https://github.com/flutter/flutter/issues/163308
rm -f $HOME/flutter/engine/src/.gn

# Install Flutter artifacts for iOS (--ios), or macOS (--macos) platforms.
flutter precache --ios

# Install Flutter dependencies.
# Erzeugt auch das Swift Package für die Plugins (ios/Flutter/ephemeral/Packages), das Xcode danach auflöst.
flutter pub get

# Package.resolved selbst erzeugen, da Xcode Cloud Pakete nicht automatisch auflöst
# und die Datei nicht im Repository liegt.
cd "$CI_PRIMARY_REPOSITORY_PATH/ios"
xcodebuild -resolvePackageDependencies -workspace Runner.xcworkspace -scheme Runner

exit 0
