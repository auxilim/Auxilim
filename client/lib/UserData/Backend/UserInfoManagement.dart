import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;

class UserInfoManagement {
  static String _jsonPath = p.join("..", "data", "user_info.json");
  static late Map<String, dynamic> _userInfoData;

  // --- Lecture du JSON ---
  static Future<void> init() async {
    try {
      final file = File(_jsonPath);
      final content = await file.readAsString();
      _userInfoData = jsonDecode(content);
    } catch (e) {
      if (kDebugMode) {
        print("Error loading user_info.json: $e");
      }
      _userInfoData = {};
    }
  }

  // --- Sauvegarde dans le fichier ---
  static Future<void> saveToFile() async {
    try {
      final file = File(_jsonPath);

      // Crée le fichier si nécessaire
      if (!await file.exists()) {
        await file.create(recursive: true);
      }

      final jsonStr = const JsonEncoder.withIndent('  ').convert(_userInfoData);
      await file.writeAsString(jsonStr);

      if (kDebugMode) {
        print("UserInfo saved to $_jsonPath");
      }
    } catch (e) {
      if (kDebugMode) {
        print("Error writing user_info.json: $e");
      }
    }
  }

  // --- Accès aux éléments de base ---
  static String get id =>
      _userInfoData['user_info']?['id']?.toString() ?? '';
  static String get name =>
      _userInfoData['user_info']?['name']?.toString() ?? '';
  static String get lastname =>
      _userInfoData['user_info']?['lastname']?.toString() ?? '';
  static String get mail =>
      _userInfoData['user_info']?['mail']?.toString() ?? '';
  static String get phoneNumber =>
      _userInfoData['user_info']?['phone_number']?.toString() ?? '';
  static String get city =>
      _userInfoData['user_info']?['city']?.toString() ?? '';
  static String get country =>
      _userInfoData['user_info']?['country']?.toString() ?? '';
  static String get role =>
      _userInfoData['user_info']?['role']?.toString() ?? '';
  static String get status =>
      _userInfoData['user_info']?['status']?.toString() ?? '';
  static String get clientLogSendDate =>
      _userInfoData['user_info']?['client_log_send_date']?.toString() ?? '';

  // --- Modifier un élément ---
  static void setElement(String key, dynamic value) {
    if (_userInfoData['user_info'] != null) {
      _userInfoData['user_info'][key] = value;
      saveToFile(); // 🔥
    }
  }

  // --- Search Profiles ---
  static Map<String, dynamic> get searchProfiles {
    final raw = _userInfoData['user_info']?['search_profile'];

    if (raw == null) return {};

    // On génère une nouvelle map avec l'id ajouté dans chaque profil
    final Map<String, dynamic> result = {};

    raw.forEach((key, value) {
      // value est un Map<String, dynamic> (un profil)
      final profile = Map<String, dynamic>.from(value);
      profile['id'] = key; // On ajoute l'id ici

      result[key] = profile;
    });

    return result;
  }

  static Map<String, dynamic>? getSearchProfileById(String id) {
    return searchProfiles[id];
  }

  static Map<String, dynamic> createSearchProfile(Map<String, dynamic> profileData) {
    final profiles = _userInfoData['user_info']?['search_profile'] ?? {};

    final existingIds = profiles.keys
        .map((key) => int.tryParse(key) ?? 0)
        .toList();

    final nextId =
    (existingIds.isEmpty ? 1 : (existingIds.reduce((a, b) => a > b ? a : b) + 1));

    final idString = nextId.toString();

    final newProfile = {
      ...profileData,
      "id": idString,
    };

    _userInfoData['user_info']['search_profile'] ??= {};
    _userInfoData['user_info']['search_profile'][idString] = newProfile;

    saveToFile(); // 🔥

    return newProfile;
  }

  static void deleteSearchProfile(String id) {
    final profiles = _userInfoData['user_info']?['search_profile'];

    if (profiles == null) return;

    if (profiles.containsKey(id)) {

      profiles.remove(id);
      saveToFile(); // 🔥 Sauvegarde dans le JSON
    }
  }

  static bool checkSearchProfileConformity(Map<String, dynamic> searchProfile) {
    if (searchProfile["title"] == "") return false;
    if (searchProfile["location"] == "") return false;
    if (searchProfile["resume_path"] == "none") return false;
    return true;
  }

  static void updateSearchProfile(String id, Map<String, dynamic> newProfile) {
    if (_userInfoData['user_info']?['search_profile'] != null) {
      _userInfoData['user_info']['search_profile'][id] = newProfile;
      saveToFile(); // 🔥
    }
  }

  // --- Job Board Identification ---
  static Map<String, dynamic> get jobBoardIdentification =>
      _userInfoData['user_info']?['job_board_identification'] ?? {};

  static Map<String, dynamic>? getJobBoard(String board) {
    return jobBoardIdentification[board] ?? {};
  }

  static void addJobBoard(String board, String login, String password) {
    // S'assurer que la structure existe
    if (_userInfoData['user_info'] == null) {
      _userInfoData['user_info'] = {};
    }
    if (_userInfoData['user_info']['job_board_identification'] == null) {
      _userInfoData['user_info']['job_board_identification'] = {};
    }

    // Création de l'entrée
    final Map<String, dynamic> data = {
      "login": login,
      "password": password,
      "otp": "none",
      "status": "O",
    };

    // Ajout
    _userInfoData['user_info']['job_board_identification'][board] = data;

    // Sauvegarde dans le fichier
    saveToFile(); // 🔥 identique à la méthode update
  }

  static void updateJobBoard(String board, Map<String, dynamic> newData) {
    if (_userInfoData['user_info']?['job_board_identification'] != null) {
      _userInfoData['user_info']['job_board_identification'][board] = newData;
      saveToFile(); // 🔥
    }
  }

  // --- Accès aux identifiants des Job Boards ---
  static String? getJobBoardLogin(String board) {
    final boardData = _userInfoData['user_info']?['job_board_identification']?[board];
    return boardData != null ? boardData['login'] as String? : null;
  }

  static String? getJobBoardPassword(String board) {
    final boardData = _userInfoData['user_info']?['job_board_identification']?[board];
    return boardData != null ? boardData['password'] as String? : null;
  }

  static String? getJobBoardOtp(String board) {
    final boardData = _userInfoData['user_info']?['job_board_identification']?[board];
    return boardData != null ? boardData['otp'] as String? : null;
  }

  static String? getJobBoardStatus(String board) {
    final boardData = _userInfoData['user_info']?['job_board_identification']?[board];
    return boardData != null ? boardData['status'] as String? : null;
  }

  // --- Scheduled Task ---
  static Map<String, dynamic>? get scheduledTask {
    return _userInfoData['user_info']?['scheduled_task'];
  }

  static void updateScheduledTask(Map<String, dynamic> newTask) {
    if (_userInfoData['user_info']?['scheduled_task'] != null) {
      _userInfoData['user_info']['scheduled_task'] = newTask;
      saveToFile();
    }
  }

  // --- Méthode utilitaire ---
  static Map<String, dynamic> getNestedElement(
      List<String> keys, Map<String, dynamic> source) {
    Map<String, dynamic> current = source;
    for (var key in keys) {
      current = (current[key] ?? {}) as Map<String, dynamic>;
    }
    return current;
  }
}
