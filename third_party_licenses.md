# Orbitune — Third-Party Open-Source Licenses (`third_party_licenses.md`)

Orbitune is distributed under the **GNU General Public License v3.0 (`GPL-3.0`)** (see [license](license)). All bundled assets, runtime packages, and development dependencies are free and open-source software compatible with `GPL-3.0`, with zero proprietary SDKs, zero Firebase dependencies, and zero paid or telemetry-gated services.

---

## 1. Bundled Typography & Animation Assets

| Asset | Source / Author | License | Path in Repository |
|---|---|---|---|
| **Space Grotesk** | The Space Grotesk Project Authors (Florian Karsten) | **SIL Open Font License 1.1** | `assets/fonts/SpaceGrotesk-Variable.ttf`, `assets/fonts/OFL-SpaceGrotesk.txt` |
| **Inter** | The Inter Project Authors (Rasmus Andersson) | **SIL Open Font License 1.1** | `assets/fonts/Inter-Variable.ttf`, `assets/fonts/OFL-Inter.txt` |
| **Orbitune Lottie Vectors** | Orbitune Project | **GPL-3.0** | `assets/animations/empty_music.json`, `assets/animations/splash_orbit.json` |

---

## 2. Runtime Dependencies (`pubspec.yaml`)

| Package | Constraint | License | Role in Orbitune |
|---|---|---|---|
| `flutter` / `flutter_localizations` | SDK (`3.46.0-1.0.pre-65`) | BSD-3-Clause | UI toolkit, Material 3, localization delegates |
| `intl` | `any` (`0.20.3`) | BSD-3-Clause / MIT | Locale formatting & ICU message helpers |
| `just_audio` | `^0.10.6` | MIT *(ExoPlayer Apache-2.0)* | Core playback, gapless queues, `AudioPipeline` (`AndroidEqualizer`, `AndroidLoudnessEnhancer`) |
| `audio_service` | `^0.18.19` | MIT | `BaseAudioHandler` Android foreground media service & MediaSession |
| `audio_session` | `^0.2.4` | MIT | Audio focus, call ducking, headset disconnect (`becomingNoisyEventStream`) |
| `audio_video_progress_bar` | `^2.0.3` | MIT | Interactive seek/buffering bar on Now Playing |
| `dart_ytmusic_api` | `^1.3.7` | **GPL-3.0** | Unofficial YouTube Music metadata & discovery |
| `youtube_explode_dart` | `path: ./packages/youtube_explode_dart` (`3.1.0`) | BSD-3-Clause (`Copyright 2021 Mattia`) | Vendored Musify fork (`gokadzev/Musify` @ `4730b95`, `v10.8.2`) for lazy stream manifest extraction, `clientRequestHeaders()`, and multi-client fallback |
| `flutter_riverpod` | `^3.2.1` | MIT | MVVM state management & dependency injection |
| `riverpod_annotation` | `^4.0.2` | MIT | `@riverpod` provider annotations |
| `rxdart` | `^0.28.0` | Apache-2.0 | Reactive state/snapshot stream composition |
| `freezed_annotation` | `^3.1.0` | MIT | Immutable domain entity & sealed failure annotations |
| `json_annotation` | `^4.12.0` | MIT | JSON serialization annotations |
| `dio` | `^5.11.1` | MIT | Resumable HTTP `Range` downloads & network transport |
| `http` | `^1.7.0` | MIT | REST requests (LRCLIB, Radio Browser, M3U/PLS fetch) |
| `connectivity_plus` | `^7.3.2` | MIT | Wi-Fi-only gating & network recovery |
| `sqflite` | `^2.4.7` | BSD-2-Clause | Versioned SQLite persistence (11 indexed tables) |
| `shared_preferences` | `^2.5.6` | MIT | Startup settings persistence |
| `hive_ce` | `^2.25.0` | BSD-3-Clause / Apache-2.0 | TTL-aware metadata cache |
| `hive_ce_flutter` | `^2.6.2` | BSD-3-Clause / Apache-2.0 | Flutter initialization adapter for `hive_ce` |
| `flex_color_scheme` | `^8.4.0` | BSD-3-Clause | Material 3 Expressive themes (Light, Dark, AMOLED) |
| `dynamic_color` | `^1.9.0` | Apache-2.0 | Android 12+ dynamic wallpaper `ColorScheme` |
| `cached_network_image` | `^4.0.3` | MIT | Memory/disk bounded artwork cache |
| `palette_generator_plus` | `^1.0.0` | BSD-3-Clause | Artwork swatch extraction for Now Playing gradients |
| `shimmer` | `^4.0.0` | BSD-3-Clause | Skeleton loading placeholders |
| `lottie` | `^3.7.0` | MIT | Empty state & splash vector micro-animations |
| `flutter_animate` | `^4.5.2` | BSD-3-Clause | Motion transitions (reduced-motion safe) |
| `file_picker` | `^13.6.3` | MIT | Directory, image, `.lrc`, and backup file picking |
| `path_provider` | `^2.1.6` | MIT | App documents, support, and cache directories |
| `path` | `^1.9.1` | MIT | Cross-platform path joining/splitting/extensions |
| `permission_handler` | `^12.0.3` | MIT | Runtime notification, audio storage, and optional visualizer permissions |
| `share_plus` | `^13.3.1` | MIT | Native share sheet for tracks, playlists, and JSON backups |
| `flutter_cache_manager` | `^3.6.0` | MIT | Bounded disk cache management |
| `audio_metadata_reader` | `^1.8.1` | MIT | Pure Dart ID3/Vorbis/MP4 tags, cover art, ReplayGain, and embedded lyrics |
| `crypto` | `^3.0.8` | BSD-3-Clause | SHA-256 hashing for download deduplication |
| `package_info_plus` | `^10.2.2` | MIT | Version & build metadata on About & Settings screens |
| `logging` | `^1.3.0` | BSD-3-Clause | Structured diagnostic log forwarding into `AppLogger` |
| `flutter_lyric` | `^4.1.0` | BSD-3-Clause | Synced & static LRC lyrics canvas renderer |
| `go_router` | `^18.2.1` | BSD-3-Clause | Declarative `StatefulShellRoute` & deep-link routing |

---

## 3. Development & Testing Dependencies (`dev_dependencies`)

| Package | Constraint | License | Role |
|---|---|---|---|
| `flutter_test` | SDK | BSD-3-Clause | Unit & widget tests |
| `integration_test` | SDK | BSD-3-Clause | End-to-end integration test binding & driver |
| `flutter_lints` | `^6.0.0` | MIT | Base Dart/Flutter lint ruleset |
| `build_runner` | `^2.15.1` | MIT | Codegen runner (`--force-jit`) |
| `riverpod_generator` | `^4.0.3` | MIT | Riverpod code generator |
| `freezed` | `^3.2.5` | MIT | Immutable model & sealed union generator |
| `json_serializable` | `^6.13.0` | BSD-3-Clause | JSON serialization generator |
| `sqflite_common_ffi` | `^2.4.8` | BSD-2-Clause | Host SQLite verification & migration tests |
| `mocktail` | `^1.0.5` | MIT | Null-safe mocking in unit tests |

---

## 4. Runtime Inspection

Inside the app, **Settings → Open-Source Licenses** (`/settings/licenses`) displays the full `LicenseRegistry` notices collected from Flutter and every compiled dependency alongside Orbitune's `GPL-3.0` and SIL OFL 1.1 notices.
