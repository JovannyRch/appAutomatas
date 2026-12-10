import 'package:shared_preferences/shared_preferences.dart';

/// The most recently converted regular expressions, newest first, kept on
/// the device between sessions.
class RegexHistory {
  RegexHistory._(this._prefs);

  static const _key = 'regex_history';
  static const maxEntries = 10;

  final SharedPreferences _prefs;

  static Future<RegexHistory> load() async =>
      RegexHistory._(await SharedPreferences.getInstance());

  List<String> get entries => _prefs.getStringList(_key) ?? const [];

  /// Moves [expresion] to the front (no duplicates) and trims the list.
  Future<void> add(String expresion) => _prefs.setStringList(
        _key,
        [expresion, ...entries.where((e) => e != expresion)]
            .take(maxEntries)
            .toList(),
      );

  Future<void> remove(String expresion) => _prefs.setStringList(
      _key, entries.where((e) => e != expresion).toList());

  Future<void> clear() => _prefs.remove(_key);
}
