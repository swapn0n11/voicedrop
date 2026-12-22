# VoiceDrop

**Turn a 10-second voice ramble into structured action items.**  
Built by **Chrysaor Labs** (`com.chrysaorlabs.voicedrop`).

## Features

- **10-Second Voice Dump:** Hold or tap to record a quick ramble using on-device speech recognition, or type via the Quick Dump sheet.
- **Offline-First Task Parsing:** Splits messy speech into clean action items, extracts due dates (`Today · 5 PM`, `Tomorrow`, weekdays), `#tags`, and urgency (`Urgent`, `Normal`, `Later`) without needing an internet connection.
- **Optional BYOK AI Refinement:** Plug in your own **Gemini** or **OpenAI** API key in Settings (stored on-device via `flutter_secure_storage`) for even sharper cleanup.
- **Local Reminder Notifications:** Automatically schedules alerts for tasks with resolved due times.
- **Home Screen Widgets (Android & iOS):** Glance at pending counts and upcoming tasks, and tap **Dump** to jump straight into capture (`voicedrop://capture`).

## Download

Grab the latest Android APK from **[GitHub Releases](https://github.com/swapn0n11/voicedrop/releases)**:

1. Download **`VoiceDrop-v1.0.0.apk`** on your Android device.
2. Open the APK and allow *"Install unknown apps"* if prompted by Android.
3. Grant Microphone and Notification permissions inside the app when prompted.

> **iOS testers:** Unsigned `.ipa` builds (`VoiceDrop-v1.0.0-unsigned.ipa`) are also attached for sideloading via AltStore, SideStore, or TrollStore until App Store release.

## Development & Building from Source

```bash
flutter pub get
flutter analyze --no-fatal-infos
flutter test
flutter build apk --release
```

For signed release builds, copy your keystore into `android/app/voicedrop-release.jks` and configure `android/key.properties` (`storePassword`, `keyPassword`, `keyAlias`, `storeFile`). Both files are gitignored.
