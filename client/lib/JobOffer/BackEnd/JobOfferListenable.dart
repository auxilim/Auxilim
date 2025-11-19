/*
import 'package:flutter/material.dart';

import '../../UserData/Backend/SearchProfile.dart';
import '../../UserData/Backend/UserInfoManagement.dart';
import 'JobOffer.dart';
import 'JobOfferDB.dart';


class JobOfferResultsListenableBuilder {


  static ValueNotifier<List<JobOffer>> jobOfferListNotifier = ValueNotifier([]);
  static ValueNotifier<List<JobOffer>> jobOfferRelatedToSearchProfileListNotifier = ValueNotifier([]);

  static void getJobOfferAssociatedWithSearchProfile(Map<String, dynamic> searchProfile) {
    // At the start of the method, the var jobOfferRelatedToSearchProfileListNotifier will be cleared
    jobOfferRelatedToSearchProfileListNotifier.value = [];

    // Adding the job offer that have the search profile id and the status S
    var values = JobOfferBox.box.values.toList();
    final List<JobOffer> jobOfferList = [...jobOfferRelatedToSearchProfileListNotifier.value];
    var jobOfferAppliedList = values.where((jobOffer) => jobOffer.userSearchProfileId == searchProfile.id && jobOffer.jobOfferStatus == "S").toList();
    if (jobOfferAppliedList.isNotEmpty) {
      for (var element in jobOfferAppliedList) {
        jobOfferList.add(element);
      }
      jobOfferRelatedToSearchProfileListNotifier.value = jobOfferList;
    }

    // Sort this list depending on the apply date (the most recent need to be first)
    jobOfferList.sort((a,b) => b.applianceDate.compareTo(a.applianceDate));
  }

  static int getGlobalJobOfferSearched() {
    // This method will return the number of job offer applied for one user info
    var values = JobOfferBox.box.values.toList();
    var jobOfferAppliedList = values.where((jobOffer) => jobOffer.userId == UserInfoManagement.selectedUserId).toList();
    return jobOfferAppliedList.length;
  }

  static int getGlobalJobOfferApplied() {
    var values = JobOfferBox.box.values.toList();
    var jobOfferAppliedList = values.where((jobOffer) => jobOffer.jobOfferStatus == "S" && jobOffer.userId == UserInfoManagement.selectedUserId).toList();
    return jobOfferAppliedList.length;
  }

  static int getSearchProfileJobOfferSearched(SearchProfile searchProfile) {
    var values = JobOfferBox.box.values.toList();
    var jobOfferAppliedList = values.where((jobOffer) => jobOffer.userSearchProfileId == searchProfile.id).toList();
    return jobOfferAppliedList.length;
  }

  static int getSearchProfileJobOfferApplied(SearchProfile searchProfile) {
    var values = JobOfferBox.box.values.toList();
    var jobOfferAppliedList = values.where((jobOffer) => jobOffer.userSearchProfileId == searchProfile.id && jobOffer.jobOfferStatus == "S").toList();
    return jobOfferAppliedList.length;
  }

}

 */