
import 'package:hive/hive.dart';

part 'JobOffer.g.dart';

@HiveType(typeId: 0)
class JobOffer extends HiveObject {
  // Mandatory information on the job order
  @HiveField(0)
  String id;
  @HiveField(1)
  String jobOfferTitle;
  @HiveField(2)
  String jobOfferLocation;
  @HiveField(3)
  String jobOfferDescription;
  @HiveField(4)
  String jobOfferCompany;
  @HiveField(5)
  String jobOfferApplyManner;
  @HiveField(6)
  String jobOfferStatus;
  @HiveField(7)
  int jobOfferApplianceCompletionTime;
  @HiveField(8)
  int userSearchProfileId;
  @HiveField(9)
  int userId;
  @HiveField(10)
  String applianceDate;


  JobOffer(this.id, this.jobOfferTitle, this.jobOfferLocation, this.jobOfferDescription,
      this.jobOfferCompany, this.jobOfferApplyManner, this.jobOfferStatus,
      this.jobOfferApplianceCompletionTime, this.userSearchProfileId, this.userId, this.applianceDate);

  //int key() => id;
}
