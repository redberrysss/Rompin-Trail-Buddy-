import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rompin_forest_explorer/services/auth_service.dart';
import 'package:rompin_forest_explorer/viewmodels/auth_viewmodel.dart';

class AccountUser implements User {
  @override
  String get uid => 'fixture-user';
  @override
  String get email => 'fixture@example.test';
  @override
  String get displayName => 'Peserta';
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class Credential implements UserCredential {
  @override
  User get user => AccountUser();
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class MemoryAuth implements AuthService {
  String role = 'student';
  String? registeredRole;
  int signIns = 0, signOuts = 0, registrations = 0;
  Completer<UserCredential>? gate;
  @override
  Future<UserCredential> signIn(String email, String password) {
    signIns++;
    return gate?.future ?? Future.value(Credential());
  }

  @override
  Future<void> signOut() async {
    signOuts++;
  }

  @override
  Future<String?> fetchUserRole(String uid) async => role;
  @override
  Future<User> register(
    String name,
    String email,
    String password,
    String role,
  ) async {
    registrations++;
    registeredRole = role;
    return AccountUser();
  }

  @override
  String normalizeRole(String value) =>
      AuthService.instance.normalizeRole(value);
  @override
  String mapFirebaseError(dynamic error) =>
      AuthService.instance.mapFirebaseError(error);
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  test('sign-in requires role selection before calling the backend', () async {
    final service = MemoryAuth();
    final c = AuthViewModel(initialize: false, authService: service);
    addTearDown(c.dispose);
    await c.signIn('fixture@example.test', 'fixture');
    expect(service.signIns, 0);
    expect(c.authState, AuthState.unauthenticated);
    expect(c.isLoading, isFalse);
  });
  test('role mismatch signs out without rewriting the stored role', () async {
    final service = MemoryAuth()..role = 'facilitator';
    final c = AuthViewModel(initialize: false, authService: service)
      ..selectedRole = 'pelajar';
    addTearDown(c.dispose);
    await c.signIn('fixture@example.test', 'fixture');
    expect(service.signOuts, 1);
    expect(c.authState, AuthState.unauthenticated);
    expect(c.user, isNull);
    expect(service.role, 'facilitator');
  });
  test(
    'duplicate sign-in is rejected and legacy role aliases are preserved',
    () async {
      final service = MemoryAuth()
        ..role = 'teacher'
        ..gate = Completer<UserCredential>();
      final c = AuthViewModel(initialize: false, authService: service)
        ..selectedRole = 'guru';
      addTearDown(c.dispose);
      final first = c.signIn('fixture@example.test', 'fixture');
      await c.signIn('fixture@example.test', 'fixture');
      expect(service.signIns, 1);
      service.gate!.complete(Credential());
      await first;
      expect(c.authState, AuthState.authenticated);
      expect(c.isFasilitator, isTrue);
    },
  );
  test(
    'disposal while sign-in is pending does not notify a disposed model',
    () async {
      final service = MemoryAuth()..gate = Completer<UserCredential>();
      final c = AuthViewModel(initialize: false, authService: service)
        ..selectedRole = 'pelajar';
      final pending = c.signIn('fixture@example.test', 'fixture');
      c.dispose();
      service.gate!.complete(Credential());
      await pending;
    },
  );
  test(
    'a created account remains usable if optional participant setup fails',
    () async {
      final service = MemoryAuth();
      final c = AuthViewModel(initialize: false, authService: service);
      addTearDown(c.dispose);
      await c.register('Peserta', 'fixture@example.test', 'fixture', 'pelajar');
      expect(service.registrations, 1);
      expect(service.registeredRole, 'student');
      expect(c.authState, AuthState.authenticated);
      expect(c.user!.uid, 'fixture-user');
      expect(c.errorMessage, contains('Akaun berjaya'));
    },
  );
  test(
    'authorization errors are actionable without exposing server details',
    () {
      final message = AuthService.instance.mapFirebaseError(
        FirebaseException(
          plugin: 'test',
          code: 'permission-denied',
          message: 'private-server-path',
        ),
      );
      expect(message, contains('Akses ditolak'));
      expect(message, isNot(contains('private-server-path')));
    },
  );
}
