import '../../../../domain/entities/auth_user.dart';
import '../../../../shared/enums/auth_provider.dart';
import '../firestore_converter.dart';

/// [FirestoreConverter] for [AuthUser].
///
/// User profiles sync to a `users/{uid}` document keyed by the auth UID.
/// Field names are Firestore-friendly (snake_case, no Dart-specific types).
class AuthUserConverter implements FirestoreConverter<AuthUser> {
  const AuthUserConverter();

  @override
  AuthUser fromMap(Map<String, dynamic> map, {String? documentId}) {
    if (documentId == null) {
      throw const FormatException('AuthUser documentId is required');
    }
    final provider = AuthProvider.values.firstWhere(
      (p) => p.label == map['provider'],
      orElse: () => AuthProvider.anonymous,
    );
    return AuthUser(
      uid: documentId,
      provider: provider,
      email: map['email'] as String?,
      displayName: map['displayName'] as String?,
      photoUrl: map['photoUrl'] as String?,
      isEmailVerified: map['emailVerified'] as bool? ?? false,
      createdAt: DateTime.tryParse(map['createdAt'] as String? ?? ''),
      hasCloudIdentity: true,
    );
  }

  @override
  Map<String, dynamic> toMap(AuthUser model) {
    return {
      'provider': model.provider.label,
      'email': model.email,
      'displayName': model.displayName,
      'photoUrl': model.photoUrl,
      'emailVerified': model.isEmailVerified,
      'createdAt': model.createdAt?.toIso8601String(),
    };
  }
}