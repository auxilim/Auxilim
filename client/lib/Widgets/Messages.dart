

import 'package:flutter/material.dart';

class Messages {

  static Widget getNoApplianceQuestionMessage() {
    // This method will return the error message that will tell the user the issue is on the server side

    return Column(
        children: const [
          Center(
            child: Padding(
                padding: EdgeInsets.all(8.0),
                child: Image(image: AssetImage('../assets/images/surveillance.png')
                )
            ),
          ),
          Center(
            child: Padding(
              padding: EdgeInsets.all(8.0),
              child: Text("Il y n'y a pas de question des employeurs pour l'instant..",
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 20, )
              ),
            ),
          ),
        ]

    );

  }

  static Widget getServerError() {
    // This method will return the error message that will tell the user the issue is on the server side

    return Scaffold(
        body: Column(
          children: const [
            Center(
              child: Padding(
                padding: EdgeInsets.all(8.0),
                child: Image(image: AssetImage('../assets/images/internal_server_error.png')
                )
              ),
            ),
            Center(
              child: Padding(
                padding: EdgeInsets.all(8.0),
                child: Text("Il y a un problème de communication avec le serveur..",
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 20, )
                ),
              ),
            ),
            Padding(
              padding: EdgeInsets.all(8.0),
              child: Text("Merci de réessayer plus tard. ",
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 20)
              ),
            )
          ]

        )
    );
  }

  static Widget getNoProfileMessage() {
    // This method will return a message telling there is no job offer related to the research
    return  Column(
            children: const [
              Center(
                child: Padding(
                  padding: EdgeInsets.all(8.0),
                  child: Image(image: AssetImage('../assets/images/Brazuca_Planning.png')

                ),
              ),
              ),
              Center(
                child: Padding(
                    padding: EdgeInsets.all(8.0),
                  child: Text("Cliquer sur \"Ajouter un profil\" pour commencer",
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 20),
                    textAlign: TextAlign.center,
                  ),
                    ),
                ),
            ]
        );
  }
}