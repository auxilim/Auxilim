
import 'dart:io';

import 'package:hive/hive.dart';

import '../../DeviceManagement/LogManagement.dart';
import '../../UserData/Backend/UserInfoManagement.dart';
import 'JobOffer.dart';


class JobOfferBox {
  static final JobOfferBox instance = JobOfferBox();
  static const String boxName = 'job_offer_box';
  static var box = Hive.box(boxName);

  static Future<void> init() async {

    // Init the Hive object and define the model associated to it
    Hive.registerAdapter(JobOfferAdapter());

    // The opening of the job offer box will be under try/catch block
    // If an error occurs, the box will be deleted
    try {
      // Define the name of the hive file and open it
      box = await Hive.openBox(boxName);

      var values = box.values;
      LogManagement.logger.d("Success of initialisation of JobOfferBox with ${values.length.toString()} values in it");
    } on Exception catch (e) {
      LogManagement.logger.e("There has been an error while opening the job offer box: " + e.toString());

      // Deleting the file
      File file = File(boxName);
      file.deleteSync();

      // Restarting the method to create the box again
      init();
    }
  }

  static Future<void> cleanAll() async {
    // This method will delete every content inside the box
    JobOfferBox.box.clear();
  }

  static List defineNonExistingHiveJobOfferFromId(List jobOfferIdList) {
    // This method will check a list of job offer, and see if the id is present in the hive local storage
    var values = JobOfferBox.box.values.toList();
    List jobOfferNotInDatabase = [];
    for (var jobOfferId in jobOfferIdList) {
      var jobOfferIdInDatabase = values.where((jobOffer) => jobOffer.id == jobOfferId).toList();
      if (jobOfferIdInDatabase.isEmpty) {
        jobOfferNotInDatabase.add(jobOfferId);
      }
    }
    return jobOfferNotInDatabase;
  }

  static bool checkJobOfferDuplicity(JobOffer jobOfferInput) {
    // This method will check if the job offer given as parameter always exists in the database
    var values = JobOfferBox.box.values.toList();
    var jobOfferIdInDatabase = values.where((jobOffer) => jobOffer.id == jobOfferInput.id).toList();
    if (jobOfferIdInDatabase.isEmpty) {
      return false;
    } else {
      return true;
    }
  }

  static void deleteObsoleteJobOffer(int searchProfileKey, List jobOfferIdList) {
    // this method will take a job offer id of valid job offer. The rest of the job offer related to the search profile will be deleted.
    var values = JobOfferBox.box.values.toList();
    List obsoleteJobOfferList = [];
    for (JobOffer jobOffer in values) {
      if (!jobOfferIdList.contains(jobOffer.id)) {
        obsoleteJobOfferList.add(jobOffer);
      }
    }

    // Deleting every job offer in this list
    int jobOfferDeleted = 0;
    for (JobOffer jobOffer in obsoleteJobOfferList) {
      JobOfferBox.box.delete(jobOffer.key());
      ++jobOfferDeleted;
    }

    LogManagement.logger.d("End of the method to delete obsolete job offer. ${jobOfferDeleted.toString()} job offer has been deleted.");
  }

  static bool customJobOfferComparison(JobOffer jobOffer1, JobOffer jobOffer2) {
    if (jobOffer1.jobOfferTitle != jobOffer2.jobOfferTitle) {
      return false;
    }

    if (jobOffer1.jobOfferStatus != jobOffer2.jobOfferStatus) {
      return false;
    }

    if (jobOffer1.jobOfferLocation != jobOffer2.jobOfferLocation) {
      return false;
    }

    if (jobOffer1.jobOfferDescription != jobOffer2.jobOfferDescription) {
      return false;
    } else {
      return true;
    }
  }

  static Future<void> updateJobOffer(JobOffer jobOfferInput) async {
    // Getting every value to get the key of the element that will be updated
    var values = JobOfferBox.box.values.toList();
    var potentialJobOffer = values.where((jobOffer) => jobOffer.id == jobOfferInput.id).toList();

    // This list should have only one element
    for (JobOffer jobOffer in potentialJobOffer) {
      await JobOfferBox.box.putAt(jobOffer.key, jobOfferInput);
    }

    var potentialJobOffer2 = values.where((jobOffer) => jobOffer.id == jobOfferInput.id).toList();
    print(potentialJobOffer2);
  }

  static List getJobOfferFromHiveBox() {
    var values = JobOfferBox.box.values.toList();
    var jobOfferList = values.where((jobOffer) => jobOffer.userId == UserInfoManagement.selectedUserId).toList();
    return jobOfferList;
  }
}