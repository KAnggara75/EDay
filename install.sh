#!/usr/bin/env bash
set -euo pipefail

flutter build ios --release
ios-deploy --bundle build/ios/iphoneos/Runner.app --justlaunch
