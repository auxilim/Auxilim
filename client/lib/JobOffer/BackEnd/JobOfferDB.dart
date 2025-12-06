import 'dart:io';
import 'package:sqlite3/sqlite3.dart';
import 'package:path/path.dart' as p;

class JobOfferDB {
  static Database? _db;  // peut être null si init échoue
  static bool _isInitialized = false;

  static void init() {
    try {
      final dbPath = p.join("..", "data", "job_offers.db");

      // Vérifie / crée le dossier
      final dir = Directory(p.dirname(dbPath));
      if (!dir.existsSync()) {
        dir.createSync(recursive: true);
      }

      // Vérifie l'existence du fichier, sinon on le crée
      final file = File(dbPath);
      if (!file.existsSync()) {
        file.createSync(recursive: true);
      }

      _db = sqlite3.open(dbPath);
      _createTable();
      _isInitialized = true;
    } catch (e) {
      print("❌ Impossible d'initialiser JobOfferDB : $e");
      _isInitialized = false;
      _db = null;
    }
  }

  static bool get isReady => _isInitialized && _db != null;

  static void _createTable() {
    if (!isReady) return;

    try {
      _db!.execute('''
        CREATE TABLE IF NOT EXISTS job_offer (
          id TEXT PRIMARY KEY,
          title TEXT,
          location TEXT,
          description TEXT,
          company TEXT,
          job_board TEXT,
          status TEXT,
          contract TEXT,
          missing_question TEXT,
          search_profile_id TEXT
        )
      ''');
    } catch (e) {
      print("❌ Erreur lors de la création de la table job_offer : $e");
    }
  }

  static Map<String, dynamic>? _safeRowToMap(Row row) {
    try {
      return {
        'id': row['id'],
        'title': row['title'],
        'location': row['location'],
        'description': row['description'],
        'company': row['company'],
        'job_board': row['job_board'],
        'status': row['status'],
        'contract': row['contract'],
        'missing_question': row['missing_question'],
        'search_profile_id': row['search_profile_id'],
      };
    } catch (_) {
      return null;
    }
  }

  /// Retourne une List<Row> vide si la DB n'est pas prête ou si la requête échoue.
  static List<Row> _safeSelect(String query, [List<Object?> params = const []]) {
    if (!isReady) return <Row>[];

    try {
      final ResultSet rs = _db!.select(query, params);
      return rs.toList(); // convertit ResultSet -> List<Row>
    } catch (e) {
      print("❌ SQL Error: $e");
      return <Row>[];
    }
  }

  // ────────────────────────────────────────────────
  //                 GETTERS SÉCURISÉS
  // ────────────────────────────────────────────────

  static Map<String, dynamic>? getOffer(String offerId) {
    final result = _safeSelect(
      'SELECT * FROM job_offer WHERE id = ?',
      [offerId],
    );

    if (result.isEmpty) return null;

    return _safeRowToMap(result.first);
  }

  static List<Map<String, dynamic>> getAllOffers() {
    final result = _safeSelect('SELECT * FROM job_offer');

    return result
        .map(_safeRowToMap)
        .where((e) => e != null)
        .cast<Map<String, dynamic>>()
        .toList();
  }

  static List<Map<String, dynamic>> getWaitingStatusOffers() {
    final result = _safeSelect(
      'SELECT * FROM job_offer WHERE status = ?',
      ['W'],
    );

    return result
        .map(_safeRowToMap)
        .where((e) => e != null)
        .cast<Map<String, dynamic>>()
        .toList();
  }

  static List<Map<String, dynamic>> getOpenOffers() {
    final result = _safeSelect(
      "SELECT * FROM job_offer WHERE status = 'O'",
    );

    return result
        .map(_safeRowToMap)
        .where((e) => e != null)
        .cast<Map<String, dynamic>>()
        .toList();
  }

  static String? getOfferMissingQuestions(String offerId) {
    final result = _safeSelect(
      'SELECT missing_question FROM job_offer WHERE id = ?',
      [offerId],
    );

    if (result.isEmpty) return null;
    final value = result.first['missing_question'];
    return (value is String && value.isNotEmpty) ? value : null;
  }

  static int _extractCountFromRowOrZero(List<Row> rows) {
    if (rows.isEmpty) return 0;
    final val = rows.first['total'];
    if (val is int) return val;
    if (val is num) return val.toInt();
    return 0;
  }

  static int getTotalOffers() {
    final result = _safeSelect('SELECT COUNT(*) AS total FROM job_offer');
    return _extractCountFromRowOrZero(result);
  }

  static int getTotalOffersByStatusS() {
    final result = _safeSelect(
      'SELECT COUNT(*) AS total FROM job_offer WHERE status = ?',
      ['S'],
    );
    return _extractCountFromRowOrZero(result);
  }

  static List<Map<String, dynamic>> getJobOffersAssociatedWithSearchProfile(String searchProfileId) {
    final result = _safeSelect(
      'SELECT * FROM job_offer WHERE search_profile_id = ?',
      [searchProfileId],
    );

    return result
        .map(_safeRowToMap)
        .where((e) => e != null)
        .cast<Map<String, dynamic>>()
        .toList();
  }

  static List<Map<String, dynamic>> getJobOffersAssociatedWithSearchProfileWithStatusS(String searchProfileId) {
    final result = _safeSelect(
      'SELECT * FROM job_offer WHERE search_profile_id = ? AND status = ?',
      [searchProfileId, 'S'],
    );

    return result
        .map(_safeRowToMap)
        .where((e) => e != null)
        .cast<Map<String, dynamic>>()
        .toList();
  }

  static int getTotalJobOffersAssociatedWithSearchProfile(String searchProfileId) {
    final result = _safeSelect(
      'SELECT COUNT(*) AS total FROM job_offer WHERE search_profile_id = ?',
      [searchProfileId],
    );

    return _extractCountFromRowOrZero(result);
  }

  static int getTotalJobOffersAssociatedWithSearchProfileWithSuccessStatus(String searchProfileId) {
    final result = _safeSelect(
      'SELECT COUNT(*) AS total FROM job_offer WHERE search_profile_id = ? AND status = ?',
      [searchProfileId, "S"],
    );

    return _extractCountFromRowOrZero(result);
  }
}
