import 'dart:io';
import 'dart:convert';
import 'package:path/path.dart' as p;

class ApplianceQuestionJson {
  static String questionJsonPath = p.join("..", "data", "questions.json");
  static Map<String, dynamic>? jsonData; // nullable → indique si le JSON est chargé

  /// Initialise le JSON depuis le fichier.
  /// Ne crash pas si le fichier n'existe pas.
  static Future<void> init() async {
    try {
      jsonData = await loadJsonFromFileSystem();
    } catch (e) {
      // JSON non dispo → on garde jsonData = null
      jsonData = null;
    }
  }

  /// Charge le JSON depuis le disque. Si le fichier n'existe pas, renvoie un JSON vide
  static Future<Map<String, dynamic>> loadJsonFromFileSystem() async {
    final file = File(questionJsonPath);

    if (!await file.exists()) {
      // Création d’un JSON minimal si absent
      final defaultData = {
        "questions": {},
      };

      await file.create(recursive: true);
      await file.writeAsString(const JsonEncoder.withIndent("  ").convert(defaultData));

      return defaultData;
    }

    try {
      final content = await file.readAsString();
      return jsonDecode(content);
    } catch (_) {
      // Si le fichier est corrompu → on repart sur un JSON vierge
      final empty = {"questions": {}};
      await file.writeAsString(const JsonEncoder.withIndent("  ").convert(empty));
      return empty;
    }
  }

  /// Sauvegarde du JSON, ne plante pas si jsonData == null
  static Future<void> saveJsonToFile() async {
    if (jsonData == null) return;

    final file = File(questionJsonPath);
    final encodedJson = const JsonEncoder.withIndent('  ').convert(jsonData);
    await file.writeAsString(encodedJson);
  }

  /// Renvoie toutes les questions non répondues
  /// Si jsonData n'est pas prêt → renvoie une liste vide
  static List<Map<String, dynamic>> getAllUnAnsweredQuestions() {
    if (jsonData == null) return [];

    final questions = jsonData!['questions'];
    if (questions is! Map) return [];

    return questions.entries
        .where((entry) => entry.value["user_answer"] == "none")
        .map((entry) => {
      "id": entry.key,
      "text": entry.value["text"],
      "type": entry.value["type"],
      "answer_proposition": entry.value["answer_proposition"],
      "user_answer": entry.value["user_answer"],
    })
        .toList();
  }

  static List parseApplianceQuestionPropositions(Map<String, dynamic> applianceQuestion) {
    if (!applianceQuestion.containsKey("answer_proposition")) {
      return [];
    }

    final prop = applianceQuestion["answer_proposition"];

    if (prop is String) {
      return prop.split(";");
    }

    return [];
  }

  /// Mise à jour d'une réponse utilisateur.
  /// En cas d'erreur → ne fait rien.
  static Future<void> updateUserAnswer(
      Map<String, dynamic> question, String newAnswer) async {
    if (jsonData == null) return;

    final questionId = question["id"];
    if (questionId == null) return;

    final questions = jsonData!["questions"];
    if (questions is! Map || !questions.containsKey(questionId)) return;

    jsonData!["questions"][questionId]["user_answer"] = newAnswer;

    await saveJsonToFile();
  }
}
