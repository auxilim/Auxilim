import 'package:flutter/material.dart';

import '../../UserData/Frontend/HomeScreen.dart';
import '../../UserData/Backend/UserInfoManagement.dart';

const primaryColor = Color(0xFF1976D2);
const primaryVariant = Color(0xFF0D47A1);
const secondaryColor = Color(0xFFFFB300);
const secondaryVariant = Color(0xFFFF8F00);
const backgroundColor = Color(0xFFF5F5F5);
const surfaceColor = Color(0xFFFFFFFF);
const textPrimary = Color(0xFF212121);
const textSecondary = Color(0xFF757575);
const successColor = Color(0xFF388E3C);
const errorColor = Color(0xFFD32F2F);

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
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _showStartupDialog();
    });
  }

  void _showStartupDialog() {
    showDialog(
      context: context,
      barrierDismissible: false, // empêche de fermer en cliquant dehors
      builder: (context) {
        return AlertDialog(
          title: const Text("Information"),
          content: const Text("Auxilim est une application de recherche d'emploi open source. Toutes vos infos personnelles restent sur votre ordinateur. "),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(context).pop(); // ferme la popup
              },
              child: const Text("Continuer"),
            ),
          ],
        );
      },
    );
  }

  InputDecoration _buildInputDecoration(String label) {
    return InputDecoration(
      labelText: label,
      filled: true,
      fillColor: surfaceColor,
      labelStyle: TextStyle(color: textSecondary),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide.none,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: backgroundColor,
      appBar: AppBar(
        title: const Text(
          "Inscription",
          style: TextStyle(color: surfaceColor),
        ),
        backgroundColor: primaryColor,
        elevation: 2,
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 30),
        child: Card(
          color: surfaceColor,
          elevation: 5,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Form(
              key: formKey,
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: userLastNameController,
                          decoration: _buildInputDecoration("Nom"),
                          validator: (value) {
                            if (value == null || value.isEmpty) return 'Veuillez renseigner votre nom';
                            if (value.length <= 1) return "Nom invalide";
                            return null;
                          },
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextFormField(
                          controller: userNameController,
                          decoration: _buildInputDecoration("Prénom"),
                          validator: (value) {
                            if (value == null || value.isEmpty) return 'Veuillez renseigner votre prénom';
                            if (value.length <= 1) return "Prénom invalide";
                            return null;
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 15),
                  TextFormField(
                    controller: userEmailController,
                    decoration: _buildInputDecoration("Email"),
                    keyboardType: TextInputType.emailAddress,
                    validator: (value) {
                      if (value == null || value.isEmpty) return 'Veuillez renseigner votre email';
                      if (!value.contains('@')) return 'Email invalide';
                      return null;
                    },
                  ),
                  const SizedBox(height: 15),
                  TextFormField(
                    controller: userPhoneNumberController,
                    decoration: _buildInputDecoration("Téléphone"),
                    keyboardType: TextInputType.phone,
                    validator: (value) {
                      if (value == null || value.isEmpty) return 'Veuillez renseigner votre numéro';
                      return null;
                    },
                  ),
                  const SizedBox(height: 15),
                  TextFormField(
                    controller: userCityController,
                    decoration: _buildInputDecoration("Ville"),
                    validator: (value) {
                      if (value == null || value.isEmpty) return 'Veuillez renseigner votre ville';
                      return null;
                    },
                  ),
                  const SizedBox(height: 15),
                  TextFormField(
                    controller: userPasswordController,
                    decoration: _buildInputDecoration("Mot de passe"),
                    obscureText: true,
                    validator: (value) {
                      if (value == null || value.isEmpty) return 'Veuillez renseigner votre mot de passe';
                      if (value.length <= 6) return 'Le mot de passe doit faire au moins 6 caractères';
                      return null;
                    },
                  ),
                  const SizedBox(height: 25),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      icon: const Icon(Icons.person_add),
                      label: const Text("Confirmer"),
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 15),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(30),
                        ),
                        backgroundColor: primaryColor,
                        foregroundColor: surfaceColor,
                      ),
                      onPressed: () async {
                        if (formKey.currentState!.validate()) {
                          UserInfoManagement.setElement("id", "1");
                          UserInfoManagement.setElement("name", userNameController.value.text);
                          UserInfoManagement.setElement("lastname", userLastNameController.value.text);
                          UserInfoManagement.setElement("mail", userEmailController.value.text);
                          UserInfoManagement.setElement("phone_number", userPhoneNumberController.value.text);
                          UserInfoManagement.setElement("city", userCityController.value.text);

                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                widget.role == "admin"
                                    ? "Compte utilisateur créé et rattaché"
                                    : "Compte créé avec succès",
                                style: TextStyle(color: surfaceColor),
                              ),
                              backgroundColor: successColor,
                              duration: const Duration(seconds: 2),
                            ),
                          );

                          Navigator.pushReplacement(
                              context,
                              MaterialPageRoute(builder: (context) => const HomeScreen()));
                        }
                      },
                    ),
                  )
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
