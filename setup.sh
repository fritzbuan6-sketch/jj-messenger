#!/usr/bin/env bash
# Generates the Android + Web platform folders (package: com.jj.messenger) and applies required settings.
set -e
cd "$(dirname "$0")"

flutter create --org com.jj --project-name messenger --platforms android,web .
rm -f test/widget_test.dart

python3 - <<'PY'
import re, glob

# --- AndroidManifest: permissions + app label ---
p = 'android/app/src/main/AndroidManifest.xml'
s = open(p, encoding='utf-8').read()
perms = ['INTERNET', 'RECORD_AUDIO', 'CAMERA', 'POST_NOTIFICATIONS', 'MODIFY_AUDIO_SETTINGS', 'ACCESS_NETWORK_STATE', 'CHANGE_NETWORK_STATE', 'BLUETOOTH_CONNECT']
add = ''.join('    <uses-permission android:name="android.permission.%s"/>\n' % x
              for x in perms if 'android.permission.%s"' % x not in s)
s = s.replace('<application', add + '    <application', 1)
s = re.sub(r'android:label="[^"]*"', 'android:label="J&amp;J Messenger"', s, count=1)
open(p, 'w', encoding='utf-8').write(s)

# --- minSdk 23 ---
for g in glob.glob('android/app/build.gradle*'):
    t = open(g, encoding='utf-8').read()
    t = re.sub(r'minSdk(Version)?(\s*=\s*|\s+)flutter\.minSdkVersion',
               lambda m: 'minSdk%s%s23' % (m.group(1) or '', m.group(2)), t)
    open(g, 'w', encoding='utf-8').write(t)
print('Android configuration updated.')
PY

# App icon (J&J logo) for the Android launcher
if [ -d assets/icon/android/res ]; then
  cp -r assets/icon/android/res/. android/app/src/main/res/
  echo "App icon applied."
fi

# Web: J&J favicon, icons, manifest and index.html (flutter create may reset them)
if [ -d assets/web_template ]; then
  cp assets/web_template/index.html web/index.html
  cp assets/web_template/manifest.json web/manifest.json
  cp assets/icon/web/favicon.png web/favicon.png
  mkdir -p web/icons
  cp -r assets/icon/web/icons/. web/icons/
  echo "Web icon and index.html applied."
fi

flutter pub get
echo ""
echo "Done. Run: flutter run"
