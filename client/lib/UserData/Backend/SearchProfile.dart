
import 'package:hive/hive.dart';
part 'SearchProfile.g.dart';

@HiveType(typeId: 2)
class SearchProfile extends HiveObject{
  @HiveField(0)
  int id;
  @HiveField(1)
  int userId;
  @HiveField(2)
  String searchProfileTitle;
  @HiveField(3)
  String searchProfileLocation;
  @HiveField(4)
  String searchProfileStatus;
  @HiveField(5)
  String resumePath;
  @HiveField(6)
  String userExperienceCompany;
  @HiveField(7)
  String userExperienceTitle;
  @HiveField(8)
  String advancedSearchJson;

  SearchProfile(this.id, this.userId, this.searchProfileTitle, this.searchProfileLocation, this.searchProfileStatus, this.resumePath,
      this.userExperienceCompany, this.userExperienceTitle, this.advancedSearchJson);


  @override
  String toString() {
    return "id: $id, userId: $userId, searchProfileTitle: $searchProfileTitle, searchProfileLocation: $searchProfileLocation, "
        "searchProfileStatus: $searchProfileStatus,  resumePath: $resumePath,  userExperienceCompany: $userExperienceCompany,  userExperienceTitle: $userExperienceTitle,"
        "advancedSearchJson: $advancedSearchJson";
  }

  //int key() => id;

}
