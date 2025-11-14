import 'package:flutter/material.dart';

import '../../ServerCommunication/ApiServerCommunication.dart';
import '../../UserData/Backend/UserInfoManagement.dart';
import 'LoginPageScreen.dart';

class RegisterPageScreen extends StatefulWidget {

  const RegisterPageScreen({Key? key, required this.role}) : super(key: key);
  final String role;

  @override
  _RegisterPageScreenState createState() => _RegisterPageScreenState();
}

class _RegisterPageScreenState extends State<RegisterPageScreen> {
  final formKey = GlobalKey<FormState>();
  final userNameController = TextEditingController();
  final userLastNameController = TextEditingController();
  final userPhoneNumberController = TextEditingController();
  final userEmailController = TextEditingController();
  final userPasswordController = TextEditingController();
  final userCityController = TextEditingController();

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
    return SafeArea(
      child: Scaffold(
        appBar: AppBar(
            title: Row(
                mainAxisAlignment: MainAxisAlignment.start,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: <Widget>[
                  LimitedBox(
                    child: IconButton(
                      icon: const Icon(Icons.arrow_back, color: Colors.white),
                      onPressed: () {
                        // Redirecting the user to the history screen
                        Navigator.pushReplacement(context, MaterialPageRoute(builder: (context) => const LoginPageScreen()));
                      },
                    ),
                  ),
                  LimitedBox(
                      maxWidth: 300,
                      child: const Text("       Inscription"),
                  )

                ]
            )
        ),
        body: Container(
                padding: const EdgeInsets.all(10),
                child: Form(
                  key: formKey,
                    child: ListView (

                        children: [
                        Row (
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        children: [
                          Flexible(
                            fit: FlexFit.tight,
                            child: TextFormField(
                              controller: userLastNameController,
                              validator: (value) {
                                if (value == null || value.isEmpty) {
                                  return 'Veuillez renseigner votre nom de famille';
                                } else if (value.length <= 1) {
                                  return "Le nom n'est pas valide";
                                } else {
                                  // This value must be null to be valid
                                  return null;
                                }
                              },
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
                            ),
                          ),
                          const SizedBox(width: 10.0),
                          Flexible(
                            fit: FlexFit.tight,
                            child: TextFormField(
                              controller: userNameController,
                              validator: (value) {
                                if (value == null || value.isEmpty) {
                                  return 'Veuillez renseigner votre prénom';
                                } else if (value.length <= 1) {
                                  return "Le prénom n'est pas valide";
                                } else {
                                  // This value must be null to be valid
                                  return null;
                                }
                              },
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
                            ),
                          ),
                        ],
                      ),

                        const SizedBox(height: 20.0),

                        TextFormField(
                        controller: userEmailController,
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return 'Veuillez renseigner votre email';
                          } else if (value.length <= 1) {
                            return "L'adresse email n'est pas valide";
                          } else {
                            // This value must be null to be valid
                            return null;
                          }
                        },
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
                      ),

                        const SizedBox(height: 20.0),

                        TextFormField(
                        controller: userPhoneNumberController,
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return 'Veuillez renseigner votre numéro de téléphone';
                          } else if (value.length <= 1) {
                            return "Le numéro de téléphone n'est pas valide";
                          } else {
                            // This value must be null to be valid
                            return null;
                          }
                        },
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
                      ),

                        const SizedBox(height: 20.0),

                      TextFormField(
                        controller: userCityController,
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return 'Veuillez renseigner votre ville';
                          } else if (value.length <= 1) {
                            return "La ville n'est pas valide";
                          } else {
                            // This value must be null to be valid
                            return null;
                          }
                        },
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
                      ),

                      const SizedBox(height: 20.0),

