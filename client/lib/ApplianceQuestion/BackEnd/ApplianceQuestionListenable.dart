/*
import 'package:flutter/cupertino.dart';
import '../../UserData/Backend/UserInfoManagement.dart';
import 'ApplianceQuestion.dart';
import 'ApplianceQuestionJson.dart';

class ApplianceQuestionListenable {

  static ValueNotifier<List<ApplianceQuestion>> applianceQuestionListNotifier = ValueNotifier([]);

  static void getApplianceQuestionAssociatedWithUserInfo() {
    // At the end of the method, the var applianceQuestionListNotifier will be cleared
    applianceQuestionListNotifier.value = [];

    var values = ApplianceQuestionJson.box.values.toList();
    final List<ApplianceQuestion> applianceQuestionList = [...applianceQuestionListNotifier.value];
    var waitingApplianceQuestionList = values.where((applianceQuestion) => applianceQuestion.userId == UserInfoManagement.selectedUserId).toList();
    if (waitingApplianceQuestionList.isNotEmpty) {
      for (var element in waitingApplianceQuestionList) {
        applianceQuestionList.add(element);
      }
      applianceQuestionListNotifier.value = applianceQuestionList;
    }
  }
}*/