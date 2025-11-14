
import 'package:flutter/material.dart';

import '../Menu/CustomNavyBar.dart';
import '../ServerCommunication/ApiServerCommunication.dart';
import 'ParameterScreen.dart';


class TicketFormScreen extends StatefulWidget {
  const TicketFormScreen({Key? key}) : super(key: key);

  @override
  TicketFormScreenState createState() => TicketFormScreenState();
}

class TicketFormScreenState extends State<TicketFormScreen> {
  final formKey = GlobalKey<FormState>();
  final ticketSubjectController = TextEditingController();
  final ticketBodyController = TextEditingController();

  ApiServerCommunication _apiServerCommunication = ApiServerCommunication();

  @override
  void dispose() {
    ticketSubjectController.dispose();
    ticketBodyController.dispose();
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
            Navigator.pushReplacement(
              context,
              PageRouteBuilder(
                pageBuilder: (context, animation1, animation2) => ParameterScreen(),
                transitionDuration: Duration.zero,
                reverseTransitionDuration: Duration.zero,
              ),
            );
          }
        ),
        title: const Text("Demande de support"),
        centerTitle: true,

      ),
      body: Form(
          key: formKey,
          child: ListView(
            children: [
              const Padding(
                padding: EdgeInsets.only(
                  top: 16.0, left: 16.0, right: 16.0, bottom: 8.0),
                  child: Text("Décrivez nous votre problème et nous reviendrons vers vous via votre adresse email de contact.",
                    style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 20
                    ),
        textAlign: TextAlign.center,
      ),

              ),
              Padding(
                padding: const EdgeInsets.only(
                    top: 16.0, left: 16.0, right: 16.0, bottom: 8.0),
                child: TextFormField(
                  controller: ticketSubjectController,
                  decoration: const InputDecoration(
                      labelText: 'Titre du ticket',
                      border: OutlineInputBorder(
                          borderRadius:
                          BorderRadius.all(Radius.circular(20.0)))),
                  validator: (value) {
                    if (value!.isEmpty) {
                      return 'Veuillez renseigner un titre pour le ticket';
                    }
                    return null;
                  },
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(
                    top: 16.0, left: 16.0, right: 16.0, bottom: 16.0),
                child: TextFormField(
                  keyboardType: TextInputType.multiline,
                  minLines: 5,
                  maxLines: 10,
                  controller: ticketBodyController,
                  decoration: const InputDecoration(
                      labelText: 'Description du problème',
                      border: OutlineInputBorder(
                          borderRadius:
                          BorderRadius.all(Radius.circular(20.0)))),
                  validator: (value) {
                    if (value!.isEmpty) {
                      return 'Veuillez renseigner la description du problème';
                    }
                    return null;
                  },
                ),
              ),
              const SizedBox(height: 8.0),
              Center(
                child: ElevatedButton(
                  onPressed: () async{
                    if (formKey.currentState!.validate()) {
                      // Create a snack bar to confirm the user a ticket has been created
                      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Votre requête a été correctement envoyé")));

                      // Sending the ticket to the server with the api
                      _apiServerCommunication.initApiCommunication();
                      _apiServerCommunication.sendTicket(ticketSubjectController.value.text, ticketBodyController.value.text);

                      Navigator.pushReplacement(
                        context,
                        PageRouteBuilder(
                          pageBuilder: (context, animation1, animation2) => const ParameterScreen(),
                          transitionDuration: Duration.zero,
                          reverseTransitionDuration: Duration.zero,
                        ),
                      );
                    }
                  },
                  child: const Text('Soumettre'),
                ),
              )
            ],
          )),
      bottomNavigationBar: const CustomNavyBar(currentIndex: 2),
    );
  }
}
