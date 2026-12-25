# Orbitune

**Orbitune** is a free, completely open-source (`GPL-3.0`), zero-tracker online and offline music player built with **Flutter**, **Dart 3**, **Material 3 Expressive**, **Riverpod**, and **SQLite**.

- **Zero paid features or subscriptions**
- **Zero mandatory registration or user accounts**
- **Zero API keys, Firebase, or proprietary backend servers**

---

## Key Features

- **Audio Playback Engine (`just_audio` + `audio_service` + `audio_session`):**
  - Gapless queue playback (`crossfade == 0s`) and dual-player `easeInOut` crossfade (`1s`–`12s`).
  - Android foreground `mediaPlayback` notification, lock-screen controls, Bluetooth/headset button support, incoming call/ducking audio focus, pause-on-headphone-disconnect, speed control (`0.5x`–`2.0x`), sleep timer (countdown or end-of-track), and idle standby buffer release.
  - HTTP, HTTPS, HLS, M3U8, MP3, AAC, FLAC, OGG, WAV, and direct stream URLs with configurable buffer profiles, Wi-Fi-only mode, data-saving mode, and exponential reconnection recovery.
- **YouTube Music Integration (Isolated & ToS-Compliant):**
  - Browsing, instant debounced search, suggestions, charts, genres, moods, song/artist/album/playlist details, and YouTube URL resolution via `dart_ytmusic_api` cached in `hive_ce`.
  - Lazy playback-only stream extraction via `youtube_explode_dart` with multi-client fallbacks (`androidVr -> ios -> tv -> safari`) and sealed failure mapping; YouTube tracks are strictly streaming-only and blocked from downloading.
- **Personal Library, Playlists, Local Music & Authorized Downloads:**
  - Favorites (songs, local tracks, artists, albums, playlists), listening history timeline, play-count tracking (`>= 30s` / `>= 50%`), custom collections, smart playlists, M3U8/JSON import & export (`compute()`), and full JSON backup/restore.
  - Local device audio scanner via Kotlin `LocalMediaStoreChannel.kt` + pure Dart `audio_metadata_reader` (tags, cover art, ReplayGain, embedded lyrics) and `package:path` folder browser.
  - Resumable HTTP `Range` download manager for authorized non-YouTube URLs with SHA-256/size deduplication and custom download directory selection.
- **Synced Lyrics, 10-Band Equalizer/DSP & Internet Radio:**
  - `flutter_lyric` v4 synced & static lyrics (`lyrics_cache` → local `.lrc` sidecar / embedded tags → zero-key LRCLIB → YTM fallback) with `.lrc`/`.txt` import, `±ms` offset calibration, and font/background customization.
  - Native Android `AudioEffectsChannel.kt` (`DynamicsProcessing` 10-band EQ, treble, stereo balance on API 28+; `AndroidEqualizer` fallback on API 24–27; `BassBoost`, `Virtualizer`, `Visualizer` FFT) + `AndroidLoudnessEnhancer` normalization & ReplayGain.
  - Internet Radio manager supporting M3U/M3U8/PLS playlists, direct HTTP/HTTPS/HLS streams, live ICY `StreamTitle` updates, and optional zero-key Radio Browser search.
- **Modern Adaptive UI (`23 / 23` Screens):**
  - Material 3 Expressive (`flex_color_scheme` + `dynamic_color` + offline `SpaceGrotesk` & `Inter` fonts) with System, Light, Obsidian Dark (`#0F0F23`), and AMOLED (`#000000`) themes, adaptive `< 600dp` / `600dp` / `1024dp` layouts, reduced-motion support, and full EN/ES/ZH/ZH-Hant localization (English, Spanish, Simplified Chinese, and Traditional Chinese).

---

## Architecture & Documentation

Orbitune follows **Clean Architecture + MVVM** with strict layer boundaries and a `sealed AppFailure` error hierarchy (`Result<T>`). Full project governance and specifications live under `docs/`:

- [docs/design.md](docs/design.md) — Visual design system, color tokens, typography, and adaptive breakpoints
- [docs/system_architecture.md](docs/system_architecture.md) — Layer boundaries, subsystems, Kotlin channels, SQLite schema, and routing
- [docs/app_feature.md](docs/app_feature.md) — Complete `377`-item `FEAT-XX-YY` specification matrix
- [docs/package.md](docs/package.md) — Verified Dart `3.12.2` dependencies, SDK pins, and excluded packages
- [docs/implementation_plan.md](docs/implementation_plan.md) — Phase-by-phase engineering blueprint
- [docs/implementation_tracker.md](docs/implementation_tracker.md) — Live completion matrix & verification log
- [docs/agent_rules.md](docs/agent_rules.md) — Coding standards, path safety, and verification gates
- [docs/memory.md](docs/memory.md) — Cross-session architectural decisions & solved pitfalls
- [third_party_licenses.md](third_party_licenses.md) — Open-source dependency & font license inventory

---

## Reproducible Build & Verification Instructions

### Toolchain Requirements
- **Flutter:** `3.46.0` (verified on `3.46.0-1.0.pre-65`)
- **Dart SDK:** `3.12.2` (`sdk: '^3.12.0'`)
- **Android Toolchain:** AGP `9.0.1`, Gradle `9.1.0`, Kotlin `2.3.20`, `compileSdk = 36`, `targetSdk = 35`, `minSdk = 24`, JDK `17`

### Setup & Code Generation
1. Verify lockfile-pinned dependencies:
   ```bash
   flutter pub get --enforce-lockfile
   ```
2. Generate localizations and Freezed / JSON / Riverpod code:
   ```bash
   flutter gen-l10n
   dart run build_runner build --force-jit --delete-conflicting-outputs
   ```
   *(Use `--force-jit` when building on Android FUSE / `noexec` filesystems.)*
3. Ensure AGP `9.0.1` Gradle settings stay normalized before Android builds:
   ```bash
   bash fix_gradle_agp9.sh
   ```

### Static Analysis & Test Verification
```bash
dart format --output=none --set-exit-if-changed lib test integration_test test_driver
flutter analyze --no-pub --suppress-analytics
flutter test --no-pub
flutter test --no-pub integration_test/app_test.dart
```

To run the integration suite on a connected Android device via `flutter drive`:
```bash
flutter drive --driver=test_driver/integration_test.dart --target=integration_test/app_test.dart
```

---

## License

Orbitune is licensed under the **GNU General Public License v3.0 (`GPL-3.0`)**. See [license](license) for the full license text and [third_party_licenses.md](third_party_licenses.md) for third-party notices.
