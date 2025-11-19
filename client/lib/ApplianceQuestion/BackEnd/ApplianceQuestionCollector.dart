
/*import '../../DeviceManagement/LogManagement.dart';
import '../../ServerCommunication/ApiServerCommunication.dart';
import 'ApplianceQuestion.dart';
import 'ApplianceQuestionJson.dart';

class ApplianceQuestionCollector {

  final ApiServerCommunication _apiServerCommunication = ApiServerCommunication();

  Future<void> startApplianceQuestionCollector() async {
    // This method will collect the appliance question from the server and add them to hive database

    // Initialize the api communication
    _apiServerCommunication.initApiCommunication();

    // Send the request to the server to collect the appliance question
    List applianceQuestionList = await _apiServerCommunication.getUncompletedApplianceQuestion();
    LogManagement.logger.d("Here is the number of appliance question received from the server: ${applianceQuestionList.length}");

    for (ApplianceQuestion applianceQuestion in applianceQuestionList) {
      ApplianceQuestionJson.box.add(applianceQuestion);
    }

  }
}*/