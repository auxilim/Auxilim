
import 'dart:convert';

import 'package:hive/hive.dart';
import 'SearchProfile.dart';
import '../../DeviceManagement/LogManagement.dart';


class SearchProfileBox {
  static final SearchProfileBox instance = SearchProfileBox();
  static String hiveBoxName = 'search_profile_box';
  static var box = Hive.box(hiveBoxName);

  static Future<void> init() async {

    // Definition of the object model related
    Hive.registerAdapter(SearchProfileAdapter());

    // Definition of the name of the hive file
    box = await Hive.openBox(hiveBoxName);

    // Checking the number of search profile
    var values = box.values;
    LogManagement.logger.d("Success of initialisation of SearchProfileBox with ${values.length.toString()} values in it");
  }


  static Future<bool> safeSearchProfileInsertion(SearchProfile searchProfileInput) async {
    // This method will check if the search profile given as parameter already exists in hive database
    // If the profile does not exist, it will be inserted in the hive database

    var values = SearchProfileBox.box.values.toList();
    var potentialProfile = values.where((searchProfile) => searchProfile.searchProfileTitle == searchProfileInput.searchProfileTitle && searchProfile.searchProfileLocation == searchProfileInput.searchProfileLocation).toList();

    // The list should only contain one item max
    if (potentialProfile.isEmpty) {
      await SearchProfileBox.box.add(searchProfileInput);
      LogManagement.logger.d("Creation of a search profile with this values: " + searchProfileInput.searchProfileTitle + " + " + searchProfileInput.searchProfileLocation);
      return true;
    } else {
      LogManagement.logger.d("Fail to created a search profile with this values: " + searchProfileInput.searchProfileTitle + " + " + searchProfileInput.searchProfileLocation);
      return false;
    }
  }

  static Future<void> updateSearchProfile(SearchProfile searchProfileInput) async {
    // This method will make sure the values of the search profile given as parameter will be set to the search profile in database
    print(searchProfileInput.key);
    var values = SearchProfileBox.box.values.toList();
    var potentialProfile = values.where((searchProfile) => searchProfile.id == searchProfileInput.id).toList();

    for (SearchProfile searchProfile in potentialProfile) {
      await SearchProfileBox.box.putAt(searchProfile.key, searchProfileInput);
    }

  }

  static bool checkSearchProfileConformity(SearchProfile searchProfile) {
    // This method will check that if the current profile has a right username, userNickname, email, phone number and resume path
    if (searchProfile.searchProfileTitle == "") {
      return false;
    }
    if (searchProfile.searchProfileLocation == "") {
      return false;
    }
    if (searchProfile.resumePath == "none") {
      return false;
    }
    return true;
  }

  static bool customSearchProfileComparison(SearchProfile searchProfile1, SearchProfile searchProfile2) {
    if (searchProfile1.searchProfileTitle != searchProfile2.searchProfileTitle) {
      return false;
    }

    if (searchProfile1.searchProfileLocation != searchProfile2.searchProfileLocation) {
      return false;
    }

    if (searchProfile1.userExperienceTitle != searchProfile2.userExperienceTitle) {
      return false;
    }

    if (searchProfile1.userExperienceCompany != searchProfile2.userExperienceCompany) {
      return false;
    }

    if (searchProfile1.resumePath != searchProfile2.resumePath) {
      return false;
    } else {
     return true;
    }
  }

  static String getSearchProfileJobDistance(String advancedSearchJson) {
    // This method will extract the job distance from the advanced search json
    Map<String, dynamic> advancedSearchJsonData = jsonDecode(advancedSearchJson);
    return advancedSearchJsonData['job_distance'].toString();
  }

  static String getSearchProfileJobStatus(String advancedSearchJson) {
    // This method will extract the job distance from the advanced search json
    Map<String, dynamic> advancedSearchJsonData = jsonDecode(advancedSearchJson);
    return advancedSearchJsonData['job_status'];
  }

  static bool checkValidSearchProfile(int userId) {
    var values = SearchProfileBox.box.values.toList();
    var potentialProfile = values.where((searchProfile) => searchProfile.userId == userId).toList();
    if (potentialProfile.isEmpty) {
      return false;
    } else {
      return true;
    }
  }

}