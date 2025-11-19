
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

  static List<Map<String, dynamic>> getAllQuestions() {
    final questions = jsonData['questions'] as Map<String, dynamic>;

    return questions.entries.map((entry) {
      return {
        "id": entry.key,
        "text": entry.value["text"],
        "type": entry.value["type"],
        "answer_proposition": entry.value["answer_proposition"],
        "user_answer": entry.value["user_answer"],
      };
    }).toList();
  }

  static List parseApplianceQuestionPropositions(Map<String, dynamic> applianceQuestion) {
    return applianceQuestion["answer_proposition"].split(";");
  }

  static int countQuestions() {
    if (!jsonData.containsKey('questions')) return 0;
    final questions = jsonData['questions'] as Map<String, dynamic>;
    return questions.length;
  }

}