
import 'dart:io';

import 'package:flutter/material.dart';
import '../../DeviceManagement/FileManagement.dart';
import '../../DeviceManagement/LogManagement.dart';
import '../../Menu/CustomNavyBar.dart';
import '../../ServerCommunication/ApiServerCommunication.dart';
import '../Backend/SearchProfile.dart';
import '../Backend/SearchProfileBox.dart';
import '../Backend/UserInfoManagement.dart';
import 'HistoryScreen.dart';


class ProfileCreationFormScreen extends StatefulWidget {
  const ProfileCreationFormScreen({Key? key}) : super(key: key);

  @override
  ProfileCreationFormScreenState createState() => ProfileCreationFormScreenState();
}



class ProfileCreationFormScreenState extends State<ProfileCreationFormScreen> {
  // Controllers
  final formKey = GlobalKey<FormState>();
  final searchProfileJobTitleController = TextEditingController();
  final searchProfileJobLocationController = TextEditingController();
  final searchProfileWorkExperienceTitle = TextEditingController();
  final searchProfileWorkExperienceCompany = TextEditingController();

  // Custom classes
  final ApiServerCommunication apiServerCommunication = ApiServerCommunication();

  // Search profile
  String cvPath = "Aucun";
  bool automaticAppliance = false;
  String searchProfileStatus = "E";

  // Search profile advanced search
  String _jobDistanceValue = "25";
  String _jobStatusValue = "all";
  bool _advancedOptionsDisplay = false;

  @override
  void dispose() {
    searchProfileJobTitleController.dispose();
    searchProfileJobLocationController.dispose();
    searchProfileWorkExperienceTitle.dispose();
    searchProfileWorkExperienceCompany.dispose();
    super.dispose();
  }

