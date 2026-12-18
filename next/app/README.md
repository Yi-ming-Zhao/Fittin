# Fittin 2.0 app

The screens. Training logic and the database are the Rust core in `../crates`; this app
reaches it only through `lib/bridge/` (design D8 in `openspec/changes/fittin-2-0/design.md`).

```
lib/bridge/core.dart            what screens use: typed requests, typed answers
lib/bridge/channel_native.dart  phones and desktops: the core on its own thread (dart:ffi)
lib/bridge/channel_web.dart     browsers: the core in a worker, database in the browser
lib/features/                   one folder per feature; features never import each other
packages/fittin_api/            generated from Rust, never edited by hand
hook/build.dart                 builds the core for the platform Flutter is building
tool/build_web_core.sh          builds the core for browsers into web/core/
tool/web_test.py                the built web app in a real browser (CI: three browsers)
tool/ios_sim_test.sh            the integration test on an iPhone simulator (CI, macOS only)
```

For now there is one temporary screen, `features/bridge_demo`, which proves the bridge on
each platform.

## Run

Needs Flutter 3.50 and rustup. The first build downloads the Rust targets listed in
`../crates/ffi/rust-toolchain.toml`.

```sh
flutter run                                   # a phone or emulator
tool/build_web_core.sh && flutter run -d chrome
```

Do not set `RUSTFLAGS` for Android builds: the build hook then leaves out the flag that
makes the core work on phones with 16 KB memory pages (`tool/check_apk.py` checks an APK).

## Test

```sh
flutter test                      # also builds the real core and talks to it
flutter test integration_test     # on a connected phone, emulator or simulator
tool/build_web_core.sh && flutter build web --release && python3 tool/web_test.py
```

Widget tests use `test/fake_channel.dart`, so they need no Rust.

## After changing `../crates/api/src/wire.rs`

```sh
FITTIN_WRITE_DART=1 cargo test -p fittin-api --test dart_package
```

This rewrites `packages/fittin_api`. `cargo test` fails while the two differ, and
`test/wire_test.dart` fails until it has an expectation for every new value.
