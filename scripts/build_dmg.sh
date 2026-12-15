#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
VERSION="1.0.0"
APP_DIR="${ROOT_DIR}/build/ShiroBar.app"
DMG_STAGING="${ROOT_DIR}/build/dmg-staging"
DMG_OUT="${ROOT_DIR}/build/ShiroBar-v${VERSION}.dmg"

cd "${ROOT_DIR}"

"${ROOT_DIR}/scripts/build_app.sh"

echo "Packaging ${DMG_OUT}..."
rm -rf "${DMG_STAGING}" "${DMG_OUT}"
mkdir -p "${DMG_STAGING}" "${ROOT_DIR}/public"

cp -R "${APP_DIR}" "${DMG_STAGING}/ShiroBar.app"
ln -s /Applications "${DMG_STAGING}/Applications"

hdiutil create \
  -volname "ShiroBar" \
  -srcfolder "${DMG_STAGING}" \
  -ov \
  -format UDZO \
  -imagekey zlib-level=9 \
  "${DMG_OUT}"

rm -rf "${DMG_STAGING}"
cp "${ROOT_DIR}/build/ShiroBar-Logo.png" "${ROOT_DIR}/public/logo.png"

ls -lh "${DMG_OUT}"
shasum -a 256 "${DMG_OUT}"
echo "Done: ${DMG_OUT}"
