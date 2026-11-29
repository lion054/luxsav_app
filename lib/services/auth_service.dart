import 'package:luxsav_companion/data/sample_data.dart';

enum SignInMethod { phoneOrEmail, google, apple, passkey }

/// Who signed in, and whether we already knew them.
class AuthAccount {
  const AuthAccount({
    required this.contact,
    required this.returning,
    this.first = '',
    this.last = '',
  });

  /// The phone number or email they signed in with.
  final String contact;

  /// True if they have signed in before, so their name is already known.
  final bool returning;
  final String first;
  final String last;
}

enum CodeResult { ok, wrong, expired, locked }

/// Sign-in. luxsav.com has no traveller accounts yet, so the template uses
/// [MockAuthService]; a real one replaces [AuthService.current] and no screen
/// changes.
abstract class AuthService {
  static AuthService current = MockAuthService();

  /// Whether this phone number or email is a returning traveller.
  Future<AuthAccount> lookup(String identifier);

  /// Sends a one-time code (by SMS or email) and resets any lock-out.
  Future<void> sendCode(String identifier);

  Future<CodeResult> verify(String identifier, String code);

  /// Google, Apple or a passkey.
  Future<AuthAccount> signInWith(SignInMethod method);
}

/// Dummy sign-in from `sample_accounts.json`.
///
/// * A number or email that is listed is a returning traveller; anything else
///   is new.
/// * Any 6 digits verify, except `000000` (wrong) and `111111` (expired).
/// * Three wrong codes in a row lock the code until a new one is sent.
/// * Google signs in the returning sample traveller; Apple signs in someone
///   new (with a private-relay address); a passkey is the returning traveller.
class MockAuthService implements AuthService {
  static const maxAttempts = 3;

  final _wrongTries = <String, int>{};

  /// Lower-cases an email; keeps only digits and a leading + on a number.
  static String normalize(String identifier) {
    final t = identifier.trim();
    if (t.contains('@')) return t.toLowerCase();
    final digits = t.replaceAll(RegExp(r'[^0-9]'), '');
    return t.startsWith('+') ? '+$digits' : digits;
  }

  Map<String, dynamic>? _find(String identifier) {
    final id = normalize(identifier);
    for (final a in SampleData.accounts) {
      final phone = normalize(a['phone'] as String? ?? '');
      final national = phone.startsWith('+') ? phone.substring(1) : phone;
      if (normalize(a['email'] as String? ?? '') == id ||
          phone == id ||
          national == id ||
          // A local number without the country code (0770000000).
          (id.startsWith('0') && national.endsWith(id.substring(1)))) {
        return a;
      }
    }
    return null;
  }

  AuthAccount _account(String contact, Map<String, dynamic>? a) => AuthAccount(
    contact: contact,
    returning: a != null,
    first: a?['first'] as String? ?? '',
    last: a?['last'] as String? ?? '',
  );

  @override
  Future<AuthAccount> lookup(String identifier) async =>
      _account(identifier.trim(), _find(identifier));

  @override
  Future<void> sendCode(String identifier) async =>
      _wrongTries.remove(normalize(identifier));

  @override
  Future<CodeResult> verify(String identifier, String code) async {
    final id = normalize(identifier);
    if ((_wrongTries[id] ?? 0) >= maxAttempts) return CodeResult.locked;
    if (code == SampleData.expiredCode) return CodeResult.expired;
    if (code == SampleData.wrongCode || code.length != 6) {
      final n = (_wrongTries[id] ?? 0) + 1;
      _wrongTries[id] = n;
      return n >= maxAttempts ? CodeResult.locked : CodeResult.wrong;
    }
    _wrongTries.remove(id);
    return CodeResult.ok;
  }

  @override
  Future<AuthAccount> signInWith(SignInMethod method) async {
    final amanda = SampleData.accounts.first;
    return switch (method) {
      SignInMethod.apple => const AuthAccount(
        contact: 'relay.4f2k9@privaterelay.appleid.com',
        returning: false,
      ),
      SignInMethod.google ||
      SignInMethod.passkey => _account(amanda['email'] as String, amanda),
      SignInMethod.phoneOrEmail => throw ArgumentError('use lookup and verify'),
    };
  }
}
