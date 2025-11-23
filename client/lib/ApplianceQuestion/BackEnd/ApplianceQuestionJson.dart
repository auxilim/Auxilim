
import 'dart:io';

import 'dart:convert';
import 'package:flutter/services.dart' show rootBundle;
import 'package:path/path.dart' as p;

class ApplianceQuestionJson {
  static String question_json_path = p.join("..", "data", "questions.json");
  static late Map<String, dynamic> jsonData;

  static Future<void> init() async {
    jsonData = await loadJsonFromFileSystem();
  }

  static Future<Map<String, dynamic>> loadJsonFromFileSystem() async {
    final file = File(question_json_path);
    final content = await file.readAsString();
    return jsonDecode(content);
  }

  static Future<void> saveJsonToFile() async {
    final file = File(question_json_path);

    // Création du JSON avec indentation (beau et lisible)
    final encodedJson = const JsonEncoder.withIndent('  ').convert(jsonData);

    // Écriture dans le fichier
    await file.writeAsString(encodedJson);
  }

  static List<Map<String, dynamic>> getAllUnAnsweredQuestions() {
    final questions = jsonData['questions'] as Map<String, dynamic>;

    return questions.entries
    // Filtre : on ne garde que ceux où user_answer == "none"
        .where((entry) => entry.value["user_answer"] == "none")
    // Transforme chaque entrée en Map propre
        .map((entry) {
      return {
        "id": entry.key,
        "text": entry.value["text"],
        "type": entry.value["type"],
        "answer_proposition": entry.value["answer_proposition"],
        "user_answer": entry.value["user_answer"],
      };
    })
        .toList();
  }


  static List parseApplianceQuestionPropositions(Map<String, dynamic> applianceQuestion) {
    return applianceQuestion["answer_proposition"].split(";");
  }

  static Future<void> updateUserAnswer(
      Map<String, dynamic> question, String newAnswer) async {
    // Récupère l'id (ex: "q_0")
    final questionId = question["id"];

    if (questionId == null) {
      throw Exception("La question ne contient pas de clé 'id'.");
    }

    // Vérifie que 'questions' existe dans jsonData
    if (!jsonData.containsKey("questions")) {
      throw Exception("Le JSON ne contient pas la clé 'questions'.");
    }

    final questions = jsonData["questions"] as Map<String, dynamic>;

    // Vérifie que la question existe
    if (!questions.containsKey(questionId)) {
      throw Exception("Aucune question trouvée avec l'id : $questionId");
    }

    // Mise à jour du user_answer dans le JSON en mémoire
    jsonData['questions'][questionId]["user_answer"] = newAnswer;

    // Sauvegarde dans le fichier
    await saveJsonToFile();
  }



}