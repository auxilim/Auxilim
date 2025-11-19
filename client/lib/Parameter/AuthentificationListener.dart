/*

import 'package:flutter/cupertino.dart';

import '../Connexion/BackEnd/AuthenticationModule.dart';
import '../DeviceManagement/LogManagement.dart';
import '../UserData/Backend/UserInfoManagement.dart';

class Authentificationlistener {
  static ValueNotifier<String> indeedIdentificationNotifier = ValueNotifier("F");
  static ValueNotifier<bool> indeedOtpDisplayNotifier = ValueNotifier(false);
  static ValueNotifier<String> linkedinIdentificationNotifier = ValueNotifier("F");
  static ValueNotifier<bool> linkedinOtpDisplayNotifier = ValueNotifier(false);

  static Future<void> getIndeedIdentification() async {
    // Refresh the value of UserInfoManagement.indeedIdentification to see if the identification really works
    indeedIdentificationNotifier.value = await AuthenticationModule.indeedIdentification();
    LogManagement.logger.d("Indeed identification success: " + indeedIdentificationNotifier.value.toString());

    // Check for the indeed otp
    indeedOtpDisplayNotifier.value = await AuthenticationModule.getIndeedOtpStatus();
    LogManagement.logger.d("Indeed otp status: " + indeedOtpDisplayNotifier.value.toString());

    UserInfoManagement.indeedIdentification = indeedIdentificationNotifier.value;
  }

  static Future<void> getLinkedinIdentification() async {
    // Refresh the linkedin identification status to see if the identification really works
    linkedinIdentificationNotifier.value = await AuthenticationModule.linkedinIdentification();
    LogManagement.logger.d("Linkedin identification success: " + linkedinIdentificationNotifier.value.toString());

    // Check for the linkedin otp
    linkedinOtpDisplayNotifier.value = await AuthenticationModule.getLinkedinOtpStatus();
    LogManagement.logger.d("Linkedin otp status: " + linkedinOtpDisplayNotifier.value.toString());

    UserInfoManagement.linkedinIdentification = linkedinIdentificationNotifier.value;
  }
}

 */