import 'package:flutter_test/flutter_test.dart';
import 'package:rompin_forest_explorer/services/account_scope.dart';

void main() {
  test('an activity cannot switch owners after an asynchronous operation', () {
    String? activeUser = 'participant-a';
    final scope = AccountScope(() => activeUser);
    expect(scope.userId, 'participant-a');
    activeUser = 'participant-b';
    expect(() => scope.userId, throwsStateError);
  });
  test('sign-out invalidates in-flight work', () {
    String? activeUser = 'participant-a';
    final scope = AccountScope(() => activeUser);
    activeUser = null;
    expect(() => scope.userId, throwsStateError);
  });
  test(
    'a repository created without an account cannot adopt a later login',
    () {
      String? activeUser;
      final scope = AccountScope(() => activeUser);
      activeUser = 'participant-a';
      expect(() => scope.userId, throwsStateError);
      expect(AccountScope(() => activeUser).userId, 'participant-a');
    },
  );
}
