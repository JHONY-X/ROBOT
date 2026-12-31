import 'package:shared_preferences/shared_preferences.dart';

import '../../core/network/auth_storage.dart';

/// Keeps the app's demo saved list on the device for the signed-in employer.
/// The website currently keeps this list in browser localStorage.
class SavedTalentStore {
  final AuthStorage _authStorage = AuthStorage();

  Future<String> _key() async {
    final account = (await _authStorage.accountIdentifier ?? 'anonymous')
        .trim()
        .toLowerCase();
    return 'rohobot:employer:saved-candidates:$account';
  }

  Future<Set<String>> getIds() async {
    final preferences = await SharedPreferences.getInstance();
    return (preferences.getStringList(await _key()) ?? const <String>[])
        .toSet();
  }

  Future<bool> toggle(String id) async {
    final preferences = await SharedPreferences.getInstance();
    final key = await _key();
    final ids = (preferences.getStringList(key) ?? const <String>[]).toSet();
    final isSaved = !ids.remove(id);
    if (isSaved) ids.add(id);
    await preferences.setStringList(key, ids.toList());
    return isSaved;
  }
}
