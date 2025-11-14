

import 'package:flutter/cupertino.dart';


import 'SearchProfile.dart';
import 'SearchProfileBox.dart';
import 'UserInfoManagement.dart';

class SearchProfileListenable {


  static ValueNotifier<List<SearchProfile>> searchProfileListNotifier = ValueNotifier([]);


  static void getSearchProfileRelatedToUserInfo() {
    // This method will update the listener searchProfileListNotifier to update the search profiles that will be displayed on the history screen
    searchProfileListNotifier.value = [];

    // Getting every profile
    var globalProfile = SearchProfileBox.box.values.toList();

    // Sorting the search profile for the one related to a specific user
    final List<SearchProfile> searchProfileList = [...searchProfileListNotifier.value];
    var searchProfileRelatedToUserInfo = globalProfile.where((searchProfile) => searchProfile.userId == UserInfoManagement.selectedUserId).toList();
    if (searchProfileRelatedToUserInfo.isNotEmpty) {
      for (var element in searchProfileRelatedToUserInfo) {
        searchProfileList.add(element);
      }
      searchProfileListNotifier.value = searchProfileList;
    }
  }

}