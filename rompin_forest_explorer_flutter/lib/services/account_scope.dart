/// Keeps an in-flight activity attached to the account that started it.
class AccountScope {
  AccountScope(this._currentUserId) : _ownerId = _currentUserId();
  final String? Function() _currentUserId;
  final String? _ownerId;

  String get userId {
    final owner = _ownerId;
    if (owner == null || _currentUserId() != owner) {
      throw StateError(
        'Sesi akaun telah berubah. Buka semula aktiviti selepas log masuk.',
      );
    }
    return owner;
  }
}
