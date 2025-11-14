
import 'package:hive/hive.dart';
import '../../DeviceManagement/LogManagement.dart';
import 'ApplianceQuestion.dart';

class ApplianceQuestionBox {
  static final ApplianceQuestionBox instance = ApplianceQuestionBox();
  static const String boxName = 'appliance_question_box';
  static var box = Hive.box(boxName);

  static Future<void> init() async {

    // Init the Hive object and define the model associated to it
    Hive.registerAdapter(ApplianceQuestionAdapter());

    // Define the name of the hive file and open it
    box = await Hive.openBox(boxName);

    var values = box.values;
    LogManagement.logger.d("Success of initialisation of ApplianceQuestionBox with ${values.length.toString()} values in it");
  }

  static List defineNonExistingHiveApplianceQuestionFromId(List applianceQuestionInputList) {
    // This method will check a list of appliance question, and see if the id is present in the hive local storage
    var values = ApplianceQuestionBox.box.values.toList();
    List applianceQuestionNotInDatabase = [];
    for (var jobOfferId in applianceQuestionInputList) {
      var jobOfferIdInDatabase = values.where((applianceQuestion) => applianceQuestion.id == jobOfferId).toList();
      if (jobOfferIdInDatabase.isEmpty) {
        applianceQuestionNotInDatabase.add(jobOfferId);
      }
    }
    return applianceQuestionNotInDatabase;
  }

  static bool checkApplianceQuestionDuplicity(ApplianceQuestion applianceQuestionInput) {
    // This method will check if the appliance question given as parameter always exists in the database
    var values = ApplianceQuestionBox.box.values.toList();
    var applianceQuestionIdInDatabase = values.where((applianceQuestion) => applianceQuestion.id == applianceQuestionInput.id).toList();
    if (applianceQuestionIdInDatabase.isEmpty) {
      return false;
    } else {
      return true;
    }
  }

  static List parseApplianceQuestionPropositions(ApplianceQuestion applianceQuestion) {
    return applianceQuestion.answerPropositions.split(";");
  }

}