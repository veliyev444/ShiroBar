#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
APP_DIR="${ROOT_DIR}/build/ShiroBar.app"
CONTENTS_DIR="${APP_DIR}/Contents"
MACOS_DIR="${CONTENTS_DIR}/MacOS"
RESOURCES_DIR="${CONTENTS_DIR}/Resources"
UNIVERSAL="${UNIVERSAL:-1}"

cd "${ROOT_DIR}"

echo "Building ShiroIconGen (native release)..."
swift build --disable-sandbox -c release --product ShiroIconGen
HOST_BIN_DIR="$(swift build --disable-sandbox -c release --show-bin-path)"
ICONGEN_PATH="${HOST_BIN_DIR}/ShiroIconGen"

if [[ "${UNIVERSAL}" == "1" ]]; then
  echo "Building ShiroBar (x86_64 release)..."
  swift build --disable-sandbox -c release --arch x86_64 --product ShiroBar
  X86_BIN="$(swift build --disable-sandbox -c release --arch x86_64 --show-bin-path)/ShiroBar"

  echo "Building ShiroBar (arm64 release)..."
  swift build --disable-sandbox -c release --arch arm64 --product ShiroBar
  ARM_BIN="$(swift build --disable-sandbox -c release --arch arm64 --show-bin-path)/ShiroBar"

  mkdir -p "${ROOT_DIR}/build"
  BINARY_PATH="${ROOT_DIR}/build/ShiroBar-universal"
  lipo -create "${X86_BIN}" "${ARM_BIN}" -output "${BINARY_PATH}"
else
  echo "Building ShiroBar (host release)..."
  swift build --disable-sandbox -c release --product ShiroBar
  BINARY_PATH="${HOST_BIN_DIR}/ShiroBar"
fi

if [[ ! -f "${BINARY_PATH}" ]]; then
  echo "Error: release binary not found at ${BINARY_PATH}" >&2
  exit 1
fi

rm -rf "${APP_DIR}"
mkdir -p "${MACOS_DIR}" "${RESOURCES_DIR}"
cp "${BINARY_PATH}" "${MACOS_DIR}/ShiroBar"
chmod +x "${MACOS_DIR}/ShiroBar"

echo "Architectures in ShiroBar binary:"
lipo -info "${MACOS_DIR}/ShiroBar"

echo "Generating ShiroBar AppIcon.icns & logo PNG..."
"${ICONGEN_PATH}" "${RESOURCES_DIR}/AppIcon.icns" "${ROOT_DIR}/build/ShiroBar-Logo.png"

cat > "${CONTENTS_DIR}/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleDevelopmentRegion</key>
    <string>en</string>
    <key>CFBundleExecutable</key>
    <string>ShiroBar</string>
    <key>CFBundleIconFile</key>
    <string>AppIcon</string>
    <key>CFBundleIdentifier</key>
    <string>com.veliyev444.ShiroBar</string>
    <key>CFBundleInfoDictionaryVersion</key>
    <string>6.0</string>
    <key>CFBundleName</key>
    <string>ShiroBar</string>
    <key>CFBundleDisplayName</key>
    <string>ShiroBar</string>
    <key>CFBundlePackageType</key>
    <string>APPL</string>
    <key>CFBundleShortVersionString</key>
    <string>1.0.0</string>
    <key>CFBundleVersion</key>
    <string>1</string>
    <key>LSMinimumSystemVersion</key>
    <string>13.0</string>
    <key>LSUIElement</key>
    <true/>
    <key>NSHighResolutionCapable</key>
    <true/>
</dict>
</plist>
PLIST

codesign --force --deep --sign - "${APP_DIR}"
codesign --verify --deep --strict "${APP_DIR}"

echo "Built and signed: ${APP_DIR}"
