import 'dart:async';
import 'dart:io';

import 'package:firebase_auth/firebase_auth.dart' hide AuthProvider;
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:mocktail/mocktail.dart';
import 'package:scout_analysis/core/constants/hive_boxes.dart';
import 'package:scout_analysis/core/utils/result.dart';
import 'package:scout_analysis/domain/entities/auth_user.dart';
import 'package:scout_analysis/services/cache/offline_cache_database.dart';
import 'package:scout_analysis/services/firebase/firebase_auth_service.dart';
import 'package:scout_analysis/shared/enums/auth_provider.dart';

class _MockFirebaseAuth extends Mock implements FirebaseAuth {}

class _MockGoogleSignIn extends Mock implements GoogleSignIn {}

class _FakeAuthCredential extends Fake implements AuthCredential {}

class _FakeUserCredential extends Fake implements UserCredential {
  _FakeUserCredential(this.user);

  @override
  final User? user;
}

class _FakeUser extends Fake implements User {
  _FakeUser({
    this.uid = 'guest-uid',
    this.isAnonymous = true,
    this.providerData = const [],
    this.email,
    this.linkWithCredentialHandler,
  });

  @override
  final String uid;

  @override
  final bool isAnonymous;

  @override
  final List<UserInfo> providerData;

  @override
  final String? email;

  @override
  String? get displayName => null;

  @override
  String? get photoURL => null;

  @override
  bool get emailVerified => false;

  @override
  UserMetadata get metadata => _FakeUserMetadata();

  final Future<UserCredential> Function(AuthCredential credential)?
  linkWithCredentialHandler;

  @override
  Future<UserCredential> linkWithCredential(AuthCredential credential) {
    final handler = linkWithCredentialHandler;
    if (handler == null) {
      throw StateError('linkWithCredential was not configured for this fake');
    }
    return handler(credential);
  }
}

class _FakeUserInfo extends Fake implements UserInfo {
  _FakeUserInfo(this.providerId);

  @override
  final String providerId;
}

class _FakeGoogleSignInAccount extends Fake implements GoogleSignInAccount {
  @override
  GoogleSignInAuthentication get authentication =>
      const GoogleSignInAuthentication(idToken: 'google-id-token');
}

class _FakeSignedInUser extends Fake implements User {
  @override
  bool get isAnonymous => false;
}

class _FakeUserMetadata extends Fake implements UserMetadata {
  @override
  DateTime? get creationTime => null;
}

