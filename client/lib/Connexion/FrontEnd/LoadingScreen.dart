import 'package:auxilim_client/Connexion/FrontEnd/RegisterPageScreen.dart';
import 'package:flutter/material.dart';

import 'LoginPageScreen.dart';
import '../../UserData/Backend/UserInfoManagement.dart';
import '../../main.dart';

class LoadingScreen extends StatefulWidget {
  const LoadingScreen({Key? key}) : super(key: key);

  @override
  State<LoadingScreen> createState() => _LoadingScreenState();
}

class _LoadingScreenState extends State<LoadingScreen> {

  @override
  void initState() {
    super.initState();
    chooseNextPageRoute();
  }

  Future<void> chooseNextPageRoute() async {
    await Future.delayed(const Duration(milliseconds: 1500), () {});

    // To check if the user need to create an account, the user id must not be 0
    await UserInfoManagement.init();
    if (UserInfoManagement.id == "0") {
      Navigator.pushReplacement(context, MaterialPageRoute(builder: (context) => const RegisterPageScreen(role: "user")));
    } else {
      Navigator.pushReplacement(context, MaterialPageRoute(builder: (context) => const AuxilimMainWidget()));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          mainAxisAlignment: MainAxisAlignment.center,
          children : const [
                   Padding(
                     padding: EdgeInsets.all(16.0),
                     child: Text("Chargement de l'application",
                  style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
                   ),
            CircularProgressIndicator(
              strokeWidth: 15,
              color: Colors.blueAccent,
            )
          ],
        ),
      ),

    );
  }

}

