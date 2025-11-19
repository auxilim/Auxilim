/*
import 'package:flutter/material.dart';

import '../../ServerCommunication/ApiServerCommunication.dart';
import 'LoginPageScreen.dart';
import 'RegisterPageScreen.dart';

class ResetPasswordScreen extends StatefulWidget {
  const ResetPasswordScreen({Key? key}) : super(key: key);

  @override
  _ResetPasswordScreenState createState() => _ResetPasswordScreenState();
}

class _ResetPasswordScreenState extends State<ResetPasswordScreen> {
  final formKey = GlobalKey<FormState>();
  final userMailController = TextEditingController();

  @override
  void dispose() {
    userMailController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Container(
        decoration: const BoxDecoration(
          image: DecorationImage(
            image: AssetImage(
              'assets/login.png',
            ),
            fit: BoxFit.cover,
          ),
        ),
        child: Scaffold(
          backgroundColor: Colors.transparent,
          appBar: AppBar(
              title: Row(
                  mainAxisAlignment: MainAxisAlignment.start,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: <Widget>[
                    LimitedBox(
                      child: IconButton(
                        icon: const Icon(Icons.arrow_back, color: Colors.blueAccent),
                        onPressed: () {
                          // Redirecting the user to the history screen
                          Navigator.pushReplacement(context, MaterialPageRoute(builder: (context) => const LoginPageScreen()));
                        },
                      ),
                    ),
                    LimitedBox(
                      maxWidth: 300,
                      child: const Text("  Renvoi du mot de passe"),
                    )

                  ]
              )
          ),
          body: Stack(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.only(
                      top: 30.0,
                    ),
                    child: const Text(
                      'Mot de passe\noublié?',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 40.0,
                      ),
                    ),
                  ),
                ],
              ),
              SingleChildScrollView(
                child: Container(
                  padding: EdgeInsets.only(
                    top: MediaQuery.of(context).size.height * 0.5,
                    left: 35,
                    right: 35,
                  ),
                  child: Column(
                    children: [
                       const Text("Si vous avez oublié votre mot de passe, nous allons vous le renvoyer par mail.",
                           style: TextStyle(fontWeight: FontWeight.bold, fontSize: 20)),
                      const SizedBox(height: 30.0),
                      TextFormField(
                        controller: userMailController,
                        obscureText: false,
                        decoration: InputDecoration(
                          labelText: 'Email',
                          fillColor: Colors.grey.shade100,
                          filled: true,
                          // hintText: 'Password',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10.0),
                          ),
                        ),
                      ),
                      const SizedBox(height: 30.0),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                maximumSize: const Size(170.0, 90.0), backgroundColor: Colors.blue,
                                minimumSize: const Size(170.0, 60.0),
                                shape: const StadiumBorder(),
                              ),
                              onPressed: () async {
                                // A request will be send to the server
                                final ApiServerCommunication apiServerCommunication = ApiServerCommunication();
                                apiServerCommunication.initApiCommunication();

                                // The server might not find the user email address
                                SnackBar snackBar;
                                if (await apiServerCommunication.sendBackPasswordFromUserMail(userMailController.value.text)) {
                                  snackBar = const SnackBar(
                                      content: Text("Votre mot de passe a été envoyé par mail."),
                                      duration: Duration(milliseconds: 3000)
                                  );
                                } else {
                                  snackBar = const SnackBar(
                                      content: Text("Impossible de renvoyer le mot de passe. Vérifiez vos informations."),
                                      duration: Duration(milliseconds: 3000)
                                  );
                                }

                                // Print the snack bar
                                ScaffoldMessenger.of(context).showSnackBar(snackBar);

                              },
                              child: Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                //crossAxisAlignment: CrossAxisAlignment.center,
                                children: const [
                                  Flexible(child: Text('Renvoyez le mot de passe')),
                                  Icon(
                                    Icons.refresh,
                                    color: Colors.white,
                                  ),
                                ],
                              )),
                        ],
                      ),
                      const SizedBox(height: 30.0),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          TextButton(
                            onPressed: () {
                              Navigator.pushReplacement(
                                context,
                                PageRouteBuilder(
                                  pageBuilder: (context, animation1, animation2) => RegisterPageScreen(role: 'user',),
                                  transitionDuration: Duration.zero,
                                  reverseTransitionDuration: Duration.zero,
                                ),
                              );
                            },
                            child: const Text(
                              'Créer un compte',
                              style: TextStyle(color: Colors.blue),
                            ),
                          ),
                          TextButton(
                            onPressed: () {
                              Navigator.pushReplacement(
                                context,
                                PageRouteBuilder(
                                  pageBuilder: (context, animation1, animation2) => LoginPageScreen(),
                                  transitionDuration: Duration.zero,
                                  reverseTransitionDuration: Duration.zero,
                                ),
                              );
                            },
                            child: const Text(
                              'Connexion',
                              style: TextStyle(color: Colors.blue),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

 */
