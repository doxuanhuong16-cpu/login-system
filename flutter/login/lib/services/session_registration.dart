import 'package:shared_preferences/shared_preferences.dart';

class SessionRegistration {
  static const _sessionEmailsKey = 'registered_emails_in_session';

  static final Set<String> _registeredEmailsInSession = <String>{};
  static bool _externalAuthOpening = false;
  static bool _restored = false;

  static String normalizeEmail(String email) {
    return email.trim().toLowerCase();
  }

  static Future<void> restore() async {
    if (_restored) {
      return;
    }

    final prefs = await SharedPreferences.getInstance();
    _registeredEmailsInSession
      ..clear()
      ..addAll(prefs.getStringList(_sessionEmailsKey) ?? const <String>[]);
    _restored = true;
  }

  static Future<void> registerEmail(String email) async {
    await restore();
    final normalizedEmail = normalizeEmail(email);
    if (normalizedEmail.isNotEmpty) {
      _registeredEmailsInSession.add(normalizedEmail);
      await _save();
    }
  }

  static bool isRegistered(String email) {
    return _registeredEmailsInSession.contains(normalizeEmail(email));
  }

  static bool get hasRegisteredEmail {
    return _registeredEmailsInSession.isNotEmpty;
  }

  static void clear() {
    _registeredEmailsInSession.clear();
    _restored = true;
    SharedPreferences.getInstance().then(
      (prefs) => prefs.remove(_sessionEmailsKey),
    );
  }

  static Future<void> _save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(
      _sessionEmailsKey,
      _registeredEmailsInSession.toList(growable: false),
    );
  }

  static void beginExternalAuth() {
    _externalAuthOpening = true;
  }

  static void cancelExternalAuth() {
    _externalAuthOpening = false;
  }

  static void completeExternalAuth() {
    _externalAuthOpening = false;
  }

  static bool get isExternalAuthOpening {
    return _externalAuthOpening;
  }
}
