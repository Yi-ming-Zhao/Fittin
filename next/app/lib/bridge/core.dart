/// The app's side of the bridge to the Rust core. Screens use [Core]; nothing else in the
/// app knows about bytes, threads or workers.
library;

import 'dart:typed_data';

import 'package:fittin_api/fittin_api.dart';

export 'package:fittin_api/fittin_api.dart';

/// Carries one encoded request to the core and brings back its encoded response.
abstract interface class CoreChannel {
  /// Throws [CoreUnavailable] when the core cannot be reached.
  Future<Uint8List> send(Uint8List request);

  /// Closes the database. Requests still waiting fail with [CoreUnavailable].
  Future<void> close();
}

/// The core cannot be reached: it did not start, or the channel is closed. In a browser
/// this is also what happens when the app is already open in another tab.
class CoreUnavailable implements Exception {
  const CoreUnavailable(this.detail);
  final String detail;

  @override
  String toString() => 'CoreUnavailable: $detail';
}

/// The core answered that it could not do what was asked.
class CoreFailed implements Exception {
  const CoreFailed(this.failure);
  final Failure failure;

  @override
  String toString() => 'CoreFailed: $failure';
}

class Core {
  Core(this._channel);

  final CoreChannel _channel;

  /// Sends [request]. A failure answer is thrown as [CoreFailed].
  Future<Response> ask(Request request) async {
    final bytes = await _channel.send(request.bincodeSerialize());
    final response = Response.bincodeDeserialize(bytes);
    if (response is ResponseFailed) throw CoreFailed(response.value);
    return response;
  }

  Future<About> about() async => (await _expect<ResponseAbout>(const RequestAbout())).value;

  Future<Settings> settings() async =>
      (await _expect<ResponseSettings>(const RequestSettings())).value;

  Future<Settings> setUnit(WeightUnit unit) async =>
      (await _expect<ResponseSettings>(RequestSetUnit(unit: unit))).value;

  Future<BarLoad> loadBar(Weight wanted) async =>
      (await _expect<ResponseBarLoad>(RequestLoadBar(wanted: wanted))).value;

  Future<void> close() => _channel.close();

  Future<T> _expect<T extends Response>(Request request) async {
    final response = await ask(request);
    if (response is T) return response;
    throw StateError('${request.runtimeType} was answered with ${response.runtimeType}');
  }
}
