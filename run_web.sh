#!/usr/bin/env bash
# Compila y abre la app en Chrome (modo local) para probarla desde el equipo.
set -e
export PATH="$HOME/tools/flutter/bin:$PATH"
cd "$(dirname "$0")"
if [ ! -f web/sqlite3.wasm ] || [ ! -f web/sqflite_sw.js ]; then
  flutter pub get
  dart run sqflite_common_ffi_web:setup
fi
flutter build web --release
PORT=8080
if ! curl -s -o /dev/null "http://localhost:$PORT/"; then
  (cd build/web && nohup python3 -m http.server "$PORT" >/tmp/app_iglesia_web.log 2>&1 &)
  sleep 1
fi
google-chrome "http://localhost:$PORT" >/dev/null 2>&1 &
