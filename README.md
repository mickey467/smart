# HOMEFLOW – Home Appliances Control (CSE322 / CSE411s)

Flutter Android app for the TM4C123GH6PM + HC-05 project. Bluetooth **Classic SPP**, 9600 baud, ASCII lines ending in `\n`.

## Get the APK (no local setup)
1. Create an empty GitHub repo and push this folder to it (`git init && git add . && git commit -m init && git push`).
2. Open the repo's **Actions** tab → **Build HOMEFLOW APK** (runs on every push, or press *Run workflow*).
3. When it finishes, download the **homeflow-apks** artifact: `app-release.apk` and `app-debug.apk`.

## Build locally
```
flutter create --platforms=android --org com.homeflow --project-name homeflow .
rm -f test/widget_test.dart
cp android_overrides/AndroidManifest.xml android/app/src/main/AndroidManifest.xml
flutter pub get && flutter analyze && flutter test
flutter build apk --release      # build/app/outputs/flutter-apk/app-release.apk
flutter build apk --debug        # build/app/outputs/flutter-apk/app-debug.apk
```

## Pair and connect
1. Power the HC-05 from the external 5 V supply (common GND with the LaunchPad).
2. Android Settings → Bluetooth → pair "HC-05" (PIN `1234` or `0000`).
3. Open HOMEFLOW → tap the status pill → grant the Nearby devices permission → tap **Connect** on the HC-05.
4. The app sends `STATUS?` automatically to synchronise the dashboard.

## Test with the board
- Temperature updates every second (`TEMP:xx.x`). Heat the LM35 above your limit → `ALARM:1` → red alert.
- Toggle lamp/plug: spinner until `ACK:LAMP:1` etc. arrives; no ACK within 4 s → error + Retry.
- Open/close the door switch → `DOOR:OPEN/CLOSED` → entries in Door activity (phone clock).
- Settings → send `LIMIT:30` → "Confirmed by the board" after `ACK:LIMIT:30`.

## Mock mode
Debug APK only: Bluetooth screen → "Mock mode". A yellow MOCK banner is shown. The release APK cannot enter mock mode.

## Assumptions
- Reply to `STATUS?` may be bare lines (`LAMP:1`, `PLUG:0`, `LIMIT:30`, `DOOR:OPEN`, `TEMP:..`, `ALARM:..`) or `ACK:` lines; both are accepted.
- The first door state after connecting is a baseline and is not logged; only later changes are.
- A temperature reading older than 4 s, or any reading while disconnected, is marked OUTDATED.
- Limit range accepted by the UI: -55..150 °C (LM35 range). The gauge shows 0..50 °C.

## Structure
`lib/models`, `lib/services` (protocol, transports, BluetoothService, storage), `lib/providers/home_provider.dart`, `lib/screens`, `lib/widgets`, `test/`.
Only `lib/services/classic_transport.dart` touches the Bluetooth plugin.

## Known limitations
- Not compiled or run by the author of this scaffold; first CI run may need small fixes (most likely in `classic_transport.dart` if the plugin API differs).
- No background service: the Bluetooth link is kept while the app is alive; the app resyncs/reconnects on resume.
- Door log time is the phone's receive time, not the moment the door moved.
