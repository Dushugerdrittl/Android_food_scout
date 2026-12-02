import 'dart:async';

/// Debounces a callback so it fires only after [duration] of inactivity.
///
/// Used by the search pipeline to avoid hitting the network on every keystroke:
/// a fresh call to [call] cancels any pending invocation and restarts the
/// timer, so bursts of input collapse into a single trailing call after
/// [duration] has elapsed (default 300 ms).
class Debouncer {
  Debouncer({this.duration = const Duration(milliseconds: 300)});

  final Duration duration;

  Timer? _timer;

  /// Schedules [action] to run after [duration] of no further [call]s.
  /// Cancels any pending run first.
  void call(void Function() action) {
    _timer?.cancel();
    _timer = Timer(duration, action);
  }

  /// Cancels any pending run without executing it.
  void cancel() {
    _timer?.cancel();
    _timer = null;
  }
}
