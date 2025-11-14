
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:auxilim_client/ServerCommunication/ApiServerCommunication.dart';

import '../../ApplianceQuestion/BackEnd/ApplianceQuestionCollector.dart';
import '../../ApplianceQuestion/BackEnd/ApplianceQuestionListenable.dart';
import '../../Connexion/BackEnd/AuthenticationModule.dart';
import '../../DeviceManagement/FileManagement.dart';
import '../../DeviceManagement/LogManagement.dart';
import 'package:path/path.dart' as p;
import 'package:package_info_plus/package_info_plus.dart';
import '../../JobOffer/BackEnd/JobOfferSynchronisation.dart';
import 'SearchProfileListenable.dart';


class UserInfoManagement {

  // Variables in the user info config file
  static late int? userId;
  static int selectedUserId = 0;
  static late String userName;
  static late String userLastName;
  static late String userMail;
  static late String userPhoneNumber;
  static late String userCity;
  static late String indeedIdentification;
  static late String linkedinIdentification;
  static late String lastLogUploadTime;
  static late String role;
  static late String relatedUserId;
  static late bool mobileDataUse;
  static late String associatedNodeId = "0";
  static bool scheduledTask = true;
  static const String _userInfoJsonFileName = "user_info.json";
  static String jobOfferSynchronization = "0";
  static String searchProfileSynchronization = "0";
  static List<int> jobOfferSynchronizedUserList = [];
  static String auxilimClientVersion = "0";
  static String auxilimNodeExecution = "none";

  static Future<void> init() async {
    // This method will check if the user id is present in the json file
    // If the user id is not present, a request will be sent to the server
    if (await readUserInfoJson()) {
      indeedIdentification = await AuthenticationModule.indeedIdentification();
      LogManagement.logger.d("UserInfoManagement.init: Indeed identification success: " + indeedIdentification);

      // Synchronize the log
      LogManagement logManagement = LogManagement();
      await logManagement.serverLogSynchronisation();

      // Synchronize the user data
      final JobOfferSynchronisation _jobOfferSynchronisation = JobOfferSynchronisation();
      _jobOfferSynchronisation.synchronizeJobOffersWithServer();

      final ApplianceQuestionCollector _applianceQuestionCollector = ApplianceQuestionCollector();
      _applianceQuestionCollector.startApplianceQuestionCollector();
      ApplianceQuestionListenable.getApplianceQuestionAssociatedWithUserInfo();

      // Check for the node associated with the user
      await UserInfoManagement.checkAssociatedNode();
    }
  }

  static Future<void> parseJsonUserInfo(String jsonData) async {
    // Since the file might not be present, checking if there. If not create it.
    try {
      // Decode the json and assign the user info values
      Map<String, dynamic> data = await json.decode(jsonData);
      userId = data['id'];
      userName = data['userName'];
      userLastName = data['userLastName'];
      userMail = data['userMail'];
      userPhoneNumber = data['userPhoneNumber'];
      userCity = data['userCity'];
      role = data['userRole'];
      relatedUserId = data['relatedUserId'];
      if (data['lastLogUploadTime'] != null) {
        lastLogUploadTime = data['lastLogUploadTime'];
      } else {
        lastLogUploadTime = "0";
      }

      // Define the version
      PackageInfo packageInfo = await PackageInfo.fromPlatform();
      auxilimClientVersion = packageInfo.version.toString();

      if (data['mobileDataUse'] == "true") {
        mobileDataUse = true;
      } else {
        mobileDataUse = false;
      }

      // Write the change to the file
      await writeUserInfoToJsonFile();

    } on Exception {
      // If the json is corrupted, it will be destroyed and a new one will be created
      LogManagement.logger.e("The json file is corrupted and will be deleted.");
      File file = File(p.join(await FileManagement.getWorkingPath(), _userInfoJsonFileName));
      file.deleteSync();
    }

    // The init method will be started again to load the UserInfo values into memory
    await init();
    LogManagement.logger.d("End of parsing the user Info from json file.");
  }

  static List getUserNameRelatedFromJson() {
    // This method will retrieve the user info id, and the name and last name associated
    // The name and last name will be separate with a space, and this separated by a semi colon with the user info id
    final userRelatedDataList = json.decode(relatedUserId);
    List userRelatedList = [];

    for (var userRelated in userRelatedDataList) {
      Map<String, dynamic> userRelatedMap = Map<String, dynamic>.from(userRelated);
      try {
        userRelatedList.add(userRelatedMap["name"] + " " + userRelatedMap["lastName"] + ";" + userRelatedMap["userInfoId"]);
      } on Exception catch (e) {
        LogManagement.logger.e("There has been an error when parsing a user info related: " + e.toString());
      }
    }

    return userRelatedList;
  }

  static void setSelectedUserInfoRelated(String userName) {
    // This method will set the new select user info
    // The userName is the name and the last name of the user
    final userRelatedDataList = json.decode(relatedUserId);

    for (var userRelated in userRelatedDataList) {
      Map<String, dynamic> userRelatedMap = Map<String, dynamic>.from(userRelated);
      try {
        if ((userRelatedMap["name"] + " " + userRelatedMap["lastName"]) == userName) {
          selectedUserId = int.parse(userRelatedMap["userInfoId"]);
        };
      } on Exception catch (e) {
        LogManagement.logger.e("There has been an error when set the selected user info: " + e.toString());
      }
    }
  }

