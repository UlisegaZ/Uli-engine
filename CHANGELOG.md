# Uli Engine v5.6.1 (Pre-release)

- Fixing memory leaks and lag spikes

# Uli Engine v5.6

## Online & UI
- [NEW] Overhauled Character Selector and Online Results screens (stage concept & layout inspired by @Snirozu — Psych Online)
- [UPD] Improved the Skins section in the Mod Downloader

## Mod Downloader
- [NEW] Added Google Drive file/folder scraping for GameBanana alternate sources
- [PERF] Much faster GameBanana downloads with 4x parallel Range streaming and 256 KB write buffers (it was really slow — no one told me bruh)

## Compatibility & Fixes
- [UPD] Major CNE compact fixes
- [FIX] Aligned competitive replay simulation and local playback with PlayState hit rules
- [PERF] Eliminated redundant GC stalls when switching between Freeplay categories and song list on Android

# Uli Engine v5.5.4

## Performance & Mobile
- [PERF] Cut peak RAM usage on Android 4 GB devices (GPU-only large textures with transparent CPU pixel-read fallback, major GC + memory trim on heavy songs)
- [PERF] Serialized giant PNG decoding in LoadingState and freed Freeplay memory before song launch
- [NEW] Added Automatic Shader Quality option (auto-adjusts shader resolution dynamically)
- [FIX] Hardened Vorbis Audio Streaming (`NativeAudioSource` FIFO buffer queue + pause/resync fixes)

## Compatibility & Shaders
- [FIX] Fixed GLSL ES 1.00 local array initializers and poisoned null shader precompile cache causing black screens on Android
- [FIX] Fixed Psych 1.0.4 NoteSplash RGB mask detection and Lua slot-0 recycling
- [FIX] Fixed Codename Engine botplay health-drain kills, song-end state transitions, and 20:9 widescreen overlay wings
- [FIX] Fixed V-Slice HScript callback signatures and camera follow/zoom parity

## Online
- [UPD] Faster P2P relay fallback, deferred skin sync during song load, and automatic mod list refresh after downloads
- [FIX] Enabled full declarative server UI extensions (`uiSync`, `uiData`, `uiView`, `authForm`, `installMod`) in public builds

# Uli Engine v5.5.3

- Better V slice & CNE compact & Bug fixes

# Uli Engine v5.5.2

## Highlights
- [FIX] Improved V-Slice and Codename compatibility (cameras, shaders, scripts, scripted classes, and events)
- [FIX] Fixed Linux audio output hot-switching and texture upload diagnostics
- [UPD] Improved online sync, multi-player judgements, lobby staging, and leaderboard deduplication
- [FIX] Improved mod importer stability and download overlay input handling

# Uli Engine v5.5.1

- Online fixes

# Uli Engine v5.5

## Highlights
- [UPD] Improved performance
- [NEW] Added mod downloader and GameBanana / Google Drive mod linker
- [FIX] Fixed memory leak
- [NEW] Ranked system (beta)
- [NOTE] Still no password recovery system lol
- [UPD] Better online transfer
- [UPD] Better V-Slice compat
- [NEW] Added Linux build and Linux patch
