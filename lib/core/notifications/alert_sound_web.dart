import 'dart:js_interop';

@JS('AudioContext')
extension type _Context._(JSObject _) implements JSObject {
  external _Context();
  external _Oscillator createOscillator();
  external _Gain createGain();
  external JSObject get destination;
  external double get currentTime;
  external JSPromise<JSAny?> resume();
}

extension type _Oscillator._(JSObject _) implements JSObject {
  external _Param get frequency;
  external void connect(JSObject node);
  external void start(double when);
  external void stop(double when);
}

extension type _Gain._(JSObject _) implements JSObject {
  external _Param get gain;
  external void connect(JSObject node);
}

extension type _Param._(JSObject _) implements JSObject {
  external set value(double v);
}

_Context? _context;

/// Browsers only allow sound after the person has touched the page once.
void primeAlertSound() {
  try {
    (_context ??= _Context()).resume();
  } catch (_) {
    // the browser has no audio: the message still shows
  }
}

/// Two short rising notes.
Future<void> playAlertSound() async {
  final context = _context;
  if (context == null) return;
  try {
    var at = context.currentTime;
    for (final note in [880.0, 1175.0]) {
      final oscillator = context.createOscillator();
      final gain = context.createGain();
      oscillator.frequency.value = note;
      gain.gain.value = 0.15;
      oscillator.connect(gain);
      gain.connect(context.destination);
      oscillator.start(at);
      oscillator.stop(at + 0.15);
      at += 0.18;
    }
  } catch (_) {
    // the browser has no audio: the message still shows
  }
}
