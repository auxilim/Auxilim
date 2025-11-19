import 'package:sqlite3/sqlite3.dart';
import 'package:path/path.dart' as p;

class JobOfferDB {
  static late final Database _db;

  static void init() {
    _db = sqlite3.open(p.join("..", "data", "job_offers.db"));
    _createTable();
  }

  static void _createTable() {
    _db.execute('''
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
  }

  /// Convertit une ligne SQLite en Map<String, dynamic>
  static Map<String, dynamic> _rowToMap(Row row) {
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
  }

  /// Récupère une offre par ID
  static Map<String, dynamic>? getOffer(String offerId) {
    final ResultSet result = _db.select(
      'SELECT * FROM job_offer WHERE id = ?',
      [offerId],
    );

    if (result.isEmpty) return null;

    return _rowToMap(result.first);
  }

  /// Récupère toutes les offres
  static List<Map<String, dynamic>> getAllOffers() {
    final ResultSet result = _db.select('SELECT * FROM job_offer');

    return result.map(_rowToMap).toList();
  }

  /// Récupère les offres avec status = 'W'
  static List<Map<String, dynamic>> getWaitingStatusOffers() {
    final result = _db.select(
      'SELECT * FROM job_offer WHERE status = ?',
      ['W'],
    );

    return result.map(_rowToMap).toList();
  }

  /// Récupère les offres ouvertes (status = 'O')
  static List<Map<String, dynamic>> getOpenOffers() {
    final result = _db.select(
      "SELECT * FROM job_offer WHERE status = 'O'",
    );

    return result.map(_rowToMap).toList();
  }

  /// Récupère les missing_questions pour une offre
  static String? getOfferMissingQuestions(String offerId) {
    final result = _db.select(
      'SELECT missing_question FROM job_offer WHERE id = ?',
      [offerId],
    );

    if (result.isEmpty) return null;

    final value = result.first['missing_question'];
    return value is String && value.isNotEmpty ? value : null;
  }

  /// Retourne le nombre total d'offres
  static int getTotalOffers() {
    final result = _db.select('SELECT COUNT(*) AS total FROM job_offer');
    return result.first['total'] as int;
  }

  /// Retourne le nombre d'offres avec status = 'S'
  static int getTotalOffersByStatusS() {
    final result = _db.select(
      'SELECT COUNT(*) AS total FROM job_offer WHERE status = ?',
      ['S'],
    );
    return result.first['total'] as int;
  }

  /// 1️⃣ Récupère toutes les offres associées à un search_profile_id
  static List<Map<String, dynamic>> getJobOffersAssociatedWithSearchProfile(String searchProfileId) {
    final result = _db.select(
      'SELECT * FROM job_offer WHERE search_profile_id = ?',
      [searchProfileId],
    );
    return result.map(_rowToMap).toList();
  }

  /// 2️⃣ Récupère toutes les offres associées à un search_profile_id ET en status 'S'
  static List<Map<String, dynamic>> getJobOffersAssociatedWithSearchProfileWithStatusS(String searchProfileId) {
    final result = _db.select(
      'SELECT * FROM job_offer WHERE search_profile_id = ? AND status = ?',
      [searchProfileId, 'S'],
    );
    return result.map(_rowToMap).toList();
  }

  /// 3️⃣ Retourne le nombre total d'offres associées à un search_profile_id
  static int getTotalJobOffersAssociatedWithSearchProfile(String searchProfileId) {
    final result = _db.select(
      'SELECT COUNT(*) AS total FROM job_offer WHERE search_profile_id = ?',
      [searchProfileId],
    );
    return result.first['total'] as int;
  }

  /// 3️⃣ Retourne le nombre total d'offres associées à un search_profile_id
  static int getTotalJobOffersAssociatedWithSearchProfileWithSuccessStatus(String searchProfileId) {
    final result = _db.select(
      'SELECT COUNT(*) AS total FROM job_offer WHERE search_profile_id = ? AND status = ?',
      [searchProfileId, "S"],
    );
    return result.first['total'] as int;
  }


}
