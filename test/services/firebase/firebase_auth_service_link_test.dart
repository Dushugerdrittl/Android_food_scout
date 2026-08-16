import 'package:flutter_test/flutter_test.dart';

import 'package:scout_analysis/domain/entities/auth_user.dart';
import 'package:scout_analysis/shared/enums/auth_provider.dart';

void main() {
  group('AuthUser provider resolution', () {
    test('anonymous user has anonymous provider', () {
      final user = AuthUser(
        uid: 'uid-1',
        provider: AuthProvider.anonymous,
      );
      expect(user.provider, AuthProvider.anonymous);
    });

    test('google user has google provider', () {
      final user = AuthUser(
        uid: 'uid-1',
        provider: AuthProvider.google,
        email: 'user@example.com',
      );
      expect(user.provider, AuthProvider.google);
    });

    test('email user has email provider', () {
      final user = AuthUser(
        uid: 'uid-1',
        provider: AuthProvider.email,
        email: 'user@example.com',
      );
      expect(user.provider, AuthProvider.email);
    });
  });
}
