/*

import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

import '../../ServerCommunication/ApiServerCommunication.dart';

class AuthenticationModule {

  static Future<String> indeedIdentification() async {
    // This method will check if the current session have the credentials for Indeed
    // An api will return this information, depending on if the Indeed credentials had been already sent to the server
    final ApiServerCommunication apiServerCommunication = ApiServerCommunication();
    apiServerCommunication.initApiCommunication();
    return await apiServerCommunication.getJobBoardIdentification('indeed');
  }

  static Future<String> linkedinIdentification() async {
    // This method will check if the current session have the credentials for Indeed
    // An api will return this information, depending on if the Indeed credentials had been already sent to the server
    final ApiServerCommunication apiServerCommunication = ApiServerCommunication();
    apiServerCommunication.initApiCommunication();
    return await apiServerCommunication.getJobBoardIdentification('linkedin');
  }

  static Future<bool> getIndeedOtpStatus() async {
    // This method will check if there is an Indeed otp waiting
    // An api will return this information, depending on if the Indeed otp is in waiting status
    final ApiServerCommunication apiServerCommunication = ApiServerCommunication();
    apiServerCommunication.initApiCommunication();
    String indeedOtpStatus = await apiServerCommunication.getJobBoardForUserId('indeed');
    if (indeedOtpStatus == "waiting") {
      return true;
    } else {
      return false;
    }
  }

  static Future<bool> getLinkedinOtpStatus() async {
    // This method will check if there is an Indeed otp waiting
    // An api will return this information, depending on if the Indeed otp is in waiting status
    final ApiServerCommunication apiServerCommunication = ApiServerCommunication();
    apiServerCommunication.initApiCommunication();
    String indeedOtpStatus = await apiServerCommunication.getJobBoardForUserId('linkedin');
    if (indeedOtpStatus == "waiting") {
      return true;
    } else {
      return false;
    }
  }
}

 */