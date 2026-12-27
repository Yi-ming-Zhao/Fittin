/// Sends a question to the service the lifter connected and brings the answer back piece by
/// piece. What is asked and what the answer means is the core's business.
library;

import 'model_calls_native.dart' if (dart.library.js_interop) 'model_calls_web.dart' as impl;

abstract interface class ModelCalls {
  /// The answer as text, in the pieces the network makes. Not listening any more gives the
  /// call up. Ends with [CallRefused], [CallTimedOut] or [CallUnreachable] when it fails.
  Stream<String> send({required String url, required String key, required String body});
}

/// The service answered with a status other than 2xx.
class CallRefused implements Exception {
  const CallRefused(this.status, this.body);

  final int status;
  final String body;
}

/// There was no answer, or it broke off.
class CallUnreachable implements Exception {
  const CallUnreachable();
}

class CallTimedOut implements Exception {
  const CallTimedOut();
}

/// Until the first word: a model at home may have to be loaded first.
const firstWait = Duration(seconds: 120);

/// Between two pieces.
const nextWait = Duration(seconds: 90);

/// The most of a refusal that is read.
const refusalBytes = 16 * 1024;

/// The calls of this device. Tests put their own here.
ModelCalls modelCalls = impl.openModelCalls();
