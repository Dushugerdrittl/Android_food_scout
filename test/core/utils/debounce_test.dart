import 'package:flutter_test/flutter_test.dart';
import 'package:scout_analysis/core/utils/debounce.dart';

void main() {
  test('Debouncer fires once after the quiet period', () async {
    final debouncer = Debouncer(duration: const Duration(milliseconds: 40));
    var count = 0;

    debouncer.call(() => count++);
    debouncer.call(() => count++);
    debouncer.call(() => count++);

    expect(count, 0);
    await Future<void>.delayed(const Duration(milliseconds: 80));
    expect(count, 1);

    debouncer.cancel();
  });

  test('Debouncer.cancel drops the pending invocation', () async {
    final debouncer = Debouncer(duration: const Duration(milliseconds: 30));
    var count = 0;

    debouncer.call(() => count++);
    debouncer.cancel();

    await Future<void>.delayed(const Duration(milliseconds: 60));
    expect(count, 0);
  });
}
