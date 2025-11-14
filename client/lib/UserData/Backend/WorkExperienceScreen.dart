

import 'package:flutter/material.dart';

import '../../ServerCommunication/ApiServerCommunication.dart';
import '../Frontend/SearchProfileScreen.dart';
import 'SearchProfile.dart';
import 'SearchProfileBox.dart';

class WorkExperienceScreen extends StatefulWidget {
  // This screen will allow to see or modify the value of the work experience title and company
  WorkExperienceScreen({Key? key, required this.searchProfile}) : super(key: key);
  SearchProfile searchProfile;

  @override
  State<WorkExperienceScreen> createState() => _WorkExperienceScreenState(searchProfile: searchProfile);
}

class _WorkExperienceScreenState extends State<WorkExperienceScreen> {
  _WorkExperienceScreenState({required this.searchProfile});
  SearchProfile searchProfile;
  final formKey = GlobalKey<FormState>();
  final searchProfileWorkExperienceTitleController = TextEditingController();
  final searchProfileWorkExperienceCompanyController = TextEditingController();

  ApiServerCommunication _apiServerCommunication = ApiServerCommunication();

  @override
  void dispose() {
    searchProfileWorkExperienceTitleController.dispose();
    searchProfileWorkExperienceCompanyController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final searchProfileWorkExperienceTitleController = TextEditingController(text: searchProfile.userExperienceTitle);
    final searchProfileWorkExperienceControllerController = TextEditingController(text: searchProfile.userExperienceCompany);

    Widget paramsForms =  ListBody(
        children: [
          const Center(
            child: Padding(
              padding: EdgeInsets.all(15.0),
              child: Text("Modifier l'expérience professionnel que vous voulez mettre en avant",
                textAlign: TextAlign.center,
                softWrap: true,
                style: TextStyle(color: Colors.black, fontSize: 20),
              ),
            ),
          ),

          Padding(
            padding: const EdgeInsets.all(8.0),
            child: Container(
              decoration: const BoxDecoration(
                  border: Border.symmetric(
                  )
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  LimitedBox(
                    maxWidth: 180,
                    child: Padding(
                      padding: const EdgeInsets.only(
                          left: 4.0
                      ),
                      child: TextFormField(
                        controller: searchProfileWorkExperienceTitleController,
                        decoration: const InputDecoration(
                            labelText: 'Intitulé du poste',

                            border: OutlineInputBorder(
                                borderRadius:
                                BorderRadius.all(Radius.circular(20.0))
                            )
                        ),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(
                        8.0
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(
                        right: 4.0
                    ),
                    child: LimitedBox(
                      maxWidth: 150,
                      child: TextFormField(
                        controller: searchProfileWorkExperienceControllerController,
                        decoration: const InputDecoration(
                            labelText: "Nom de l'entreprise",
                            border: OutlineInputBorder(
                                borderRadius:
                                BorderRadius.all(Radius.circular(20.0)))),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ]
    );

    Widget confirmButton = Center(
      child: ElevatedButton(
        onPressed: () {
          final snackBar = SnackBar(
            content: const Text('Votre profil de recherche a été modifié'),
            action: SnackBarAction(
              label: 'Annuler',
              onPressed: () {

              },
            ),
          );

          // Inserting the change in Hive box
          SearchProfileBox.box.put(searchProfile.key, searchProfile);

          // Sending the new search profile to the server
          _apiServerCommunication.initApiCommunication();
          _apiServerCommunication.updateSearchProfile(searchProfile);

          // Back to the history screen
          ScaffoldMessenger.of(context).showSnackBar(snackBar);
          Navigator.pushReplacement(
            context,
            PageRouteBuilder(
              pageBuilder: (context, animation1, animation2) => SearchProfileScreen(searchProfile: searchProfile),
              transitionDuration: Duration.zero,
              reverseTransitionDuration: Duration.zero,
            ),

          );
        },
        child: const Text('Confirmer'),

      ),
    );

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () {
            // Redirecting the user to the history screen
            Navigator.pushReplacement(
              context,
              PageRouteBuilder(
                pageBuilder: (context, animation1, animation2) => SearchProfileScreen(searchProfile: searchProfile),
                transitionDuration: Duration.zero,
                reverseTransitionDuration: Duration.zero,
              ),
            );
          },
        ),
        title: Text(searchProfile.searchProfileTitle + " à " + searchProfile.searchProfileLocation),
      ),
      body: Hero(
        tag: "jobOfferTitle" + searchProfile.searchProfileTitle,
        child: ListView(
            children: [
              paramsForms,
              confirmButton
            ]
        ),
      ),
    );
  }
}
