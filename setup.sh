#!/usr/bin/env bash
# Gera as pastas nativas (android/ios) e aplica os ajustes necessários.
# Rode uma vez, na raiz do projeto:  bash setup.sh
set -euo pipefail

flutter create . --org br.com.fabricaestilosa --project-name fabrica_estilosa \
  --platforms android,ios
rm -f test/widget_test.dart  # teste padrão do template não se aplica

MANIFEST=android/app/src/main/AndroidManifest.xml

# 1) Release no Android precisa de permissão de internet explícita.
if ! grep -q "android.permission.INTERNET" "$MANIFEST"; then
  perl -0pi -e 's#<application#<uses-permission android:name="android.permission.INTERNET"/>\n    <application#' "$MANIFEST"
fi

# 2) Android 11+: declarar que o app abre links https e WhatsApp (url_launcher).
if ! grep -q "com.whatsapp" "$MANIFEST"; then
  perl -0pi -e 's#</manifest>#    <queries>\n        <intent>\n            <action android:name="android.intent.action.VIEW"/>\n            <data android:scheme="https"/>\n        </intent>\n        <package android:name="com.whatsapp"/>\n        <package android:name="com.whatsapp.w4b"/>\n    </queries>\n</manifest>#' "$MANIFEST"
fi

# 3) Nome que aparece embaixo do ícone.
perl -pi -e 's#android:label="[^"]*"#android:label="Fábrica Estilosa"#' "$MANIFEST"

PLIST=ios/Runner/Info.plist
/usr/libexec/PlistBuddy -c "Set :CFBundleDisplayName Fábrica Estilosa" "$PLIST" 2>/dev/null || true
# iOS: permitir checar se o WhatsApp está instalado.
/usr/libexec/PlistBuddy -c "Add :LSApplicationQueriesSchemes array" "$PLIST" 2>/dev/null || true
/usr/libexec/PlistBuddy -c "Add :LSApplicationQueriesSchemes:0 string whatsapp" "$PLIST" 2>/dev/null || true

flutter pub get
echo "Pronto. Rode: flutter run"
