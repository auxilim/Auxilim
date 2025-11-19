import 'dart:convert';
import 'dart:io';
import 'package:path/path.dart' as p;

class NodeConfigManager {
  static String _jsonPath = p.join("..", "data", "node_config.json");
  static Map<String, dynamic> _data = {};

  /// Charge le fichier JSON (appelé automatiquement si nécessaire)
  static Future<void> _load() async {
    final file = File(_jsonPath);
    if (!await file.exists()) {
      throw Exception("Config file not found at $_jsonPath");
    }

    final content = await file.readAsString();
    _data = jsonDecode(content);
  }

  /// Sauvegarde dans le fichier JSON
  static Future<void> _save() async {
    final file = File(_jsonPath);
    final encoder = const JsonEncoder.withIndent('  ');
    await file.writeAsString(encoder.convert(_data));
  }

  /// Récupère une valeur dans node_config
  static Future<String> getConfigValue(String key) async {
    if (_data.isEmpty) await _load();
    final value = _data["node_config"]?[key];

    if (value == false) return "false";
    return value.toString();
  }

  /// Modifie une valeur et sauvegarde le fichier
  static Future<void> setConfigValue(String key, dynamic value) async {
    if (_data.isEmpty) await _load();

    if (!_data.containsKey("node_config")) {
      _data["node_config"] = {};
    }

    _data["node_config"][key] = value;

    await _save();
  }
}
