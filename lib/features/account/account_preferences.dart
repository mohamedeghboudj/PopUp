import 'package:shared_preferences/shared_preferences.dart';

import '../../core/connected/rental_api.dart';

const _languages = {'system', 'en', 'ar'};

class AccountPreferences {
  AccountPreferences([SharedPreferencesAsync? store])
    : _store = store ?? SharedPreferencesAsync();
  final SharedPreferencesAsync _store;

  static String _key(String uid) => 'popup.workspace.$uid';

  Future<String> language() async {
    final v = await _store.getString('popup.language');
    return _languages.contains(v) ? v! : 'system';
  }

  Future<void> setLanguage(String code) async {
    if (!_languages.contains(code)) return;
    await _store.setString('popup.language', code);
  }

  Future<Workspace?> last(String uid) async {
    final v = await _store.getString(_key(uid));
    for (final w in Workspace.values) {
      if (w.name == v) return w;
    }
    return null;
  }

  Future<void> remember(String uid, Workspace workspace) =>
      _store.setString(_key(uid), workspace.name);

  Future<void> clear(String uid) => _store.remove(_key(uid));
}
