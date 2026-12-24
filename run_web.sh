#!/usr/bin/env bash
# Abre la app en Chrome (modo local) para probarla desde el equipo.
set -e
export PATH="$HOME/tools/flutter/bin:$PATH"
cd "$(dirname "$0")"
if [ ! -f web/sqlite3.wasm ] || [ ! -f web/sqflite_sw.js ]; then
  flutter pub get
  dart run sqflite_common_ffi_web:setup
fi
flutter run -d chrome --web-port=8080 --web-hostname=localhost
