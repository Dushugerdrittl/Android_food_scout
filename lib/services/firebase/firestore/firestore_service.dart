import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../core/errors/failure.dart';
import '../../../core/utils/result.dart';
import 'firestore_converter.dart';

/// Low-level, typed access to Cloud Firestore.
///
/// Lives in `services/firebase/firestore/` per the vendor-wrapper rule
/// (ADR-15): no feature/presentation/repository code ever imports
/// `cloud_firestore` directly. Repositories consume [FirestoreCollection]
/// handles obtained from this service.
///
/// This layer is intentionally **not a repository**: it performs generic
/// document CRUD and returns [Result] for a single error-retry UI pattern
/// (ADR-14). No collections are created here — [FirestoreCollection] paths
/// are declared by the consumer at call time and documents are only touched
/// when a method is invoked. No business logic lives in this class.
class FirestoreService {
  FirestoreService({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  /// Creates a typed collection handle for [path] using [converter].
  ///
  /// Repository-access entry point: the provider layer wires concrete
  /// collections (e.g. `users`, `products`, `scans`) so repositories receive
  /// already-typed gateways.
  FirestoreCollection<T> collection<T>(
    String path,
    FirestoreConverter<T> converter,
  ) {
    return FirestoreCollection<T>(_firestore, path, converter);
  }

  /// Reads a single document by full [path]. Returns `null` when absent.
  Future<Result<Map<String, dynamic>?>> readDocument(String path) async {
    try {
      final snapshot = await _firestore.doc(path).get();
      return Success(snapshot.data());
    } on FirebaseException catch (error) {
      return Failure(FirestoreFailure(_message(error)));
    } catch (error) {
      return Failure(FirestoreFailure('Firestore read failed: $error'));
    }
  }

  /// Writes (creates or overwrites) a document at full [path].
  Future<Result<void>> writeDocument(
    String path,
    Map<String, dynamic> data,
  ) async {
    try {
      await _firestore.doc(path).set(data);
      return const Success(null);
    } on FirebaseException catch (error) {
      return Failure(FirestoreFailure(_message(error)));
    } catch (error) {
      return Failure(FirestoreFailure('Firestore write failed: $error'));
    }
  }

  /// Deletes the document at full [path]. No-op when absent.
  Future<Result<void>> deleteDocument(String path) async {
    try {
      await _firestore.doc(path).delete();
      return const Success(null);
    } on FirebaseException catch (error) {
      return Failure(FirestoreFailure(_message(error)));
    } catch (error) {
      return Failure(FirestoreFailure('Firestore delete failed: $error'));
    }
  }

  String _message(FirebaseException error) => _firestoreMessage(error);
}

/// Maps a [FirebaseException] to a user-facing message.
///
/// Detects the common "Firestore was never set up" misconfiguration — the
/// Cloud Firestore API is disabled for the project, or the default database
/// has not been created — before the code-specific switch, so the error panel
/// can tell the user what to fix instead of an opaque generic message.
String _firestoreMessage(FirebaseException error) {
  final detail = error.message ?? '';
  final lower = detail.toLowerCase();

  final apiNotEnabled = lower.contains('has not been used in project') ||
      lower.contains('is disabled');
  final databaseMissing =
      lower.contains('does not exist') && lower.contains('database');
  if (apiNotEnabled || databaseMissing) {
    return 'Firestore is not set up in the Firebase console. Enable Cloud '
        'Firestore and create the database for this project, then retry.\n'
        '($detail)';
  }

  return switch (error.code) {
    'permission-denied' => 'You do not have permission to access this data.',
    'unavailable' => 'Firestore is temporarily unavailable. Try again.',
    'not-found' => 'The requested document was not found.',
    _ => 'Firestore error (${error.code})${detail.isEmpty ? '' : ': $detail'}',
  };
}

/// Comparison operator for a [FirestoreFilter].
enum FirestoreQueryOperator {
  equalTo,
  notEqualTo,
  lessThan,
  lessThanOrEqualTo,
  greaterThan,
  greaterThanOrEqualTo,
  arrayContains,
  arrayContainsAny,
  whereIn,
  whereNotIn,
}

/// Immutable filter for a Firestore query.
///
/// Value objects keep repositories free of `cloud_firestore` imports; the
/// service maps these to SDK `where` clauses internally.
class FirestoreFilter {
  const FirestoreFilter(this.field, this.operator, this.value);

  /// Document field name.
  final String field;

  /// Comparison operator.
  final FirestoreQueryOperator operator;

  /// Comparison value (String, num, bool, DateTime, or List for `*Any`/`*In`).
  final Object? value;
}

/// Sort directive for a Firestore query.
class FirestoreOrderBy {
  const FirestoreOrderBy(this.field, {this.descending = false});

  /// Document field name to sort by.
  final String field;

  /// `true` for descending order.
  final bool descending;
}

/// Typed handle for a Firestore collection path.
///
/// Pairs a collection [path] with a [converter] that maps between Firestore
/// document maps and a domain model [T]. Repositories use this instead of raw
/// [CollectionReference]s — swapping the backing store is a single-file
/// change (ADR-15).
///
/// Does **not** create the collection; documents are only touched when a
/// method is called.
class FirestoreCollection<T> {
  FirestoreCollection(this._firestore, this.path, this.converter);

  final FirebaseFirestore _firestore;

  /// Collection path, e.g. `users/{uid}/scans`.
  final String path;

  /// Maps between Firestore maps and the domain model.
  final FirestoreConverter<T> converter;

  /// Reads the document with [id], returning `null` when absent.
  Future<Result<T?>> get(String id) async {
    try {
      final snapshot = await _firestore.doc('$path/$id').get();
      if (!snapshot.exists) return const Success(null);
      return Success(converter.fromMap(snapshot.data()!, documentId: id));
    } on FirebaseException catch (error) {
      return Failure(FirestoreFailure(_message(error)));
    } catch (error) {
      return Failure(FirestoreFailure('Firestore read failed: $error'));
    }
  }

  /// Creates or overwrites the document with [id].
  Future<Result<void>> set(String id, T model) async {
    try {
      await _firestore.doc('$path/$id').set(converter.toMap(model));
      return const Success(null);
    } on FirebaseException catch (error) {
      return Failure(FirestoreFailure(_message(error)));
    } catch (error) {
      return Failure(FirestoreFailure('Firestore write failed: $error'));
    }
  }

  /// Adds a new document with an auto-generated ID, returning the new ID.
  Future<Result<String>> add(T model) async {
    try {
      final ref = await _firestore.collection(path).add(converter.toMap(model));
      return Success(ref.id);
    } on FirebaseException catch (error) {
      return Failure(FirestoreFailure(_message(error)));
    } catch (error) {
      return Failure(FirestoreFailure('Firestore write failed: $error'));
    }
  }

  /// Deletes the document with [id]. No-op when absent.
  Future<Result<void>> delete(String id) async {
    try {
      await _firestore.doc('$path/$id').delete();
      return const Success(null);
    } on FirebaseException catch (error) {
      return Failure(FirestoreFailure(_message(error)));
    } catch (error) {
      return Failure(FirestoreFailure('Firestore delete failed: $error'));
    }
  }

  /// Reads all documents matching [filters], optionally [orderedBy] and
  /// capped at [limit]. Mapped via [converter].
  Future<Result<List<T>>> list({
    List<FirestoreFilter> filters = const [],
    List<FirestoreOrderBy> orderedBy = const [],
    int? limit,
  }) async {
    try {
      Query<Map<String, dynamic>> query = _firestore.collection(path);
      for (final filter in filters) {
        query = _applyFilter(query, filter);
      }
      for (final order in orderedBy) {
        query = order.descending
            ? query.orderBy(order.field, descending: true)
            : query.orderBy(order.field);
      }
      if (limit != null) {
        query = query.limit(limit);
      }

      final snapshot = await query.get();
      final items = snapshot.docs.map((doc) {
        return converter.fromMap(doc.data(), documentId: doc.id);
      }).toList();
      return Success(items);
    } on FirebaseException catch (error) {
      return Failure(FirestoreFailure(_message(error)));
    } catch (error) {
      return Failure(FirestoreFailure('Firestore read failed: $error'));
    }
  }

  Query<Map<String, dynamic>> _applyFilter(
    Query<Map<String, dynamic>> query,
    FirestoreFilter filter,
  ) {
    return switch (filter.operator) {
      FirestoreQueryOperator.equalTo =>
        query.where(filter.field, isEqualTo: filter.value),
      FirestoreQueryOperator.notEqualTo =>
        query.where(filter.field, isNotEqualTo: filter.value),
      FirestoreQueryOperator.lessThan =>
        query.where(filter.field, isLessThan: filter.value),
      FirestoreQueryOperator.lessThanOrEqualTo =>
        query.where(filter.field, isLessThanOrEqualTo: filter.value),
      FirestoreQueryOperator.greaterThan =>
        query.where(filter.field, isGreaterThan: filter.value),
      FirestoreQueryOperator.greaterThanOrEqualTo =>
        query.where(filter.field, isGreaterThanOrEqualTo: filter.value),
      FirestoreQueryOperator.arrayContains =>
        query.where(filter.field, arrayContains: filter.value),
      FirestoreQueryOperator.arrayContainsAny =>
        query.where(filter.field, arrayContainsAny: filter.value as List),
      FirestoreQueryOperator.whereIn =>
        query.where(filter.field, whereIn: filter.value as List),
      FirestoreQueryOperator.whereNotIn =>
        query.where(filter.field, whereNotIn: filter.value as List),
    };
  }

  String _message(FirebaseException error) => _firestoreMessage(error);
}