  Widget defineAdvancedOptionsDropDown() {

    // Adding the default value of the distance job option
    List<DropdownMenuItem<String>> jobDistanceItems = [];
    jobDistanceItems.add(DropdownMenuItem(value: "5", child: Text("5km")));
    jobDistanceItems.add(DropdownMenuItem(value: "10", child: Text("10km")));
    jobDistanceItems.add(DropdownMenuItem(value: "15", child: Text("15km")));
    jobDistanceItems.add(DropdownMenuItem(value: "25", child: Text("25km")));
    jobDistanceItems.add(DropdownMenuItem(value: "35", child: Text("35km")));
    jobDistanceItems.add(DropdownMenuItem(value: "50", child: Text("50km")));
    jobDistanceItems.add(DropdownMenuItem(value: "100", child: Text("100km")));

    // Adding the default value of the job status option
    List<DropdownMenuItem<String>> jobStatusItems = [];
    jobStatusItems.add(DropdownMenuItem(value: "all", child: Text("Tout")));
    jobStatusItems.add(DropdownMenuItem(value: "CDI", child: Text("CDI")));
    jobStatusItems.add(DropdownMenuItem(value: "Temps plein", child: Text("Temps plein")));
    jobStatusItems.add(DropdownMenuItem(value: "Intérim", child: Text("Intérim")));
    jobStatusItems.add(DropdownMenuItem(value: "CDD", child: Text("CDD")));
    jobStatusItems.add(DropdownMenuItem(value: "Apprentissage", child: Text("Apprentissage")));
    jobStatusItems.add(DropdownMenuItem(value: "Contrat pro", child: Text("Contrat pro")));
    jobStatusItems.add(DropdownMenuItem(value: "Temps partiel", child: Text("Temps partiel")));
    jobStatusItems.add(DropdownMenuItem(value: "Stage", child: Text("Stage")));
    jobStatusItems.add(DropdownMenuItem(value: "Freelance/Indépendant", child: Text("Freelance/Indépendant")));

    return Center(
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Padding(
                  padding: const EdgeInsets.all(15.0),
                  child: Text("Distance de recherche"),
              ),
              Container(
                width: 250,
                padding: const EdgeInsets.symmetric(vertical: 5, horizontal: 15),

                child: DropdownButton<String>(
                  dropdownColor: Colors.white,
                  focusColor: Colors.white,
                  alignment: AlignmentDirectional.center,
                  borderRadius: BorderRadius.circular(15),
                  isExpanded: true,
                  onChanged: (newValue) {
                    setState(() {
                      _jobDistanceValue = newValue!;
                    });
                  },
                  value: _jobDistanceValue,
                  items: jobDistanceItems,
                ),
              ),
            ],
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Padding(
                  padding: const EdgeInsets.all(15.0),
                  child: Text("Type de poste"),
              ),
              Container(
                width: 250,
                padding: const EdgeInsets.symmetric(vertical: 5, horizontal: 15),

                child: DropdownButton<String>(
                  dropdownColor: Colors.white,
                  focusColor: Colors.white,
                  alignment: AlignmentDirectional.center,
                  borderRadius: BorderRadius.circular(15),
                  isExpanded: true,
                  onChanged: (newValue) {
                    setState(() {
                      _jobStatusValue = newValue!;
                    });
                  },
                  value: _jobStatusValue,
                  items: jobStatusItems,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget advancedOptionsWidget() {
    return ExpansionPanelList(
      expansionCallback: (int index, bool isExpanded) {
        setState(() {
          if (_advancedOptionsDisplay) {
            _advancedOptionsDisplay = false;
          } else {
            _advancedOptionsDisplay = true;
          }
        });
      },
      children: [
        ExpansionPanel(
          headerBuilder: (BuildContext context, bool isExpanded) {
            return ListTile(
              title: Text('Options avancées'),
            );
          },
          body: defineAdvancedOptionsDropDown(),
          isExpanded: _advancedOptionsDisplay,
        ),
      ]

    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () {
            // Redirecting the user to the Job Search form screen
            Navigator.pushReplacement(
              context,
              PageRouteBuilder(
                pageBuilder: (context, animation1, animation2) => const JobOfferHistoryScreen(),
                transitionDuration: Duration.zero,
                reverseTransitionDuration: Duration.zero,
              ),
            );
          },
        ),
        title: const Text('Nouveau Profil de recherche'),
      ),
      body: Form(
          key: formKey,
          child: ListView(
            children: [
              Padding(
                padding: const EdgeInsets.only(
                    top: 16.0, left: 16.0, right: 16.0, bottom: 8.0),
                child: TextFormField(
                  controller: searchProfileJobTitleController,
                  decoration: const InputDecoration(
                      labelText: 'Poste recherché',
                      border: OutlineInputBorder(
                          borderRadius:
                          BorderRadius.all(Radius.circular(20.0))
                      )
                  ),
                  validator: (value) {
                    if (value!.isEmpty) {
                      return 'Veuillez renseigner un intitulé de poste';
                    }
                    return null;
                  },
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(
                    top: 16.0, left: 16.0, right: 16.0, bottom: 8.0),
                child: TextFormField(
                  controller: searchProfileJobLocationController,
                  decoration: const InputDecoration(
                      labelText: 'Lieu',
                      border: OutlineInputBorder(
                          borderRadius:
                          BorderRadius.all(Radius.circular(20.0))
                      )
                  ),
                  validator: (value) {
                    if (value!.isEmpty) {
                      return 'Veuillez renseigner un lieu de poste';
                    }
                    return null;
                  },
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(
                    top: 16.0, left: 16.0, right: 16.0, bottom: 8.0),
                child: TextFormField(
                  controller: searchProfileWorkExperienceTitle,
                  decoration: const InputDecoration(
                      labelText: 'Titre expérience professionnelle (optionnel)',
                      border: OutlineInputBorder(
                          borderRadius:
                          BorderRadius.all(Radius.circular(20.0))
                      )
                  ),
                  validator: (value) {
                    return null;
                  },
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(
                    top: 16.0, left: 16.0, right: 16.0, bottom: 8.0),
                child: TextFormField(
                  controller: searchProfileWorkExperienceCompany,
                  decoration: const InputDecoration(
                      labelText: 'Entreprise expérience professionnelle (optionnel)',
                      border: OutlineInputBorder(
                          borderRadius:
                          BorderRadius.all(Radius.circular(20.0))
                      )
                  ),
                  validator: (value) {
                    return null;
                  },
                ),
              ),
              Container(
                padding: const EdgeInsets.only(
                    top: 16.0, left: 8.0, right: 8.0, bottom: 8.0),
                child: ElevatedButton(
                  onPressed: () async {
                    if (formKey.currentState!.validate()) {
                      cvPath = await FileManagement.selectFile();
                    }
                  },

                  child: const Text('Ajouter un CV'),

                ),
              ),
              SingleChildScrollView(
                child: Container(
                  child: advancedOptionsWidget(),
                ),
              ),

              Padding(
                padding: const EdgeInsets.all(8.0),
                child: CheckboxListTile(
                  title: const Text("Postuler automatiquement", textAlign: TextAlign.start),
                  value: automaticAppliance,
                  onChanged: (value) {
                    setState(() {
                      if (automaticAppliance){
                        automaticAppliance = false;
                      }
                      else {
                        automaticAppliance = true;
                      }
                    });
                  },
                ),
              ),
              const SizedBox(height: 8.0),
              Center(
                child: ElevatedButton(
                  onPressed: () async {
                    if (formKey.currentState!.validate()) {
                      // Since the id of the search profile need to receive from the server, a request will be sent to the server before creating locally
                      apiServerCommunication.initApiCommunication();

                      // Create the json with the advanced options
                      String advancedSearchJson = "{\"job_distance\":\"" + _jobDistanceValue + "\", \"job_status\":\"" + _jobStatusValue + "\"}";
                      LogManagement.logger.d("This is the advanced search json: " + advancedSearchJson);

                      // Determine the status of the search profile depending on if the search profile is valid or not
                      if (automaticAppliance) {
                        searchProfileStatus = "O";
                      } else {
                        searchProfileStatus = "I";
                      }

                      // Send the resume to the server
                      if (cvPath != "Aucun") {
                        apiServerCommunication.uploadResumeFile(File(cvPath), FileManagement.getFilenameFromFullPath(cvPath));

                        // Send the search profile to the server
                        int newSearchProfileId = await apiServerCommunication.sendSearchProfile(searchProfileJobTitleController.value.text, searchProfileJobLocationController.value.text, FileManagement.getFilenameFromFullPath(cvPath), searchProfileWorkExperienceTitle.value.text, searchProfileWorkExperienceCompany.value.text, advancedSearchJson, searchProfileStatus);

                        // Create a new entry in the database of SearchProfile Object
                        SearchProfile searchProfile = SearchProfile(
                            newSearchProfileId,
                            UserInfoManagement.selectedUserId,
                            searchProfileJobTitleController.value.text,
                            searchProfileJobLocationController.value.text,
                            searchProfileStatus,
                            FileManagement.getFilenameFromFullPath(cvPath),
                            searchProfileWorkExperienceCompany.value.text,
                            searchProfileWorkExperienceTitle.value.text,
                            advancedSearchJson
                        );

                        // Adding the profile if it does not exists
                        SearchProfileBox.safeSearchProfileInsertion(searchProfile);

                        // Redirecting to the SearchProfileScreen
                        Navigator.pushReplacement(
                          context,
                          PageRouteBuilder(
                            pageBuilder: (context, animation1, animation2) => const JobOfferHistoryScreen(),
                            transitionDuration: Duration.zero,
                            reverseTransitionDuration: Duration.zero,
                          ),
                        );
                        // Print the snack bar
                        const snackBar = SnackBar(
                          content: Text('Le profil a été correctement ajouté'),
                        );
                        ScaffoldMessenger.of(context).showSnackBar(snackBar);
                      } else {
                        // Print the snack bar
                        const snackBar = SnackBar(
                          content: Text('Le CV est indispensable pour la création du profil'),
                        );
                        ScaffoldMessenger.of(context).showSnackBar(snackBar);
                      }

                    }
                  },
                  child: const Text('Confirmer'),
                ),
              )
            ],
          )),
      bottomNavigationBar: const CustomNavyBar(currentIndex: 0),
    );
  }
}
