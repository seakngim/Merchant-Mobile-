import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/utils/tab_session.dart';

enum AppLanguage { en, km, zh }

extension AppLanguageX on AppLanguage {
  /// Native name shown in the language picker.
  String get label => switch (this) { AppLanguage.en => 'English', AppLanguage.km => 'ខ្មែរ', AppLanguage.zh => '中文' };
  String get english => switch (this) { AppLanguage.en => 'English', AppLanguage.km => 'Khmer', AppLanguage.zh => 'Chinese' };
}

/// Language, appearance and the mock session, saved on the device
/// (shared_preferences → browser localStorage on web) so a page reload keeps
/// you signed in on the same store and tab.
///
/// Only flags are stored — which store is open (merchant ID), the open tab,
/// "device trusted", language, dark mode and a session expiry. Never an
/// email, phone number, password or code; auth fields still open empty.
///
/// · Remember me ON  → signed in on this device for 30 days.
/// · Remember me OFF → signed in until this browser tab closes (a reload
///   keeps you in; next time you're asked to sign in again).
class AppSettings extends ChangeNotifier {
  AppSettings._();
  static final instance = AppSettings._();

  static const rememberFor = Duration(days: 30);
  static const _tabKey = 'ra_merchant_session';

  SharedPreferences? _prefs;
  DateTime? _signedInUntil;

  AppLanguage language = AppLanguage.en;
  bool darkMode = false;
  bool deviceTrusted = false;

  /// Merchant ID of the open store ("M-10482").
  String? accountId;

  /// Tab open when the page was reloaded (0 Home … 4 Profile).
  int lastTab = 0;

  bool get _remembered => _signedInUntil != null && DateTime.now().isBefore(_signedInUntil!);

  /// True → the app opens on the dashboard instead of Sign in.
  bool get sessionValid => accountId != null && (_remembered || TabSession.get(_tabKey) == '1');

  /// Call once in main() before runApp.
  Future<void> load() async {
    try {
      final p = _prefs = await SharedPreferences.getInstance();
      language = AppLanguage.values.firstWhere((l) => l.name == p.getString('language'), orElse: () => AppLanguage.en);
      darkMode = p.getBool('darkMode') ?? false;
      deviceTrusted = p.getBool('deviceTrusted') ?? false;
      accountId = p.getString('accountId');
      lastTab = (p.getInt('lastTab') ?? 0).clamp(0, 4);
      final until = p.getInt('signedInUntil');
      _signedInUntil = until == null ? null : DateTime.fromMillisecondsSinceEpoch(until);
      if (!sessionValid) {
        _signedInUntil = null;
        accountId = null;
        lastTab = 0;
        _save();
      }
    } catch (_) {
      // Storage unavailable (private window etc.) — run with defaults.
    }
  }

  void _save() {
    final p = _prefs;
    if (p == null) return;
    p.setString('language', language.name);
    p.setBool('darkMode', darkMode);
    p.setBool('deviceTrusted', deviceTrusted);
    p.setInt('lastTab', lastTab);
    final a = accountId;
    a == null ? p.remove('accountId') : p.setString('accountId', a);
    final u = _signedInUntil;
    u == null ? p.remove('signedInUntil') : p.setInt('signedInUntil', u.millisecondsSinceEpoch);
  }

  void setLanguage(AppLanguage l) {
    if (l == language) return;
    language = l;
    _save();
    notifyListeners();
  }

  void saveDarkMode(bool v) {
    darkMode = v;
    _save();
  }

  void saveDeviceTrusted() {
    deviceTrusted = true;
    _save();
  }

  void saveTab(int tab) {
    if (lastTab == tab) return;
    lastTab = tab;
    _save();
  }

  /// After a successful sign-in (password, or password + new-device code).
  void startSession({required String accountId, required bool remember}) {
    this.accountId = accountId;
    _signedInUntil = remember ? DateTime.now().add(rememberFor) : null;
    lastTab = 0;
    TabSession.set(_tabKey, '1');
    _save();
  }

  /// Sign out: next open (or reload) goes to Sign in.
  void endSession() {
    accountId = null;
    _signedInUntil = null;
    lastTab = 0;
    TabSession.remove(_tabKey);
    _save();
  }
}