                      TextFormField(
                        controller: userPasswordController,
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return 'Veuillez renseigner votre mot de passe';
                          } else if (value.length <= 6) {
                            return "Le mot de passe doit comporter au moins 6 caractères";
                          } else {
                            // This value must be null to be valid
                            return null;
                          }
                        },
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
                      ),

                      const SizedBox(height: 20.0),

                      Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                maximumSize: const Size(170.0, 90.0), backgroundColor: Colors.blue,
                                minimumSize: const Size(10.0, 40.0),
                                shape: const StadiumBorder(),
                              ),
                              onPressed: () async {
                                // Initialisation of the request class object
                                final ApiServerCommunication apiServerCommunication = ApiServerCommunication();
                                apiServerCommunication.initApiCommunication();

                                // Since the register screen can be launched from either user or admin
                                if (widget.role == "user") {
                                  // Sending the request to the server to check if the inscription is valid
                                  if (formKey.currentState!.validate() && await apiServerCommunication.sendInscriptionRequest(
                                      userLastNameController.value.text,
                                      userNameController.value.text,
                                      userEmailController.value.text,
                                      userPhoneNumberController.value.text,
                                      userCityController.value.text,
                                      userPasswordController.value.text,
                                      "user") != 0) {

                                    // Redirect the user to the login page and add snack bar
                                    const snackBar = SnackBar(
                                        content: Text("Votre compte a été crée. Vous pouvez vous connecter"),
                                        duration: Duration(milliseconds: 3000)
                                    );
                                    Navigator.pushReplacement(context, MaterialPageRoute(builder: (context) => const LoginPageScreen()));
                                    ScaffoldMessenger.of(context).showSnackBar(snackBar);
                                  } else {
                                    const snackBar = SnackBar(
                                        content: Text("Impossible de créer le compte."),
                                        duration: Duration(milliseconds: 3000)
                                    );
                                    ScaffoldMessenger.of(context).showSnackBar(snackBar);
                                  }
                                } else if (widget.role == "admin") {
                                  // Sending the request to the server to check if the inscription is valid
                                  bool userToAttachId = await apiServerCommunication.sendInscriptionRequest(
                                      userLastNameController.value.text,
                                      userNameController.value.text,
                                      userEmailController.value.text,
                                      userPhoneNumberController.value.text,
                                      userCityController.value.text,
                                      userPasswordController.value.text,
                                      "user");

                                  if (formKey.currentState!.validate() && userToAttachId != 0) {

                                    // Send a request to the server to attach the user to the admin account
                                    // String newRelatedUserId = await apiServerCommunication.attachUserToAdminAccount(UserInfoManagement.userId, userToAttachId);
                                    String newRelatedUserId = "";

                                    // Update the value of relatedUserId
                                    UserInfoManagement.relatedUserId = newRelatedUserId;
                                    UserInfoManagement.writeUserInfoToJsonFile();
                                    await UserInfoManagement.init();

                                    // Redirect the user to the login page and add snack bar
                                    const snackBar = SnackBar(
                                        content: Text("Le compte utilisateur a été crée et rattaché à votre compte."),
                                        duration: Duration(milliseconds: 3000)
                                    );
                                    Navigator.pushReplacement(context, MaterialPageRoute(builder: (context) => const LoginPageScreen()));
                                    ScaffoldMessenger.of(context).showSnackBar(snackBar);
                                  } else {
                                    const snackBar = SnackBar(
                                        content: Text("Impossible de créer le compte."),
                                        duration: Duration(milliseconds: 3000)
                                    );
                                    ScaffoldMessenger.of(context).showSnackBar(snackBar);
                                  }
                                }

                              },
                              child: Row(
                                mainAxisAlignment:
                                MainAxisAlignment.spaceBetween,
                                //crossAxisAlignment: CrossAxisAlignment.center,
                                children: const [
                                  Text('Confirmer'),
                                  Icon(
                                    Icons.content_paste_rounded,
                                    color: Colors.white,
                                  ),
                                ],
                              )),
                        ],
                      ),
                  ]
                  )
                )
              )
      )
    );
  }
}
