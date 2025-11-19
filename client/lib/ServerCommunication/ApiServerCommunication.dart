
import 'dart:async';
import 'dart:convert' as convert;
import 'dart:io';

import 'package:http/http.dart' as http;
import '../DeviceManagement/LogManagement.dart';
import '../UserData/Backend/NodeManagement.dart';
import '../UserData/Backend/UserInfoManagement.dart';


class ApiServerCommunication {

  late http.Client _httpClient;
  final String _baseUrl = "api.auxilim.fr";

  ApiServerCommunication({http.Client? client}) {
    _httpClient = client ?? http.Client();
  }

  Future<void> uploadLogFile(File file, String fileName) async {
    // This method will send the list of the user query related to the search profile
    // The server will delete the other user query related to this user
    try {
      LogManagement.logger.d(
          "Start of the method to send the log file: " + fileName);

      // Prepare the parameter of the request
      Map<String, String> qParams = {
        'userId': await NodeConfigManager.getConfigValue("id")
      };

      // Prepare the option to encode the params
      var url = Uri.https(_baseUrl, 'upload_client_log_file', qParams);
      var request = http.MultipartRequest("POST", url);
      request.files.add(http.MultipartFile(
          'file',
          file.readAsBytes().asStream(),
          file.lengthSync(),
          filename: fileName
      ));

      // Sending the request
      var response = await request.send();

      if (response.statusCode == 200) {
        // Checking if the answer of the server allow the client to have the user info
        LogManagement.logger.d("Success to send the log file.");
      } else {
        LogManagement.logger.e(
            "Fail to send the log file. Response status code: " +
                response.statusCode.toString());
      }
    } on Exception catch (e) {
      LogManagement.logger.e("HttpException: " + e.toString());
    }
  }

  Future<void> sendTicket(String ticketTitle, String ticketBody) async {
    // This method will send the list of the user query related to the search profile
    // The server will delete the other user query related to this user
    try {
      LogManagement.logger.d("Start of the method to send a ticket.");

      // Prepare the parameter of the request
      Map<String, String> qParams = {
        'mail': UserInfoManagement.mail,
        'ticketTitle': ticketTitle,
        'ticketBody': ticketBody
      };

      // Prepare the option to encode the params
      var url = Uri.https(_baseUrl, 'submit_ticket', qParams);

      // Send the request to the api server
      var response = await http.post(url,
        body: convert.jsonEncode(qParams),
        headers: {
          HttpHeaders.contentTypeHeader: 'application/json',
        },
        encoding: convert.Encoding.getByName('utf-8'),
      );

      if (response.statusCode == 200) {
        // Checking if the answer of the server allow the client to have the user info
        LogManagement.logger.d("Success to send the ticket to the server.");
      } else {
        LogManagement.logger.d(
            "Fail to send the ticket to the server. Response status code: " +
                response.statusCode.toString());
      }
    } on Exception catch (e) {
      LogManagement.logger.d("HttpException: " + e.toString());
    }
  }
}

