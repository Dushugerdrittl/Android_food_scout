import 'package:flutter_test/flutter_test.dart';

import 'package:scout_analysis/core/utils/circuit_breaker.dart';

void main() {
  group('CircuitBreaker', () {
    test('starts closed and allows requests', () {
      final breaker = CircuitBreaker(name: 'test');
      expect(breaker.state, CircuitState.closed);
      expect(breaker.allowsRequests, isTrue);
    });

    test('opens after failureThreshold consecutive failures', () async {
      final breaker = CircuitBreaker(name: 'test', failureThreshold: 3);
      for (var i = 0; i < 3; i++) {
        try {
          await breaker.execute(() async => throw Exception('boom'));
        } on Object {
          // swallow test failures
        }
      }
      expect(breaker.state, CircuitState.open);
      expect(breaker.allowsRequests, isFalse);
    });

    test('fails fast with CircuitOpenException when open', () async {
      final breaker = CircuitBreaker(name: 'test', failureThreshold: 1);
      try {
        await breaker.execute(() async => throw Exception('boom'));
      } on Object {
        // expected
      }
      expect(breaker.state, CircuitState.open);

      expect(
        () => breaker.execute(() async => 'ok'),
        throwsA(isA<CircuitOpenException>()),
      );
    });

    test('resets to half-open after resetTimeout', () async {
      final breaker = CircuitBreaker(
        name: 'test',
        failureThreshold: 1,
        resetTimeout: Duration.zero,
      );
      try {
        await breaker.execute(() async => throw Exception('boom'));
      } on Object {
        // expected
      }
      expect(breaker.state, CircuitState.open);
      // Wait past the timeout so the next check trips half-open.
      await Future<void>.delayed(Duration.zero);
      expect(breaker.allowsRequests, isTrue);
      expect(breaker.state, CircuitState.halfOpen);
    });

    test('half-open success closes the circuit', () async {
      final breaker = CircuitBreaker(
        name: 'test',
        failureThreshold: 1,
        resetTimeout: Duration.zero,
      );
      try {
        await breaker.execute(() async => throw Exception('boom'));
      } on Object {
        // expected
      }
      await Future<void>.delayed(Duration.zero);
      final result = await breaker.execute(() async => 'ok');
      expect(result, 'ok');
      expect(breaker.state, CircuitState.closed);
    });

    test('half-open failure re-opens the circuit', () async {
      final breaker = CircuitBreaker(
        name: 'test',
        failureThreshold: 1,
        resetTimeout: Duration.zero,
      );
      try {
        await breaker.execute(() async => throw Exception('boom'));
      } on Object {
        // expected
      }
      await Future<void>.delayed(Duration.zero);
      try {
        await breaker.execute(() async => throw Exception('boom'));
      } on Object {
        // expected
      }
      expect(breaker.state, CircuitState.open);
    });

    test('success resets consecutive failure count', () async {
      final breaker = CircuitBreaker(name: 'test', failureThreshold: 2);
      try {
        await breaker.execute(() async => throw Exception('boom'));
      } on Object {
        // expected
      }
      final result = await breaker.execute(() async => 'ok');
      expect(result, 'ok');
      expect(breaker.state, CircuitState.closed);

      // One more failure must not open (counter was reset).
      try {
        await breaker.execute(() async => throw Exception('boom'));
      } on Object {
        // expected
      }
      expect(breaker.state, CircuitState.closed);
    });

    test('reset() returns to closed state', () async {
      final breaker = CircuitBreaker(name: 'test', failureThreshold: 1);
      try {
        await breaker.execute(() async => throw Exception('boom'));
      } on Object {
        // expected
      }
      breaker.reset();
      expect(breaker.state, CircuitState.closed);
      expect(breaker.allowsRequests, isTrue);
    });
  });
}