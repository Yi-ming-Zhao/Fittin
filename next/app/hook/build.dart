// Builds the Rust core (next/crates/ffi) for the platform Flutter is building, and bundles
// it with the app. Runs on `flutter build`, `flutter run` and `flutter test`.
//
// Web is not built here: see tool/build_web_core.sh.
import 'package:hooks/hooks.dart';
import 'package:native_toolchain_rust/native_toolchain_rust.dart';

void main(List<String> args) async {
  await build(args, (input, output) async {
    await const RustBuilder(
      // The library that declares the functions: lib/bridge/core_library.dart.
      assetName: 'bridge/core_library.dart',
      cratePath: '../crates/ffi',
    ).run(input: input, output: output);
  });
}
