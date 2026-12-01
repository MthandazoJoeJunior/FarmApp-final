# Performance and device tests

## Measured (2026-12-01, this repository)

**Release builds:**

| Build | Size |
|---|---|
| APK, armeabi-v7a (`flutter build apk --release --split-per-abi`) | **25.6 MB** |
| APK, arm64-v8a | **27.3 MB** |
| APK, x86_64 | **28.8 MB** |
| App Bundle (`flutter build appbundle --release`), all ABIs + symbols | 66.7 MB. Play delivers one ABI per phone, so expect a download close to the split APKs, compressed. Read the exact figure from Play Console → Android vitals → App size. |

**Where the arm64 APK size goes:**

| Part | Size |
|---|---|
| Flutter engine | 11.6 MB |
| App code (Dart AOT, including packages) | 10.7 MB |
| Assets | ~4 MB |
| Fonts (4 × NunitoSans) | 0.43 MB |
| Material icons | 15 KB (tree-shaken) |

**Easy savings** (not done; need a decision):
- **Unused old images, ~1 MB.** Referenced nowhere in code, data or tests:
  - `assets/images/img_main.png`, `img.png`, `bottom_img_1.png`, `bottom_img_2.png`, `helpdesk.png`, `logo.png`, `image_1.jpg`, `image_2.jpg`
  - `assets/groundnut.jpg`
- **Large crop pictures, ~1 MB.** Re-compress to WebP or JPEG at 70–80% and ≤ 800 px:
  - `assets/images/soyabeans.png` (454 KB), `image_1.png` (438 KB), `assets/maize.jpg` (367 KB), `assets/wheat.jpg` (355 KB)
- **Fonts.** Keep 2 weights of Nunito Sans instead of 4.

**Automated checks that pass:**
- `flutter test`: unit, widget, journey and contract tests.
- `backend/`: `dart test`.
- Airplane mode is covered by tests:
  - offline measuring;
  - the offline chat search;
  - queued health checks;
  - "Delete my data" offline.

## Not measured here: run on real phones before launch

There was no Android device or emulator in this environment. Record the
results in the tables.

### 1. Cold start under 3 s on a 2 GB RAM Android phone

Use a phone like a Samsung Galaxy A03 Core or Tecno Spark Go (Android Go, 2 GB).

```sh
flutter run --profile --trace-startup -d <device>
# build/start_up_info.json -> timeToFirstFrameMicros
adb shell am force-stop com.example.easy_farm
adb shell am start -W -n com.example.easy_farm/.MainActivity   # TotalTime (ms), cold
```

Repeat 5 times after a reboot and take the median.

What keeps start-up light:
- Data files load lazily, per screen.
- Weather loads after the first frame and reads the cache first.
- The content update check waits 5 s and runs in the background.
- Hive opens one box.

| Phone | Android | RAM | Cold start (median) | Pass < 3 s |
|---|---|---|---|---|
| | | 2 GB | | |

### 2. Slow and no network (2G / 3G / airplane mode)

- **Emulator:** Extended controls → Cellular → Network type GSM (2G) or UMTS
  (3G), signal "poor".
- **Real phone:** Developer options → Network → set preferred network to 2G,
  or use a hotspot from a laptop with traffic shaping.

| Check | 2G | 3G | Airplane |
|---|---|---|---|
| App opens and guides work | | | |
| Weather shows the cached forecast and "offline" note; no endless spinner | | | |
| Growth check: manual measuring works | | | |
| Health check: sends within 20 s, or queues with "We will check this when you are back online" | | | |
| Queued checks go out when the network returns, with a notification | | | |
| Chat: reply streams on 3G; "You're offline" with FAQ cards when offline | | | |
| Content update does not slow start-up | | | |

### 3. Android back behaviour (gesture and button navigation)

Test on **Android 10** and **Android 14**, each with 3-button navigation and
with gesture navigation (Settings → System → Gestures). The predictive back
animation on 14 needs Developer options → "Predictive back animations".

| Action | Expected | A10 buttons | A10 gestures | A14 buttons | A14 gestures |
|---|---|---|---|---|---|
| Back on Home | First press: "Press back again to exit Easy Farm"; second press closes the app | | | | |
| Back on Crops / Scan / Chat / More | Goes to Home | | | | |
| Back from a crop guide | Crops list | | | | |
| Back from a chat action (e.g. Open groundnut guide) | Chat, with history | | | | |
| Back in the growth survey | Previous question; on question 1: "Save and leave / Discard / Keep going" | | | | |
| Back from measuring with a measured plant | "Discard your answers?" | | | | |
| Back from Help with typed text | "Discard your answers?" | | | | |
| Back from the consent screen (first run) | Welcome pages | | | | |

### 4. Name check

The automated part is `test/branding_test.dart`:
- launcher label;
- iOS display name;
- app title;
- About and share text;
- no old name in anything that ships.

Also check by eye: launcher icon label, splash, Home app bar, About and the
store listing.