void main() {
  setUpAll(() {
    registerFallbackValue(_FakeAuthCredential());
  });

  test('concurrent guest sign-in calls share one Firebase request', () async {
    final tempDir = await Directory.systemTemp.createTemp(
      'food_scout_auth_test',
    );
    final database = OfflineCacheDatabase(
      hiveInit: () async => Hive.init(tempDir.path),
    );
    await database.initialize();

    try {
      final auth = _MockFirebaseAuth();
      final credentials = Completer<UserCredential>();
      when(() => auth.currentUser).thenReturn(null);
      when(
        () => auth.signInAnonymously(),
      ).thenAnswer((_) => credentials.future);
      final service = FirebaseAuthService(
        auth: auth,
        googleSignIn: _MockGoogleSignIn(),
        database: database,
      );

      final first = service.signInAnonymously();
      final second = service.signInAnonymously();

      expect(identical(first, second), isTrue);
      verify(() => auth.signInAnonymously()).called(1);

      credentials.complete(_FakeUserCredential(_FakeUser()));
      final result = await first;
      expect((result as Success<AuthUser>).value.uid, 'guest-uid');
      expect(await second, result);
      expect(database.settings.get(SettingsKeys.explicitGuestSession), isTrue);
    } finally {
      await Hive.deleteFromDisk();
      await tempDir.delete(recursive: true);
    }
  });

  test('guest continuation reuses an existing anonymous account', () async {
    final tempDir = await Directory.systemTemp.createTemp(
      'food_scout_auth_test',
    );
    final database = OfflineCacheDatabase(
      hiveInit: () async => Hive.init(tempDir.path),
    );
    await database.initialize();

    try {
      final auth = _MockFirebaseAuth();
      final existingUser = _FakeUser();
      when(() => auth.currentUser).thenReturn(existingUser);
      final service = FirebaseAuthService(
        auth: auth,
        googleSignIn: _MockGoogleSignIn(),
        database: database,
      );

      final result = await service.signInAnonymously();

      expect((result as Success<AuthUser>).value.uid, 'guest-uid');
      expect(database.settings.get(SettingsKeys.explicitGuestSession), isTrue);
      verifyNever(() => auth.signInAnonymously());
    } finally {
      await Hive.deleteFromDisk();
      await tempDir.delete(recursive: true);
    }
  });

  test(
    'guest continuation does not replace an existing signed-in account',
    () async {
      final auth = _MockFirebaseAuth();
      when(() => auth.currentUser).thenReturn(_FakeSignedInUser());
      final service = FirebaseAuthService(
        auth: auth,
        googleSignIn: _MockGoogleSignIn(),
      );

      final result = await service.signInAnonymously();

      expect(result, isA<Failure<AuthUser>>());
      verifyNever(() => auth.signInAnonymously());
    },
  );

  test('sign out clears the explicit guest session marker', () async {
    final tempDir = await Directory.systemTemp.createTemp(
      'food_scout_auth_test',
    );
    final database = OfflineCacheDatabase(
      hiveInit: () async => Hive.init(tempDir.path),
    );
    await database.initialize();

    try {
      await database.settings.put(SettingsKeys.explicitGuestSession, true);
      final auth = _MockFirebaseAuth();
      when(() => auth.currentUser).thenReturn(null);
      when(() => auth.signOut()).thenAnswer((_) async {});
      final service = FirebaseAuthService(
        auth: auth,
        googleSignIn: _MockGoogleSignIn(),
        database: database,
      );

      final result = await service.signOut();

      expect(result, isA<Success<void>>());
      expect(database.settings.get(SettingsKeys.explicitGuestSession), isNull);
    } finally {
      await Hive.deleteFromDisk();
      await tempDir.delete(recursive: true);
    }
  });

  test(
    'switching to guest refuses an existing Firebase guest session',
    () async {
      final auth = _MockFirebaseAuth();
      when(() => auth.currentUser).thenReturn(_FakeUser());
      final service = FirebaseAuthService(
        auth: auth,
        googleSignIn: _MockGoogleSignIn(),
      );

      final result = await service.switchToGuest();

      expect(result, isA<Failure<void>>());
      expect(
        (result as Failure<void>).error.message,
        'You are already using guest mode.',
      );
      verifyNever(() => auth.signOut());
    },
  );

  test('Firebase failure creates and reuses a persisted local guest', () async {
    final tempDir = await Directory.systemTemp.createTemp(
      'food_scout_auth_test',
    );
    final database = OfflineCacheDatabase(
      hiveInit: () async => Hive.init(tempDir.path),
    );
    await database.initialize();

    try {
      final auth = _MockFirebaseAuth();
      when(() => auth.currentUser).thenReturn(null);
      when(() => auth.signInAnonymously()).thenAnswer(
        (_) async => throw FirebaseAuthException(
          code: 'network-request-failed',
          message: 'offline',
        ),
      );
      final service = FirebaseAuthService(
        auth: auth,
        googleSignIn: _MockGoogleSignIn(),
        database: database,
      );

      final first = await service.signInAnonymously();
      final second = await service.signInAnonymously();

      final firstUser = (first as Success<AuthUser>).value;
      final secondUser = (second as Success<AuthUser>).value;
      expect(firstUser.provider, AuthProvider.anonymous);
      expect(firstUser.hasCloudIdentity, isFalse);
      expect(secondUser.uid, firstUser.uid);
      expect(database.settings.get('local_guest_uid'), firstUser.uid);
      verify(() => auth.signInAnonymously()).called(2);
    } finally {
      await Hive.deleteFromDisk();
      await tempDir.delete(recursive: true);
    }
  });

  test(
    'creating an email account never silently switches to an existing account',
    () async {
      final guest = _FakeUser(
        linkWithCredentialHandler: (_) async => throw FirebaseAuthException(
          code: 'email-already-in-use',
          message: 'credential belongs to another account',
        ),
      );
      final auth = _MockFirebaseAuth();
      when(() => auth.currentUser).thenReturn(guest);
      final service = FirebaseAuthService(
        auth: auth,
        googleSignIn: _MockGoogleSignIn(),
      );

      final result = await service.signUpWithEmail(
        ' person@example.com ',
        'password',
        confirmAccountSwitch: true,
      );
      expect(result, isA<Failure<AuthUser>>());
      expect((result as Failure<AuthUser>).error.message, contains('Sign in'));
      verifyNever(
        () => auth.signInWithEmailAndPassword(
          email: 'person@example.com',
          password: 'password',
        ),
      );
    },
  );

  test(
    'Google credential conflict signs into the existing account without migration',
    () async {
      final existingAccount = _FakeUser(
        uid: 'existing-google-uid',
        isAnonymous: false,
        providerData: [_FakeUserInfo('google.com')],
        email: 'person@example.com',
      );
      final guest = _FakeUser(
        linkWithCredentialHandler: (_) async => throw FirebaseAuthException(
          code: 'credential-already-in-use',
          message: 'credential belongs to another account',
        ),
      );
      final auth = _MockFirebaseAuth();
      final googleSignIn = _MockGoogleSignIn();
      var switched = false;
      when(
        () => auth.currentUser,
      ).thenAnswer((_) => switched ? existingAccount : guest);
      when(() => auth.signInWithCredential(any())).thenAnswer((_) async {
        switched = true;
        return _FakeUserCredential(existingAccount);
      });
      when(() => googleSignIn.initialize()).thenAnswer((_) async {});
      when(
        () => googleSignIn.authenticate(),
      ).thenAnswer((_) async => _FakeGoogleSignInAccount());
      final service = FirebaseAuthService(
        auth: auth,
        googleSignIn: googleSignIn,
      );

      final unconfirmed = await service.signInWithGoogle();
      expect(unconfirmed, isA<Failure<AuthUser>>());
      verifyNever(() => auth.signOut());

      final result = await service.signInWithGoogle(confirmAccountSwitch: true);

      final signedInUser = (result as Success<AuthUser>).value;
      expect(signedInUser.uid, 'existing-google-uid');
      expect(signedInUser.provider, AuthProvider.google);
      verifyNever(() => auth.signOut());
      verify(() => auth.signInWithCredential(any())).called(1);
      verify(() => googleSignIn.initialize()).called(1);
      verify(() => googleSignIn.authenticate()).called(2);
    },
  );

  test('email sign-in does not replace a guest without confirmation', () async {
    final auth = _MockFirebaseAuth();
    when(() => auth.currentUser).thenReturn(_FakeUser());
    final service = FirebaseAuthService(
      auth: auth,
      googleSignIn: _MockGoogleSignIn(),
    );

    final result = await service.signInWithEmail(
      'person@example.com',
      'password',
    );

    expect(result, isA<Failure<AuthUser>>());
    verifyNever(
      () => auth.signInWithEmailAndPassword(
        email: 'person@example.com',
        password: 'password',
      ),
    );
  });

  test(
    'confirmed email sign-in keeps guest history separate and succeeds',
    () async {
      final auth = _MockFirebaseAuth();
      final guest = _FakeUser();
      final account = _FakeUser(
        uid: 'existing-email-uid',
        isAnonymous: false,
        providerData: [_FakeUserInfo('password')],
      );
      var switched = false;
      when(
        () => auth.currentUser,
      ).thenAnswer((_) => switched ? account : guest);
      when(
        () => auth.signInWithEmailAndPassword(
          email: 'person@example.com',
          password: 'password',
        ),
      ).thenAnswer((_) async {
        switched = true;
        return _FakeUserCredential(account);
      });
      final service = FirebaseAuthService(
        auth: auth,
        googleSignIn: _MockGoogleSignIn(),
      );

      final result = await service.signInWithEmail(
        'person@example.com',
        'password',
        confirmAccountSwitch: true,
      );

      expect((result as Success<AuthUser>).value.uid, 'existing-email-uid');
      verify(
        () => auth.signInWithEmailAndPassword(
          email: 'person@example.com',
          password: 'password',
        ),
      ).called(1);
    },
  );
}
