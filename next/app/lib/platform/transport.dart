/// Talks to the lifter's server, and to nothing else. Tests and previews put a server in
/// memory in its place.
library;

import 'transport_native.dart' if (dart.library.js_interop) 'transport_web.dart' as impl;

class ServerAnswer {
  const ServerAnswer(this.status, this.body);

  final int status;
  final String body;
}

/// Nobody answered: no connection, a wrong address, or it took too long.
class Unreachable implements Exception {
  const Unreachable();
}

abstract interface class Transport {
  /// Throws [Unreachable]. Any answer is an answer, also an error.
  Future<ServerAnswer> send(String method, Uri url, Map<String, String> headers, [String? body]);
}

/// A gym has slow networks; nothing waits for this.
const answerTime = Duration(seconds: 40);

Transport openTransport() => impl.openTransport();
