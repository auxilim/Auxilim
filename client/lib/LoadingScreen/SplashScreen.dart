import 'package:flutter/material.dart';

import '../Connexion/FrontEnd/LoginPageScreen.dart';
import '../UserData/Backend/UserInfoManagement.dart';
import '../main.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({Key? key}) : super(key: key);

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {

  @override
  void initState() {
    super.initState();
    chooseNextPageRoute();
  }

  Future<void> chooseNextPageRoute() async {
    await Future.delayed(const Duration(milliseconds: 1500), () {});
    /*if (await UserInfoManagement.readUserInfoJson()) {
      Navigator.pushReplacement(context, MaterialPageRoute(builder: (context) => const AuxilimMainWidget()));
    } else {
      Navigator.pushReplacement(context, MaterialPageRoute(builder: (context) => const LoginPageScreen()));
    }*/
    Navigator.pushReplacement(context, MaterialPageRoute(builder: (context) => const AuxilimMainWidget()));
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