/*
  Future<bool> pingApiServer() async {
    // This method will check if the server is up or not
    try {
      // Prepare the option to encode the params
      var url = Uri.https(_baseUrl, 'ping_server');

      // Send the request to the api server
      var response = await _httpClient.get(url).timeout(const Duration(seconds: 5));

      if (response.statusCode == 200) {
        LogManagement.logger.d("Success to ping the server.");
        return true;
      } else {
        LogManagement.logger.e("Unable to correctly ping the server. Response status code: " + response.statusCode.toString());
        return false;
      }
    } on TimeoutException catch (_) {
      // A timeout occurred
      return false;
    } on Exception catch (e) {
      LogManagement.logger.e("HttpException: " + e.toString());
      return false;
    }
  }

  Future<int> sendSearchProfile(String jobTitle, String jobLocation, String resumePath, String searchProfileWorkExperienceTitle, String searchProfileWorkExperienceCompany, String advancedSearchJson, String status) async {
    LogManagement.logger.d("Start of the method to send a search profile.");
    try {
      // Prepare the option to encode the params

      Map<String, String> qParams = {
        'userId': UserInfoManagement.selectedUserId.toString(),
        'jobOfferTitle' : jobTitle,
        'jobOfferLocation' : jobLocation,
        'resumePath' : resumePath,
        'userExperienceCompany' : searchProfileWorkExperienceTitle,
        'userExperienceLocation' : searchProfileWorkExperienceCompany,
        'advancedSearchJson': advancedSearchJson,
        'status': status
      };

      var url = Uri.https(_baseUrl, 'create_search_profile', qParams);

      // Send the request to the api server
      var response = await http.post(url,
        body: convert.jsonEncode(qParams),
        headers: {
          HttpHeaders.contentTypeHeader: 'application/json',
        },
        encoding: Encoding.getByName('utf-8'),
      );

      if (response.statusCode == 200) {
        LogManagement.logger.d("Success to send the search profile to the server. Here is the search profile id: " + response.body);
        return int.parse(response.body);
      } else {
        LogManagement.logger.e("Unable to correctly send the search profile to the server. Response status code: " + response.statusCode.toString());
        return -1;
      }
    } on Exception catch (e) {
      LogManagement.logger.e("HttpException: " + e.toString());
      return -1;
    }
  }

  Future<bool> sendConnexionRequest(String userName, String password) async {
    LogManagement.logger.d("Start of the method to sent a connexion request for a user.");
    try {
      // Prepare the parameter of the request
      Map<String, String> qParams = {
        'userName': userName,
        'password': password
      };

      // Prepare the option to encode the params
      var url = Uri.https(_baseUrl, 'user_connexion', qParams);

      // Send the request to the api server
      var response = await http.post(url,
        body: convert.jsonEncode(qParams),
        headers: {
          HttpHeaders.contentTypeHeader: 'application/json',
        },
        encoding: Encoding.getByName('utf-8'),
      );

      if (response.statusCode == 200) {
        // Checking if the answer of the server allow the client to have the user info
        if (response.body == "null") {
          LogManagement.logger.d("Fail to identify the user.");
          return false;
        } else {
          // Parsing the answer to user info parameter
          LogManagement.logger.d("Success to identify the user.");
          await UserInfoManagement.parseJsonUserInfo(response.body);
          return true;
        }

      } else {
        LogManagement.logger.e("Unable to get the right answer from the server. Response status code: " + response.statusCode.toString());
        return false;
      }
    }on Exception catch (e) {
      LogManagement.logger.e("HttpException: " + e.toString());
    }
    return false;
  }

  Future<bool> sendInscriptionRequest(String name, String lastName, String email, String phoneNumber, String city, String password, String role) async {
    LogManagement.logger.d("Start of the method to sent an inscription request for a user.");
    try {
      // Prepare the parameter of the request
      Map<String, String> qParams = {
        'userName': name,
        'userLastName': lastName,
        'userPhoneNumber': phoneNumber,
        'password': password,
        'userCity': city,
        'userMail': email,
        'role': role
      };

      // Prepare the option to encode the params
      var url = Uri.https(_baseUrl, 'register_new_user', qParams);

      // Send the request to the api server
      var response = await http.post(url,
        body: convert.jsonEncode(qParams),
        headers: {
          HttpHeaders.contentTypeHeader: 'application/json',
        },
        encoding: Encoding.getByName('utf-8'),
      );

      if (response.statusCode == 200) {
        // Checking if the answer of the server allow the client to have the user info
        LogManagement.logger.d("Success to register the user with this id: " + response.body);
        return true;
      } else {
        LogManagement.logger.e("Unable to register the user. Response status code: " + response.statusCode.toString());
        return false;
      }
    } on Exception catch (e) {
      LogManagement.logger.e("HttpException: " + e.toString());
    }
    return false;
  }

  Future<List> getUserJobOffersList() async {
    // This method will get the list of every job offer that has been applied by the user
    LogManagement.logger.d("Start of the method to get a list of job offers related to the user.");
    try {

      // Prepare the parameter of the request
      Map<String, String> qParams = {
        'userId': UserInfoManagement.selectedUserId.toString()
      };

      // Prepare the option to encode the params
      var url = Uri.https(_baseUrl, 'get_job_offer_from_user_id', qParams);

      // Send the request to the api server
      var response = await http.get(url,
        headers: {
          HttpHeaders.contentTypeHeader: 'application/json',
        },
      );

      if (response.statusCode == 200) {
        // Converting the raw data to list of objects
        final jobOfferList = jsonDecode(response.body);
        // The json data will be parse
        List finalJobOfferList = [];
        for (var jobOfferRawData in jobOfferList) {
          if (jobOfferRawData != null) {
            // The job offer raw data will be converted to Map<String, dynamic>
            try {
              Map<String, dynamic> jobOfferMap = Map<String, dynamic>.from(
                  jobOfferRawData);
              // Parsing a new search profile object with non favorite option
              JobOffer jobOfferObject = JobOffer(
                  jobOfferMap['id'],
                  jobOfferMap['jobOfferTitle'],
                  jobOfferMap['jobOfferLocation'],
                  jobOfferMap['jobOfferDescription'],
                  jobOfferMap['jobOfferCompany'],
                  jobOfferMap['jobOfferApplyManner'],
                  jobOfferMap['jobOfferStatus'],
                  jobOfferMap['jobOfferApplianceCompletionTime'],
                  jobOfferMap['userSearchProfileId'],
                  jobOfferMap['userId'],
                  jobOfferMap['applianceDate']
              );

              finalJobOfferList.add(jobOfferObject);
            } on Exception catch (e) {
              LogManagement.logger.e("There has been an error when parsing a job offer: " + e.toString());
            }
          }
        }

        // Checking if the answer of the server allow the client to have the job offers
        LogManagement.logger.d("Success to get the list of the job offer related to the user: " + jobOfferList.length.toString());
        return finalJobOfferList;
      } else {
        LogManagement.logger.e("Fail to get the list of the job offer related to the user. Response status code: " + response.statusCode.toString());
        LogManagement.logger.e("Error msg: " + response.body.toString());
        return [];
      }
    } on Exception catch (e) {
      LogManagement.logger.e("HttpException: " + e.toString());
      return [];
    }
  }

  Future<List> getUserSearchProfilesList(int userId) async {
    // This method will send a request to the server to get a list of search profiles related to the user
    LogManagement.logger.d("Start of the method to get a list of search profiles related to the user.");
    try {

      // Prepare the parameter of the request
      Map<String, String> qParams = {
        'userId': userId.toString()
      };

      // Prepare the option to encode the params
      var url = Uri.https(_baseUrl, 'get_user_search_profiles_list', qParams);

      // Send the request to the api server
      var response = await http.get(url,
        headers: {
          HttpHeaders.contentTypeHeader: 'application/json',
        },
      );

      if (response.statusCode == 200) {
        // Converting the raw data to list of objects
        final searchProfilesList = jsonDecode(utf8.decode(response.body.runes.toList()));
        // The json data will be parse
        List finalSearchProfilesList = [];
        for (var searchProfileRawData in searchProfilesList) {
          if (searchProfileRawData != null) {
            // The job offer raw data will be converted to Map<String, dynamic>
            Map<String, dynamic> searchProfileMap = Map<String, dynamic>.from(
                searchProfileRawData);
            try {
              // Parsing a new search profile object with non favorite option
              SearchProfile searchProfileObject = SearchProfile(
                  searchProfileMap['id'],
                  searchProfileMap['userId'],
                  searchProfileMap['searchProfileTitle'],
                  searchProfileMap['searchProfileLocation'],
                  searchProfileMap['searchProfileStatus'],
                  searchProfileMap['resumePath'],
                  searchProfileMap['userExperienceCompany'],
                  searchProfileMap['userExperienceTitle'],
                  searchProfileMap['advancedSearchJson']
              );

              finalSearchProfilesList.add(searchProfileObject);
            } on Exception catch (e) {
              LogManagement.logger.e("There has been an error when parsing a search profile: " + e.toString());
            }
          }
        }
        // Checking if the answer of the server allow the client to have the user info
        LogManagement.logger.d("Success to get the list of the search profiles of the user: " + finalSearchProfilesList.length.toString());
        return finalSearchProfilesList;
      } else {
        LogManagement.logger.e("Fail to get the list of the search profiles related to the user. Response status code: " + response.statusCode.toString());
        return [];
      }
    } on Exception catch (e) {
      LogManagement.logger.e("HttpException: " + e.toString());
      return [];
    }
  }

  Future<void> removeSearchProfile(int searchProfileId) async {
    LogManagement.logger.d("Start of the method to remove a search profile: " + searchProfileId.toString());

    try {
      // Prepare the parameter of the request
      Map<String, String> qParams = {
        'userId': UserInfoManagement.selectedUserId.toString(),
        'searchProfileId': searchProfileId.toString(),
      };

      // Prepare the option to encode the params
      var url = Uri.https(_baseUrl, 'remove_search_profile', qParams);

      // Send the request to the api server
      var response = await http.post(url,
        body: convert.jsonEncode(qParams),
        headers: {
          HttpHeaders.contentTypeHeader: 'application/json',
        },
        encoding: Encoding.getByName('utf-8'),
      );

      if (response.statusCode == 200) {
        // Checking if the answer of the server allow the client to have the user info
        LogManagement.logger.d("Success to remove the search profile.");
      } else {
        LogManagement.logger.e("Fail to remove the search profile. Response status code: " + response.statusCode.toString());
      }
    } on Exception catch (e) {
      LogManagement.logger.e("HttpException: " + e.toString());
    }
  }

  Future<void> setJobBoardCredentials(String login, String password, String jobBoardProvider) async {
    LogManagement.logger.d("Start of the method to send an identification credentials to the server");

    try {
      // Prepare the parameter of the request
      Map<String, String> qParams = {
        'userId': UserInfoManagement.selectedUserId.toString(),
        'login': login,
        'password': password,
        'jobBoardProvider': jobBoardProvider
      };

      // Prepare the option to encode the params
      var url = Uri.https(_baseUrl, 'set_job_board_credentials', qParams);

      // Send the request to the api server
      var response = await http.post(url,
        body: convert.jsonEncode(qParams),
        headers: {
          HttpHeaders.contentTypeHeader: 'application/json',
        },
        encoding: Encoding.getByName('utf-8'),
      );

      if (response.statusCode == 200) {
        // Checking if the answer of the server allow the client to have the user info
        LogManagement.logger.d("Success to send the identification credentials.");
      } else {
        LogManagement.logger.e("Fail to send the identification credentials. Response status code: " + response.statusCode.toString());
      }
    } on Exception catch (e) {
      LogManagement.logger.e("HttpException: " + e.toString());
    }
  }

  Future<String> getJobBoardIdentification(String jobBoardProvider) async {
    LogManagement.logger.d("Start of the method to check an getJobBoardIdentification to the server");

    try {
      // Prepare the parameter of the request
      Map<String, String> qParams = {
        'userId': UserInfoManagement.selectedUserId.toString(),
        'jobBoardProvider': jobBoardProvider
      };

      // Prepare the option to encode the params
      var url = Uri.https(_baseUrl, 'get_job_board_identification', qParams);

      // Send the request to the api server
      var response = await http.get(url,
        headers: {
          HttpHeaders.contentTypeHeader: 'application/json',
        },
      );

      if (response.statusCode == 200) {
        // Checking if the answer of the server allow the client to have the user info
        LogManagement.logger.d("Success to get the server response for user identification.");
        return response.body;
      } else {
        LogManagement.logger.e("Fail to send the get the server response for user identification. Response status code: " + response.statusCode.toString());
        return "F";
      }
    } on Exception catch (e) {
      LogManagement.logger.e("HttpException: " + e.toString());
      return "F";
    }
  }

  Future<List> getUncompletedApplianceQuestion() async {
    LogManagement.logger.d("Start of the method to get the uncompleted appliance question for the user.");

    try {
      // Prepare the parameter of the request
      Map<String, String> qParams = {
        'userId': UserInfoManagement.selectedUserId.toString()
      };

      // Prepare the option to encode the params
      var url = Uri.https(_baseUrl, 'get_appliance_question_from_user_id', qParams);

      // Send the request to the api server
      var response = await http.get(url,
        headers: {
          HttpHeaders.contentTypeHeader: 'application/json',
        },
      );

      if (response.statusCode == 200) {
        // Checking if the answer of the server allow the client to have the user info
        final searchProfilesList = jsonDecode(response.body);

        // Checking now that the element is not ""
        List uncompletedApplianceQuestionList = [];
        for (var potentialApplianceQuestion in searchProfilesList) {
          if (potentialApplianceQuestion != null) {
            // The job offer raw data will be converted to Map<String, dynamic>
            Map<String, dynamic> potentialApplianceQuestionMap = Map<String, dynamic>.from(potentialApplianceQuestion);

            try {
              // Parsing a new search profile object with non favorite option
              ApplianceQuestion applianceQuestionObject = ApplianceQuestion(
                  potentialApplianceQuestionMap['id'],
                  potentialApplianceQuestionMap['questionText'],
                  potentialApplianceQuestionMap['questionType'],
                  potentialApplianceQuestionMap['answerPropositions'],
                  potentialApplianceQuestionMap['userInfoRelated'],
                  potentialApplianceQuestionMap['jobOfferId'],
                  potentialApplianceQuestionMap['optional'],
                  int.parse(potentialApplianceQuestionMap['userId']),
                  0
              );

            } on Exception catch (e) {
              LogManagement.logger.e("There has been an error when parsing a job offer: " + e.toString());
            }
          }
        }

        LogManagement.logger.d("Success to get the list of uncompleted appliance question with the size ${uncompletedApplianceQuestionList.length}.");
        return uncompletedApplianceQuestionList;
      } else {
        LogManagement.logger.e("Fail to get the list of uncompleted appliance question. Response status code: " + response.statusCode.toString());
        return [];
      }
    } on Exception catch (e) {
      LogManagement.logger.e("HttpException: " + e.toString());
      return [];
    }
  }

  Future<void> setApplianceQuestionAnswerDataFromUserId(String userData, int applianceQuestionId) async {
    try {
      LogManagement.logger.d("Here is the user data that will be sent to the server: " + userData);
      // Prepare the parameter of the request
      Map<String, String> qParams = {
        'userId': UserInfoManagement.selectedUserId.toString(),
        'userData': userData,
        'applianceQuestionUserId': applianceQuestionId.toString(),
      };

      // Prepare the option to encode the params
      var url = Uri.https(_baseUrl, 'set_appliance_question_answer_data_from_user_id', qParams);

      // Send the request to the api server
      var response = await http.post(url,
        body: convert.jsonEncode(qParams),
        headers: {
          HttpHeaders.contentTypeHeader: 'application/json',
        },
        encoding: Encoding.getByName('utf-8'),
      );

      if (response.statusCode == 200) {
        // Checking if the answer of the server allow the client to have the user info
        LogManagement.logger.d("Success to send the answer data for an appliance question.");
      } else {
        LogManagement.logger.e("Fail to send the answer data for an appliance question. Response status code: " + response.statusCode.toString());
      }
    } on Exception catch (e) {
      LogManagement.logger.e("HttpException: " + e.toString());
    }
  }

  Future<int> createSearchProfile(SearchProfile searchProfile) async {
    // This method will create a search profile and will return the id created by the server
    try {
      LogManagement.logger.d("Start of the method to create a search profile: " + searchProfile.toString());

      // Prepare the parameter of the request
      Map<String, String> qParams = {
        'userId': UserInfoManagement.selectedUserId.toString(),
        'searchProfileTitle': searchProfile.searchProfileTitle,
        'searchProfileLocation': searchProfile.searchProfileLocation,
        'resumePath': searchProfile.resumePath,
        'userExperienceCompany': searchProfile.userExperienceCompany,
        'userExperienceTitle': searchProfile.userExperienceTitle,
        'searchProfileStatus': searchProfile.searchProfileStatus,
      };

      // Prepare the option to encode the params
      var url = Uri.https(_baseUrl, 'create_search_profile', qParams);

      // Send the request to the api server
      var response = await http.post(url,
        body: convert.jsonEncode(qParams),
        headers: {
          HttpHeaders.contentTypeHeader: 'application/json',
        },
        encoding: Encoding.getByName('utf-8'),
      );

      if (response.statusCode == 200) {
        // Checking if the answer of the server allow the client to have the user info
        LogManagement.logger.d("Success to create the search profile with this id: " + response.body);
        return int.parse(response.body);
      } else {
        LogManagement.logger.e("Fail to create the search profile. Response status code: " + response.statusCode.toString());
        return 0;
      }
    } on Exception catch (e) {
      LogManagement.logger.e("HttpException: " + e.toString());
    }
    return 0;
  }

  Future<void> sendTicket(String ticketTitle, String ticketBody) async {
    // This method will send the list of the user query related to the search profile
    // The server will delete the other user query related to this user
    try {
      LogManagement.logger.d("Start of the method to send a ticket.");

      // Prepare the parameter of the request
      Map<String, String> qParams = {
        'userId': UserInfoManagement.selectedUserId.toString(),
        'ticketTitle': ticketTitle,
        'ticketBody': ticketBody
      };

      // Prepare the option to encode the params
      var url = Uri.https(_baseUrl, 'submit_ticket', qParams);

      // Send the request to the api server
      var response = await http.post(url,
        body: convert.jsonEncode(qParams),
        headers: {
          HttpHeaders.contentTypeHeader: 'application/json',
        },
        encoding: Encoding.getByName('utf-8'),
      );

      if (response.statusCode == 200) {
        // Checking if the answer of the server allow the client to have the user info
        LogManagement.logger.d("Success to send the ticket to the server.");
      } else {
        LogManagement.logger.d("Fail to send the ticket to the server. Response status code: " + response.statusCode.toString());
      }
    } on Exception catch (e) {
      LogManagement.logger.d("HttpException: " + e.toString());
    }
  }

  Future<void> uploadResumeFile(File file, String fileName) async {
    // This method will send the list of the user query related to the search profile
    // The server will delete the other user query related to this user
    try {
      LogManagement.logger.d("Start of the method to send the resume file: " + fileName);

      // Prepare the parameter of the request
      Map<String, String> qParams = {
        'userId': UserInfoManagement.selectedUserId.toString()
      };

      // Prepare the option to encode the params
      var url = Uri.https(_baseUrl, 'upload_search_profile_resume', qParams);
      var request = http.MultipartRequest("POST", url);
      request.files.add(http.MultipartFile(
          'file',
          file.readAsBytes().asStream(),
          file.lengthSync(),
          filename: fileName
      ));

      // Sending the request
      var response  = await request.send();

      if (response.statusCode == 200) {
        // Checking if the answer of the server allow the client to have the user info
        LogManagement.logger.d("Success to send the resume file.");
      } else {
        LogManagement.logger.e("Fail to send the resume file. Response status code: " + response.statusCode.toString());
      }
    } on Exception catch (e) {
      LogManagement.logger.e("HttpException: " + e.toString());
    }
  }

  Future<void> setIndeedStatusForUserId(String indeedStatus) async {
    // This method will send the list of the user query related to the search profile
    // The server will delete the other user query related to this user
    try {
      LogManagement.logger.d("Start of the method to send the indeed status: " + indeedStatus);

      // Prepare the parameter of the request
      Map<String, String> qParams = {
        'userId': UserInfoManagement.selectedUserId.toString(),
        'indeedIdentification': indeedStatus
      };

      // Prepare the option to encode the params
      var url = Uri.https(_baseUrl, 'update_indeed_identification', qParams);

      // Sending the request
      var response = await http.post(url,
        body: convert.jsonEncode(qParams),
        headers: {
          HttpHeaders.contentTypeHeader: 'application/json',
        },
        encoding: Encoding.getByName('utf-8'),
      );

      if (response.statusCode == 200) {
        // Checking if the answer of the server allow the client to have the user info
        LogManagement.logger.d("Success to send the Indeed status.");
      } else {
        LogManagement.logger.e("Fail to send send the Indeed status. Response status code: " + response.statusCode.toString());
      }
    } on Exception catch (e) {
      LogManagement.logger.e("HttpException: " + e.toString());
    }
  }

  Future<void> setJobBoardOtpForUserId(String indeedOtp, String jobBoardProvider) async {
    // This method will send the list of the user query related to the search profile
    // The server will delete the other user query related to this user
    try {
      LogManagement.logger.d("Start of the method to send the indeed otp: " + indeedOtp);

      // Prepare the parameter of the request
      Map<String, String> qParams = {
        'userId': UserInfoManagement.selectedUserId.toString(),
        'otp': indeedOtp,
        'jobBoardProvider': jobBoardProvider
      };

      // Prepare the option to encode the params
      var url = Uri.https(_baseUrl, 'set_otp_from_user_id', qParams);

      // Sending the request
      var response = await http.post(url,
        body: convert.jsonEncode(qParams),
        headers: {
          HttpHeaders.contentTypeHeader: 'application/json',
        },
        encoding: Encoding.getByName('utf-8'),
      );

      if (response.statusCode == 200) {
        // Checking if the answer of the server allow the client to have the user info
        LogManagement.logger.d("Success to send the Indeed otp.");
      } else {
        LogManagement.logger.e("Fail to send send the Indeed otp. Response status code: " + response.statusCode.toString());
      }
    } on Exception catch (e) {
      LogManagement.logger.e("HttpException: " + e.toString());
    }
  }

  Future<String> getJobBoardForUserId(String jobBoardProvider) async {
    // This method will send the list of the user query related to the search profile
    // The server will delete the other user query related to this user
    try {
      LogManagement.logger.d("Start of the method to get the indeed otp status.");

      // Prepare the parameter of the request
      Map<String, String> qParams = {
        'userId': UserInfoManagement.selectedUserId.toString(),
        'jobBoardProvider': jobBoardProvider
      };

      // Prepare the option to encode the params
      var url = Uri.https(_baseUrl, 'get_otp_from_user_id', qParams);

      // Sending the request
      var response = await http.get(url,
        headers: {
          HttpHeaders.contentTypeHeader: 'application/json',
        },
      );

      if (response.statusCode == 200) {
        // Checking if the answer of the server allow the client to have the user info
        LogManagement.logger.d("Success to get the Indeed otp status: " + await response.body);
        return await response.body;
      } else {
        LogManagement.logger.e("Fail to send send the Indeed otp. Response status code: " + response.statusCode.toString());
        return "error";
      }
    } on Exception catch (e) {
      LogManagement.logger.e("HttpException: " + e.toString());
      return "error";
    }
  }

  Future<bool> checkResumeUpload(String fileName) async {
    // This method will send the list of the user query related to the search profile
    // The server will delete the other user query related to this user
    try {
      LogManagement.logger.d("Start of the method to check if the resume given as parameter has been uploaded to the server." + fileName);

      // Prepare the parameter of the request
      Map<String, String> qParams = {
        'userId': UserInfoManagement.selectedUserId.toString(),
        'fileName': fileName
      };

      // Prepare the option to encode the params
      var url = Uri.https(_baseUrl, 'check_resume_upload', qParams);

      // Send the request to the api server
      var response = await http.get(url,
        headers: {
          HttpHeaders.contentTypeHeader: 'application/json',
        },
      );

      if (response.statusCode == 200) {
        // Checking if the answer of the server allow the client to have the user info
        LogManagement.logger.d("Success to check if the file exists. Here is the answer of the server: " + response.body);
        return response.body.toLowerCase() == "true";
      } else {
        LogManagement.logger.e("Fail to check if the file exists. Response status code: " + response.statusCode.toString());
        return false;
      }
    } on Exception catch (e) {
      LogManagement.logger.e("HttpException: " + e.toString());
      return false;
    }
  }

  Future<bool> sendBackPasswordFromUserMail(String userMail) async {
    // This method will send a message to the server to send the user his password by email because he forgot it
    try {
      LogManagement.logger.d("Start of the method to send back the user password by mail.");

      // Prepare the parameter of the request
      Map<String, String> qParams = {
        'userMail': userMail,
      };

      // Prepare the option to encode the params
      var url = Uri.https(_baseUrl, 'send_back_password', qParams);

      // Send the request to the api server
      var response = await http.post(url,
        body: convert.jsonEncode(qParams),
        headers: {
          HttpHeaders.contentTypeHeader: 'application/json',
        },
        encoding: Encoding.getByName('utf-8'),
      );

      if (response.statusCode == 200) {
        // Checking if the answer of the server allow the client to have the user info
        LogManagement.logger.d("Success to send back the user password by mail. Here is the answer of the server: " + response.body);
        if (response.body == "success") {
          return true;
        } else {
          return false;
        }
      } else {
        LogManagement.logger.e("Fail to send back the user password by mail. Response status code: " + response.statusCode.toString());
      }
    } on Exception catch (e) {
      LogManagement.logger.e("HttpException: " + e.toString());
    }
    return false;
  }

  Future<void> updateUserInfo(String name, String lastName, String email, String phoneNumber, String city, String password) async {
    LogManagement.logger.d("Start of the method to update the user info");

    try {
      // Prepare the parameter of the request
      Map<String, String> qParams = {
        'userName': name,
        'userLastName': lastName,
        'userPhoneNumber': phoneNumber,
        'password': password,
        'userCity': city,
        'userMail': email,
        'userId' : UserInfoManagement.selectedUserId.toString()
      };

      // Prepare the option to encode the params
      var url = Uri.https(_baseUrl, 'update_user_info', qParams);

      // Send the request to the api server
      var response = await http.post(url,
        body: convert.jsonEncode(qParams),
        headers: {
          HttpHeaders.contentTypeHeader: 'application/json',
        },
        encoding: Encoding.getByName('utf-8'),
      );

      if (response.statusCode == 200) {
        // Checking if the answer of the server allow the client to have the user info
        LogManagement.logger.d("Success to update the user info.");
      } else {
        LogManagement.logger.e("Unable to update the user info. Response status code: " + response.statusCode.toString());
      }
    } on Exception catch (e) {
      LogManagement.logger.e("HttpException: " + e.toString());}
  }

  Future<void> updateSearchProfile(SearchProfile searchProfile) async {
    LogManagement.logger.d("Start of the method to update the user search profile.");

    try {
      // Prepare the parameter of the request
      Map<String, String> qParams = {
        'id': searchProfile.id.toString(),
        'searchProfileTitle': searchProfile.searchProfileTitle,
        'searchProfileLocation': searchProfile.searchProfileLocation,
        'searchProfileStatus': searchProfile.searchProfileStatus,
        'resumePath': searchProfile.resumePath,
        'userExperienceCompany': searchProfile.userExperienceCompany,
        'userExperienceTitle' : searchProfile.userExperienceTitle,
        'advancedSearchJson': searchProfile.advancedSearchJson,
      };

      // Prepare the option to encode the params
      var url = Uri.https(_baseUrl, 'update_search_profile', qParams);

      // Send the request to the api server
      var response = await http.post(url,
        body: convert.jsonEncode(qParams),
        headers: {
          HttpHeaders.contentTypeHeader: 'application/json',
        },
        encoding: Encoding.getByName('utf-8'),
      );

      if (response.statusCode == 200) {
        // Checking if the answer of the server allow the client to have the user info
        LogManagement.logger.d("Success to update the search profile id:" + searchProfile.id.toString());
      } else {
        LogManagement.logger.e("Unable to update the search profile. Response status code: " + response.statusCode.toString());
      }
    } on Exception catch (e) {
      LogManagement.logger.e("HttpException: " + e.toString());}
  }

  Future<String> defineRelatedNodeId() async {
    LogManagement.logger.d("Start of the method to update the user search profile.");

    try {
      // Prepare the parameter of the request
      Map<String, String> qParams = {
        'userId': UserInfoManagement.selectedUserId.toString(),
        'hostName': await FileManagement.getWindowsHostname()
      };

      // Prepare the option to encode the params
      var url = Uri.https(_baseUrl, 'define_related_node_id', qParams);

      // Send the request to the api server
      var response = await http.post(url,
        body: convert.jsonEncode(qParams),
        headers: {
          HttpHeaders.contentTypeHeader: 'application/json',
        },
        encoding: Encoding.getByName('utf-8'),
      );

      if (response.statusCode == 200) {
        // Checking if the answer of the server allow the client to have the user info
        LogManagement.logger.d("Success to define the related node id:" + response.body);
        return response.body;
      } else {
        LogManagement.logger.e("Unable to update the search profile. Response status code: " + response.statusCode.toString());
        return "0";
      }
    } on Exception catch (e) {
      LogManagement.logger.e("HttpException: " + e.toString());
      return "0";
    }
  }
}

 */