  static List getUserInfoRelatedFromJson()  {
    // Since the related user info id are stored as json, this method will read the json file and return them as a list
    final userRelatedDataList = json.decode(relatedUserId);
    List userRelatedList = [];

    for (var userRelated in userRelatedDataList) {
      Map<String, dynamic> userRelatedMap = Map<String, dynamic>.from(userRelated);
      try {
        userRelatedList.add(userRelatedMap["userInfoId"]);
      } on Exception catch (e) {
        LogManagement.logger.e("There has been an error when parsing a user info related: " + e.toString());
      }
    }
    return userRelatedList;
  }

  static Future<bool> readUserInfoJson() async {
    try {
      // Checking first that the json file is present
      final path = p.join(await FileManagement.getWorkingPath(), _userInfoJsonFileName);
      if (!FileManagement.checkFileLocation(path)) {
        LogManagement.logger.d("Fail to find the user info local json file. ");
        return false;
      }

      // Reading the file
      final String jsonData = FileManagement.readFile(path);

      // Parsing the json to user info
      Map<String, dynamic> data = await json.decode(jsonData);
      userId = data['userId'];
      userName = data['userName'];
      userLastName = data['userLastName'];
      userMail = data['userMail'];
      userPhoneNumber = data['userPhoneNumber'];
      userCity = data['userCity'];
      lastLogUploadTime = data['lastLogUploadTime'];
      role = data['role'];
      associatedNodeId = data['associatedNodeId'];
      relatedUserId = data['relatedUserId'];
      auxilimClientVersion = data['version'];
      auxilimNodeExecution = data['auxilimNodeExecution'];
      scheduledTask = data['scheduledTask'];
      if (data['mobileDataUse'] == "true") {
        mobileDataUse = true;
      } else {
        mobileDataUse = false;
      }

      // Define the selected user id
      if (role == "user") {
        // In this case, the selected user id can only be the user id
        selectedUserId = userId!;
      } else if (role == "admin") {
        // An admin can have multiple user to access to
        // If the selected user id was not set, like at the start of the app, the selected user id will be the first one
        if (selectedUserId == 0) {
          List userInfoList = await getUserInfoRelatedFromJson();
          selectedUserId = int.parse(userInfoList[0]);

          SearchProfileListenable.getSearchProfileRelatedToUserInfo();
        }
      }

      LogManagement.logger.d("Success to read the user info in the local json file: ");
      LogManagement.logger.d("userId: " + userId.toString());
      LogManagement.logger.d("userName: " + userName);
      LogManagement.logger.d("userLastName: " + userLastName);
      LogManagement.logger.d("userPhoneNumber: " + userPhoneNumber);
      LogManagement.logger.d("userCity: " + userCity);
      LogManagement.logger.d("lastLogUploadTime: " + lastLogUploadTime);
      LogManagement.logger.d("role: " + role);
      LogManagement.logger.d("associatedNodeId: " + associatedNodeId);
      LogManagement.logger.d("relatedUserId: " + relatedUserId);
      LogManagement.logger.d("mobileDataUse: " + mobileDataUse.toString());
      LogManagement.logger.d("version: " + auxilimClientVersion);
      LogManagement.logger.d("auxilimNodeExecution: " + auxilimNodeExecution);
      LogManagement.logger.d("windowsScheduledTask: " + scheduledTask.toString());
      return true;

    } catch (e, stacktrace) {
      LogManagement.logger.e("Unexpected error: $e\n$stacktrace");
      LogManagement.logger.e("The json file is corrupted and will be deleted.");
      File file = File(p.join(await FileManagement.getWorkingPath(), _userInfoJsonFileName));
      file.deleteSync();
      return false;
    }
  }

  static Future<void> writeUserInfoToJsonFile()  async {
    // This method will write the values of User Info into the json file
    // Converting the bool values into string
    String temporaryMobileDataUse = "";
    if (mobileDataUse) {
      temporaryMobileDataUse = "true";
    } else {
      temporaryMobileDataUse = "false";
    }

    // Mapping the data
    Map<String, dynamic> toJson() => {
      'userId': userId,
      'userName': userName,
      'userLastName': userLastName,
      'userMail': userMail,
      'userPhoneNumber': userPhoneNumber,
      'userCity': userCity,
      'lastLogUploadTime': lastLogUploadTime,
      'mobileDataUse': temporaryMobileDataUse,
      'role': role,
      'associatedNodeId': associatedNodeId,
      'relatedUserId': relatedUserId,
      'version': auxilimClientVersion,
      'auxilimNodeExecution': auxilimNodeExecution,
      'scheduledTask': scheduledTask
    };

    // Convert the map values into json format
    String jsonData = jsonEncode(toJson());

    //Write the json data to a file
    await FileManagement.creationFile(_userInfoJsonFileName, jsonData);
    LogManagement.logger.d("Success to write the user info in the local json file.");
  }

  static String getUserInfo() {
    return "userId: " + userId.toString() + ", userName: " + userName + ", userLastName: " + userLastName + ", userMail: " + userMail + ", userPhoneNumber: " + userPhoneNumber + ", userCity: " + userCity + ", lastLogUploadTime: " + lastLogUploadTime +  ', relatedUserId: ' + relatedUserId + ", role: " + role + ", version: " + auxilimClientVersion;
  }

  static Future<void> removeUserJson() async {
    // This method will remove the file so the user is no longer connected
    File(p.join(await FileManagement.getWorkingPath(), _userInfoJsonFileName)).deleteSync();
  }

  static Future<void> checkAssociatedNode() async {
    // This method will check if the user is associated with a node
    if (userId != null && associatedNodeId == "0") {
      final ApiServerCommunication apiServerCommunication = ApiServerCommunication();
      apiServerCommunication.initApiCommunication();
      associatedNodeId = await apiServerCommunication.defineRelatedNodeId();
      writeUserInfoToJsonFile();
    }
  }
}
