
import 'package:hive/hive.dart';

part 'ApplianceQuestion.g.dart';

@HiveType(typeId: 1)
class ApplianceQuestion extends HiveObject{
  // Mandatory information on the appliance question
  @HiveField(0)
  int id;
  @HiveField(1)
  String questionText;
  @HiveField(2)
  String questionType;
  @HiveField(3)
  String answerPropositions;
  @HiveField(4)
  String userAnswer;
  @HiveField(5)
  String jobOfferId;
  @HiveField(6)
  bool optional;
  @HiveField(7)
  int userId;
  @HiveField(8)
  int searchProfileId;

  ApplianceQuestion(this.id, this.questionText, this.questionType, this.answerPropositions, this.userAnswer, this.jobOfferId, this.optional, this.userId, this.searchProfileId);

  @override
  String toString() {
    return "id : $id, questionText: $questionText, questionType: $questionType, answerPropositions: $answerPropositions,  userAnswer: $userAnswer, jobOfferHref: $jobOfferId, optional: $optional";
  }

}
