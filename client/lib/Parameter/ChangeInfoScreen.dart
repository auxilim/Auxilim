
import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

import '../ServerCommunication/ApiServerCommunication.dart';
import '../UserData/Backend/UserInfoManagement.dart';
import 'ParameterScreen.dart';

class ChangeInfoScreen extends StatefulWidget {
  // This screen will be the place for the user to change the basic info
  const ChangeInfoScreen({Key? key}) : super(key: key);

  @override
  State<ChangeInfoScreen> createState() => _ChangeInfoScreenState();
}

class _ChangeInfoScreenState extends State<ChangeInfoScreen> {
  final formKey = GlobalKey<FormState>();
  final userNameController = TextEditingController(text: UserInfoManagement.userName);
  final userLastNameController = TextEditingController(text: UserInfoManagement.userLastName);
  final userPhoneNumberController = TextEditingController(text: UserInfoManagement.userPhoneNumber);
  final userEmailController = TextEditingController(text: UserInfoManagement.userMail);
  final userPasswordController = TextEditingController();
  final userCityController = TextEditingController(text: UserInfoManagement.userCity);

  @override
  void dispose() {
    userNameController.dispose();
    userLastNameController.dispose();
    userPhoneNumberController.dispose();
    userEmailController.dispose();
    userPasswordController.dispose();
    userCityController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.blue,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () {
            // Redirecting the user to the Job Search form screen
            Navigator.pushReplacement(
              context,
              PageRouteBuilder(
                pageBuilder: (context, animation1, animation2) => const ParameterScreen(),
                transitionDuration: Duration.zero,
                reverseTransitionDuration: Duration.zero,
              ),
            );
          },
        ),
        title: const Text("Mise à jour des informations"),
        ),
      body:  Form(
          key: formKey,
          child: Container(
          decoration: const BoxDecoration(
          image: DecorationImage(
            image: AssetImage('assets/images/page_blanche.png'),
            fit: BoxFit.cover,
            ),
          ),
          child: Stack(
          clipBehavior: Clip.antiAlias,
            children: [
            SingleChildScrollView(
              padding: const EdgeInsets.only(bottom: 150.0),
              child: Container(
                padding: const EdgeInsets.all(10),
                child: Column(
                  children: [
                    Row (
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Flexible(
                          fit: FlexFit.tight,
                            child: TextFormField(
                                controller: userLastNameController,
                                decoration: InputDecoration(
                                  labelText: 'Nom',
                                  fillColor: Colors.transparent,
                                  filled: true,
                                  border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(10.0),
                                      borderSide: const BorderSide(
                                        color: Colors.white,
                                      )),
                                ),
                                validator: (value) {
                                  if (value!.isEmpty) {
                                    return 'Veuillez renseigner un nom.';
                                  }
                                  return null;
                                },
                              ),
                            ),
                        Flexible(
                          fit: FlexFit.tight,
                            child: TextFormField(
                              controller: userNameController,
                              decoration: InputDecoration(
                                fillColor: Colors.transparent,
                                filled: true,
                                labelText: 'Prénom',
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(10.0),
                                  borderSide: const BorderSide(
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                              validator: (value) {
                                if (value!.isEmpty) {
                                  return 'Veuillez renseigner un prénom.';
                                }
                                return null;
                              },
                            ),
                          ),
                      ],
                    ),

                    const SizedBox(height: 20.0),
                    TextFormField(
                      controller: userEmailController,
                      decoration: InputDecoration(
                        fillColor: Colors.transparent,
                        filled: true,
                        labelText: 'Email',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10.0),
                          borderSide: const BorderSide(
                            color: Colors.white,
                          ),
                        ),
                      ),
                      validator: (value) {
                        if (value!.isEmpty) {
                          return 'Veuillez renseigner un email.';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 20.0),
                    TextFormField(
                      controller: userPhoneNumberController,
                      decoration: InputDecoration(
                        fillColor: Colors.transparent,
                        filled: true,
                        labelText: 'Téléphone',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10.0),
                          borderSide: const BorderSide(
                            color: Colors.white,
                          ),
                        ),
                      ),
                      validator: (value) {
                        if (value!.isEmpty) {
                          return 'Veuillez renseigner un numéro de téléphone.';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 20.0),
                    TextFormField(
                      controller: userCityController,
                      decoration: InputDecoration(
                        fillColor: Colors.transparent,
                        filled: true,
                        labelText: 'Ville',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10.0),
                          borderSide: const BorderSide(
                            color: Colors.white,
                          ),
                        ),
                      ),
                      validator: (value) {
                        if (value!.isEmpty) {
                          return 'Veuillez renseigner une ville.';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 20.0),
                    TextFormField(
                      controller: userPasswordController,
                      obscureText: true,
                      decoration: InputDecoration(
                        fillColor: Colors.transparent,
                        filled: true,
                        labelText: 'Mot de passe',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10.0),
                          borderSide: const BorderSide(
                            color: Colors.white,
                          ),
                        ),
                      ),
                      validator: (value) {
                        if (value!.isEmpty) {
                          return 'Veuillez renseigner un mot de passe.';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 20.0),
                  ],
                ),
              ),
            ),
          ],
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        label: const Text("Confirmer"),
        onPressed: () async {

          if (formKey.currentState!.validate()) {
            // Change the user info in the json file
            UserInfoManagement.userName = userNameController.value.text;
            UserInfoManagement.userLastName = userLastNameController.value.text;
            UserInfoManagement.userMail = userEmailController.value.text;
            UserInfoManagement.userPhoneNumber = userPhoneNumberController.value.text;
            UserInfoManagement.userCity = userCityController.value.text;
            UserInfoManagement.writeUserInfoToJsonFile();

            // Send a request to the server to update the user information
            final ApiServerCommunication apiServerCommunication = ApiServerCommunication();
            apiServerCommunication.initApiCommunication();

            await apiServerCommunication.updateUserInfo(
                userNameController.value.text,
                userLastNameController.value.text,
                userEmailController.value.text,
                userPhoneNumberController.value.text,
                userCityController.value.text,
                userPasswordController.value.text);

            // Redirect the user to the login page and add snack bar
            const snackBar = SnackBar(
                content: Text("Vos informations ont été mises à jour."),
                duration: Duration(milliseconds: 3000)
            );
            Navigator.pushReplacement(
              context,
              PageRouteBuilder(
                pageBuilder: (context, animation1, animation2) => const ParameterScreen(),
                transitionDuration: Duration.zero,
                reverseTransitionDuration: Duration.zero,
              ),
            );
            ScaffoldMessenger.of(context).showSnackBar(snackBar);
          }


        },
        icon: const FaIcon(FontAwesomeIcons.check, color: Colors.green),
      ),
    );
  }
}
