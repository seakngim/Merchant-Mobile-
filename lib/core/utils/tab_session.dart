import 'tab_session_stub.dart' if (dart.library.js_interop) 'tab_session_web.dart' as impl;

/// Per-tab session storage (browser sessionStorage on web): survives a page
/// reload, cleared when the tab or browser closes. In memory on mobile.
/// Only flags are stored here — never an email, phone, password or code.
abstract final class TabSession {
  static String? get(String key) => impl.read(key);
  static void set(String key, String value) => impl.write(key, value);
  static void remove(String key) => impl.delete(key);
}
