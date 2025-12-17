// Imports remain unchanged
import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import '../DeviceManagement/WindowsAuxilimNodeManagement.dart';
import '../Menu/CustomNavyBar.dart';
import '../ServerCommunication/ApiServerCommunication.dart';
import '../UserData/Backend/UserInfoManagement.dart';
import 'ChangeInfoScreen.dart';
import 'HelpScreen.dart';
import 'dart:async';

class ParameterScreen extends StatefulWidget {
  const ParameterScreen({Key? key}) : super(key: key);
  @override
  ParameterScreenState createState() {
    return ParameterScreenState();
  }
}

class ParameterScreenState extends State<ParameterScreen> {
  bool _indeedExpansionListDisplay = true;
  bool _addJobBoardExpanded = false;
  String selectedJobBoard = "Choisir votre job board";
  final _loginController = TextEditingController();
  final _passwordController = TextEditingController();
  final _indeedLoginController = TextEditingController(text: UserInfoManagement.mail);
  final _indeedPasswordController = TextEditingController();
  final _indeedOtpController = TextEditingController();
  bool _linkedinExpansionListDisplay = true;
  final _linkedinLoginController = TextEditingController(text: UserInfoManagement.mail);
  final _linkedinPasswordController = TextEditingController();
  final _linkedinOtpController = TextEditingController();
  Timer? _timer;
  int _counter = 0;

  late dynamic linkedinStatus;
  late dynamic indeedStatus;
  late dynamic linkedinOtp;
  late dynamic indeedOtp;

  // Define a common professional color palette
  final Color primaryColor = const Color(0xFF1565C0); // Bleu principal (deep blue)
  final Color secondaryColor = const Color(0xFF1976D2); // Bleu secondaire (slightly lighter)
  final Color accentColor = const Color(0xFF42A5F5); // Bleu clair pour accents
  final Color borderColor = const Color(0xFF90CAF9); // Bleu clair/gris bleuté pour bordures

  final Color errorColor = const Color(0xFFD32F2F);   // Rouge pour erreurs
  final Color successColor = const Color(0xFF2E7D32); // Vert foncé pour succès
  final Color warningColor = const Color(0xFFF9A825); // Jaune doré pour avertissements

  final Color backgroundColor = const Color(0xFFF5F7FA); // Gris très clair avec teinte bleue
  final Color buttonColor = const Color(0xFF1976D2);     // Boutons bleus cohérents
  final Color buttonTextColor = Colors.white;
  final Color labelTextColor = const Color(0xFF0D47A1);  // Bleu foncé pour les labels


  @override
  void initState() {
    super.initState();
    _refreshIdentifications();

    // Refresh the page every 30 secs
    _timer = Timer.periodic(Duration(seconds: 30), (timer) {
      setState(() {
        _counter++;
      });
    });
  }

  void _refreshIdentifications() {
    setState(() {
      linkedinStatus = UserInfoManagement.getJobBoardStatus("linkedin");
      indeedStatus = UserInfoManagement.getJobBoardStatus("indeed");
      linkedinOtp = UserInfoManagement.getJobBoardOtp("linkedin");
      indeedOtp = UserInfoManagement.getJobBoardOtp("indeed");
    });
  }

  @override
  void dispose() {
    _timer?.cancel(); // Important pour éviter des fuites de mémoire
    super.dispose();
  }

  InputDecoration _inputDecoration(String label) {
    return InputDecoration(
      labelText: label,
      labelStyle: TextStyle(color: labelTextColor),
      fillColor: Colors.transparent,
      filled: true,
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10.0),
        borderSide: BorderSide(color: borderColor),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10.0),
        borderSide: BorderSide(color: primaryColor, width: 2),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10.0),
        borderSide: BorderSide(color: errorColor),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10.0),
        borderSide: BorderSide(color: errorColor, width: 2),
      ),
    );
  }

  Widget defineIndeedConnexionWidget() {
    return Center(
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(children: [
            LimitedBox(
              maxWidth: 180,
              child: TextFormField(
                controller: _indeedLoginController,
                decoration: _inputDecoration('Login/mail Indeed'),
                style: TextStyle(color: labelTextColor),
              ),
            ),
            SizedBox(height: 12),
            LimitedBox(
              maxWidth: 180,
              child: TextFormField(
                controller: _indeedPasswordController,
                decoration: _inputDecoration('Mot de passe Indeed'),
                style: TextStyle(color: labelTextColor),
                obscureText: true,
              ),
            ),
          ]),
          LimitedBox(
            maxWidth: 180,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: buttonColor,
                foregroundColor: buttonTextColor,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10)),
                minimumSize: Size(100, 45),
              ),
              onPressed: () async {
                if (_indeedLoginController.text == "") {
                  var snackBar = SnackBar(
                    content: const Text('Veuillez ajouter votre login de connexion Indeed'),
                    backgroundColor: errorColor,
                  );
                  ScaffoldMessenger.of(context).showSnackBar(snackBar);
                } else {
                  if (_indeedPasswordController.text == "") {
                    _indeedPasswordController.text = "none";
                  }
                  final ApiServerCommunication apiServerCommunication = ApiServerCommunication();
                  UserInfoManagement.updateJobBoard('indeed', {
                    "login": _indeedLoginController.text,
                    "password": _indeedPasswordController.text
                  });
                  WindowsAuxilimNodeManagement windowsAuxilimNodeManagement = WindowsAuxilimNodeManagement();
                  windowsAuxilimNodeManagement.startAuxilimNodeProcess();
                  var snackBar = SnackBar(
                    content: const Text(
                        "Vos informations ont été mises à jour. Il faudra quelques temps pour que l'identification se fasse."),
                    duration: const Duration(milliseconds: 3000),
                    backgroundColor: primaryColor,
                  );
                  ScaffoldMessenger.of(context).showSnackBar(snackBar);
                  _indeedExpansionListDisplay = false;
                  setState(() {});
                }
              },
              child: const Text('Confirmer'),
            ),
          )
        ],
      ),
    );
  }

  Widget defineLinkedinConnexionWidget() {
    return Center(
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(children: [
            LimitedBox(
              maxWidth: 180,
              child: TextFormField(
                controller: _linkedinLoginController,
                decoration: _inputDecoration('Login/mail Linkedin'),
                style: TextStyle(color: labelTextColor),
              ),
            ),
            SizedBox(height: 12),
            LimitedBox(
              maxWidth: 180,
              child: TextFormField(
                controller: _linkedinPasswordController,
                decoration: _inputDecoration('Mot de passe Linkedin'),
                style: TextStyle(color: labelTextColor),
                obscureText: true,
              ),
            ),
          ]),
          LimitedBox(
            maxWidth: 180,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: buttonColor,
                foregroundColor: buttonTextColor,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10)),
                minimumSize: Size(100, 45),
              ),
              onPressed: () async {
                if (_linkedinLoginController.text == "") {
                  var snackBar = SnackBar(
                    content: const Text('Veuillez ajouter votre login de connexion Linkedin'),
                    backgroundColor: errorColor,
                  );
                  ScaffoldMessenger.of(context).showSnackBar(snackBar);
                } else {
                  if (_linkedinPasswordController.text == "") {
                    _linkedinPasswordController.text = "none";
                  }
                  final ApiServerCommunication apiServerCommunication = ApiServerCommunication();
                  UserInfoManagement.updateJobBoard('linkedin', {
                    "login": _indeedLoginController.text,
                    "password": _indeedPasswordController.text
                  });
                  WindowsAuxilimNodeManagement windowsAuxilimNodeManagement = WindowsAuxilimNodeManagement();
                  windowsAuxilimNodeManagement.startAuxilimNodeProcess();
                  var snackBar = SnackBar(
                    content: const Text(
                        "Vos informations ont été mises à jour. Il faudra quelques temps pour que l'identification se fasse."),
                    duration: const Duration(milliseconds: 3000),
                    backgroundColor: primaryColor,
                  );
                  ScaffoldMessenger.of(context).showSnackBar(snackBar);
                  _linkedinExpansionListDisplay = false;
                  setState(() {});
                }
              },
              child: const Text('Confirmer'),
            ),
          )
        ],
      ),
    );
  }

  Widget indeedOtpFieldWidget() {
    return Container(
      decoration: BoxDecoration(
        border: Border.all(width: 2, color: accentColor),
        borderRadius: BorderRadius.circular(10.0),
        color: backgroundColor,
      ),
      child: Padding(
        padding: const EdgeInsets.all(8.0),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            LimitedBox(
              maxWidth: 180,
              child: TextFormField(
                controller: _indeedOtpController,
                decoration: _inputDecoration('Otp Indeed'),
                style: TextStyle(color: labelTextColor),
                validator: (value) {
                  if (value!.isEmpty) {
                    return 'Veuillez renseigner votre otp Indeed.';
                  }
                  return null;
                },
              ),
            ),
            LimitedBox(
              maxWidth: 150,
              child: IconButton(
                icon: Icon(Icons.arrow_forward_ios, color: primaryColor),
                onPressed: () async {
                  UserInfoManagement.updateJobBoard('indeed', {
                    "otp": _indeedOtpController.text,
                    "status": "W"
                  });

                  WindowsAuxilimNodeManagement windowsAuxilimNodeManagement = WindowsAuxilimNodeManagement();
                  windowsAuxilimNodeManagement.startAuxilimNodeProcess();
                  var snackBar = SnackBar(
                    content: const Text(
                        "Vos informations ont été mises à jour. Il faudra quelques temps pour que l'identification se fasse."),
                    duration: const Duration(milliseconds: 3000),
                    backgroundColor: primaryColor,
                  );
                  ScaffoldMessenger.of(context).showSnackBar(snackBar);
                  _indeedExpansionListDisplay = false;
                  setState(() {});
                },
              ),
            )
          ],
        ),
      ),
    );
  }

  Widget linkedinOtpFieldWidget() {
    return Container(
      decoration: BoxDecoration(
        border: Border.all(width: 2, color: accentColor),
        borderRadius: BorderRadius.circular(10.0),
        color: backgroundColor,
      ),
      child: Padding(
        padding: const EdgeInsets.all(8.0),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            LimitedBox(
              maxWidth: 180,
              child: TextFormField(
                controller: _linkedinOtpController,
                decoration: _inputDecoration('Otp Linkedin'),
                style: TextStyle(color: labelTextColor),
                validator: (value) {
                  if (value!.isEmpty) {
                    return 'Veuillez renseigner votre otp Linkedin.';
                  }
                  return null;
                },
              ),
            ),
            LimitedBox(
              maxWidth: 150,
              child: IconButton(
                icon: Icon(Icons.arrow_forward_ios, color: primaryColor),
                onPressed: () async {
                  UserInfoManagement.updateJobBoard('linkedin', {
                    "otp": _indeedOtpController.text,
                    "status": "W"
                  });
                  WindowsAuxilimNodeManagement windowsAuxilimNodeManagement = WindowsAuxilimNodeManagement();
                  windowsAuxilimNodeManagement.startAuxilimNodeProcess();
                  var snackBar = SnackBar(
                    content: const Text(
                        "Vos informations ont été mises à jour. Il faudra quelques temps pour que l'identification se fasse."),
                    duration: const Duration(milliseconds: 3000),
                    backgroundColor: primaryColor,
                  );
                  ScaffoldMessenger.of(context).showSnackBar(snackBar);
                  _linkedinExpansionListDisplay = false;
                  setState(() {});
                },
              ),
            )
          ],
        ),
      ),
    );
  }

  Widget addJobBoardAccount() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // ---- Bouton principal (style moderne) ----
        Padding(
          padding: const EdgeInsets.all(8.0),
          child: Center(
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: buttonColor,
                foregroundColor: buttonTextColor,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
                minimumSize: const Size(230, 45),
              ),
              onPressed: () {
                setState(() {
                  _addJobBoardExpanded = !_addJobBoardExpanded;
                });
              },
              child: const Text("Ajouter un compte job board"),
            ),
          ),
        ),

        const SizedBox(height: 10),

        // ---- Formulaire déplié ----
        if (_addJobBoardExpanded)
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: backgroundColor,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: borderColor, width: 1.2),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // --- Dropdown ---
                DropdownButton<String>(
                  value: selectedJobBoard,
                  isExpanded: true,
                  dropdownColor: Colors.white,
                  style: TextStyle(color: labelTextColor, fontSize: 16),
                  items: const [
                    DropdownMenuItem(
                      value: "Choisir votre job board",
                      child: Text("Choisir votre job board"),
                    ),
                    DropdownMenuItem(
                      value: "Linkedin",
                      child: Text("Linkedin"),
                    ),
                  ],
                  onChanged: (value) {
                    if (value != null) {
                      setState(() {
                        selectedJobBoard = value;
                      });
                    }
                  },
                ),

                const SizedBox(height: 15),

                // --- Login ---
                TextField(
                  controller: _loginController,
                  decoration: InputDecoration(
                    labelText: "Login",
                    labelStyle: TextStyle(color: labelTextColor),
                    border: OutlineInputBorder(
                      borderSide: BorderSide(color: borderColor),
                    ),
                  ),
                ),

                const SizedBox(height: 15),

                // --- Mot de passe ---
                TextField(
                  controller: _passwordController,
                  obscureText: true,
                  decoration: InputDecoration(
                    labelText: "Mot de passe",
                    labelStyle: TextStyle(color: labelTextColor),
                    border: OutlineInputBorder(
                      borderSide: BorderSide(color: borderColor),
                    ),
                  ),
                ),

                const SizedBox(height: 20),

                // --- Row de boutons Annuler / Confirmer ---
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    // ---- Bouton Annuler (gris/bleu clair) ----
                    TextButton(
                      style: TextButton.styleFrom(
                        foregroundColor: secondaryColor,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 20, vertical: 12),
                      ),
                      onPressed: () {
                        setState(() {
                          _addJobBoardExpanded = false;
                          selectedJobBoard = "Choisir votre job board";
                          _loginController.clear();
                          _passwordController.clear();
                        });
                      },
                      child: const Text(
                        "Annuler",
                        style: TextStyle(fontSize: 16),
                      ),
                    ),

                    const SizedBox(width: 10),

                    // ---- Bouton Confirmer (bleu principal) ----
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: primaryColor,
                        foregroundColor: buttonTextColor,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 20, vertical: 12),
                      ),
                      onPressed: () {
                        if (selectedJobBoard == "Choisir votre job board") {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              backgroundColor: warningColor,
                              content: const Text(
                                  'Veuillez sélectionner le bon job board'),
                            ),
                          );
                        } else if (!UserInfoManagement.getJobBoard(selectedJobBoard)!.isEmpty) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                backgroundColor: warningColor,
                                content: const Text(
                                    'Il existe déja une identification de ce type'),
                              ),
                            );
                        } else {
                          UserInfoManagement.addJobBoard(
                            selectedJobBoard,
                            _loginController.text,
                            _passwordController.text,
                          );

                          // Refresh the identifications
                          _refreshIdentifications();

                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              backgroundColor: successColor,
                              content: const Text(
                                  'Le job board a été correctement ajouté'),
                            ),
                          );

                          setState(() {
                            _addJobBoardExpanded = false;
                            selectedJobBoard = "Choisir votre job board";
                            _loginController.clear();
                            _passwordController.clear();
                          });
                        }
                      },
                      child: const Text(
                        "Confirmer",
                        style: TextStyle(fontSize: 16),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
      ],
    );
  }

  Widget defineIndeedIdentificationIssue() {
    if (indeedStatus == null && indeedOtp == null) {
      return SizedBox.shrink(); // Ne rien afficher
    }

    if (indeedOtp != "none") {
      return SingleChildScrollView(
        child: Container(
          child: ExpansionPanelList(
              expansionCallback: (int index, bool isExpanded) {
                setState(() {
                  _indeedExpansionListDisplay = !_indeedExpansionListDisplay;
                });
              },
              children: [
                ExpansionPanel(
                  headerBuilder: (BuildContext context, bool isExpanded) {
                    return ListTile(
                      title: Text('Remplissez le code reçu par mail',
                          style: TextStyle(color: primaryColor)),
                    );
                  },
                  body: indeedOtpFieldWidget(),
                  isExpanded: _indeedExpansionListDisplay,
                  canTapOnHeader: true,
                ),
              ]),
        ),
      );
    } else if (indeedStatus == "F") {
      return SingleChildScrollView(
        child: Container(
          child: ExpansionPanelList(
              expansionCallback: (int index, bool isExpanded) {
                setState(() {
                  _indeedExpansionListDisplay = !_indeedExpansionListDisplay;
                });
              },
              children: [
                ExpansionPanel(
                  headerBuilder: (BuildContext context, bool isExpanded) {
                    return ListTile(
                      title: Text('Identifiants de connexion',
                          style: TextStyle(fontSize: 15, color: primaryColor), maxLines: 1),
                    );
                  },
                  body: defineIndeedConnexionWidget(),
                  isExpanded: _indeedExpansionListDisplay,
                  canTapOnHeader: true,
                ),
              ]),
        ),
      );
    } else if (indeedStatus == "E") {
      return SingleChildScrollView(
        child: Container(
          child: ExpansionPanelList(
              expansionCallback: (int index, bool isExpanded) {
                setState(() {
                  _indeedExpansionListDisplay = !_indeedExpansionListDisplay;
                });
              },
              children: [
                ExpansionPanel(
                  headerBuilder: (BuildContext context, bool isExpanded) {
                    return ListTile(
                      title: Text('Les identifiants de connexion sont erronés',
                          style: TextStyle(fontSize: 15, color: errorColor), maxLines: 1),
                    );
                  },
                  body: defineIndeedConnexionWidget(),
                  isExpanded: _indeedExpansionListDisplay,
                  canTapOnHeader: true,
                ),
              ]),
        ),
      );
    } else {
      return Text("");
    }
  }

  Widget defineLinkedinIdentificationIssue() {
    if (linkedinStatus == null && linkedinOtp == null) {
      return SizedBox.shrink();
    }
    if (linkedinOtp != "none") {
      return SingleChildScrollView(
        child: Container(
          child: ExpansionPanelList(
              expansionCallback: (int index, bool isExpanded) {
                setState(() {
                  _linkedinExpansionListDisplay = !_linkedinExpansionListDisplay;
                });
              },
              children: [
                ExpansionPanel(
                  headerBuilder: (BuildContext context, bool isExpanded) {
                    return ListTile(
                      title: Text('Remplissez le code reçu par mail',
                          style: TextStyle(color: primaryColor)),
                    );
                  },
                  body: linkedinOtpFieldWidget(),
                  isExpanded: _linkedinExpansionListDisplay,
                  canTapOnHeader: true,
                ),
              ]),
        ),
      );
    } else if (linkedinStatus == "F") {
      return SingleChildScrollView(
        child: Container(
          child: ExpansionPanelList(
              expansionCallback: (int index, bool isExpanded) {
                setState(() {
                  _linkedinExpansionListDisplay = !_linkedinExpansionListDisplay;
                });
              },
              children: [
                ExpansionPanel(
                  headerBuilder: (BuildContext context, bool isExpanded) {
                    return ListTile(
                      title: Text('Identifiants de connexion',
                          style: TextStyle(fontSize: 15, color: primaryColor), maxLines: 1),
                    );
                  },
                  body: defineLinkedinConnexionWidget(),
                  isExpanded: _linkedinExpansionListDisplay,
                  canTapOnHeader: true,
                ),
              ]),
        ),
      );
    } else if (linkedinStatus == "E") {
      return SingleChildScrollView(
        child: Container(
          child: ExpansionPanelList(
              expansionCallback: (int index, bool isExpanded) {
                setState(() {
                  _linkedinExpansionListDisplay = !_linkedinExpansionListDisplay;
                });
              },
              children: [
                ExpansionPanel(
                  headerBuilder: (BuildContext context, bool isExpanded) {
                    return ListTile(
                      title: Text('Les identifiants de connexion sont erronés',
                          style: TextStyle(fontSize: 15, color: errorColor), maxLines: 1),
                    );
                  },
                  body: defineLinkedinConnexionWidget(),
                  isExpanded: _linkedinExpansionListDisplay,
                  canTapOnHeader: true,
                ),
              ]),
        ),
      );
    } else {
      return Text("");
    }
  }

  Widget defineIndeedIdentificationIcon(String value) {
    if (value == "S") {
      return FaIcon(FontAwesomeIcons.check, color: successColor);
    } else if (value == "W") {
      return FaIcon(FontAwesomeIcons.hourglassStart, color: warningColor);
    } else {
      return FaIcon(FontAwesomeIcons.xmark, color: errorColor);
    }
  }

  Widget defineLinkedinIdentificationIcon(String value) {
    if (value == "S") {
      return FaIcon(FontAwesomeIcons.check, color: successColor);
    } else if (value == "W") {
      return FaIcon(FontAwesomeIcons.hourglassStart, color: warningColor);
    } else {
      return FaIcon(FontAwesomeIcons.xmark, color: errorColor);
    }
  }

/*
  Widget disconnect_button(Color buttonColor) => Padding(
    padding: const EdgeInsets.all(8.0),
    child: Center(
      child: ElevatedButton(
        style: ElevatedButton.styleFrom(
          backgroundColor: buttonColor,
          foregroundColor: buttonTextColor,
          shape:
          RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          minimumSize: Size(150, 45),
        ),
        onPressed: () async {
          await UserInfoManagement.removeUserJson();
          Navigator.pushReplacement(
            context,
            PageRouteBuilder(
              pageBuilder: (context, animation1, animation2) =>
                  LoginPageScreen(),
              transitionDuration: Duration.zero,
              reverseTransitionDuration: Duration.zero,
            ),
          );
        },
        child: const Text("Déconnexion"),
      ),
    ),
  );

 */

  Widget scheduledTaskButton(Color borderClr, Color iconClr, Color textClr) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Flexible(
          child: Padding(
            padding: const EdgeInsets.all(8.0),
            child: Text(
              "Tache automatisée",
              maxLines: 2,
              textAlign: TextAlign.start,
              style: TextStyle(color: textClr),
            ),
          ),
        ),
        Container(
          decoration: BoxDecoration(
            border: Border.all(width: 2, color: borderClr),
            shape: BoxShape.circle,
            color: backgroundColor,
          ),
          child: TextButton(
              onPressed: () => showDialog<String>(
                context: context,
                builder: (BuildContext context) => AlertDialog(
                  title: const Text("Mise en place de la tache automatisée"),
                  content: const Text(
                      "La recherche et l'envoi de candidature peut se faire sans l'ouverture de l'application. Les actions seront invisibles à l'écran.",
                      textAlign: TextAlign.justify),
                  actions: <Widget>[
                    TextButton(
                      onPressed: () => Navigator.pop(context, 'OK'),
                      child: const Text('OK'),
                    ),
                  ],
                ),
              ),
              child: Icon(Icons.question_mark, color: iconClr)),
        ),
        Checkbox(
          value: UserInfoManagement.scheduledTask?["enabled"] == "y",
          onChanged: (value) {
            setState(() {
              final current = UserInfoManagement.scheduledTask ?? {};

              // On crée un nouveau Map sans toucher aux autres clés (comme interval)
              final updated = {
                ...current,
                "enabled": (value ?? false) ? "y" : "n",
              };

              UserInfoManagement.updateScheduledTask(updated);
            });
          },
        ),
      ],
    );
  }

  Widget helpFormScreenButton(Color buttonClr, Color textClr) => Padding(
    padding: const EdgeInsets.all(8.0),
    child: Center(
      child: ElevatedButton(
        style: ElevatedButton.styleFrom(
          backgroundColor: buttonClr,
          foregroundColor: textClr,
          shape:
          RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          minimumSize: Size(180, 45),
        ),
        onPressed: () {
          Navigator.pushReplacement(
            context,
            PageRouteBuilder(
              pageBuilder: (context, animation1, animation2) =>
                  TicketFormScreen(),
              transitionDuration: Duration.zero,
              reverseTransitionDuration: Duration.zero,
            ),
          );
        },
        child: const Text("Signaler un problème"),
      ),
    ),
  );

  Widget changeInfoButton(Color buttonClr, Color textClr) => Padding(
    padding: const EdgeInsets.all(8.0),
    child: Center(
      child: ElevatedButton(
        style: ElevatedButton.styleFrom(
          backgroundColor: buttonClr,
          foregroundColor: textClr,
          shape:
          RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          minimumSize: Size(230, 45),
        ),
        onPressed: () {
          Navigator.pushReplacement(
            context,
            PageRouteBuilder(
              pageBuilder: (context, animation1, animation2) =>
              const ChangeInfoScreen(),
              transitionDuration: Duration.zero,
              reverseTransitionDuration: Duration.zero,
            ),
          );
        },
        child: const Text("Changer les informations de base"),
      ),
    ),
  );

  /*
  Widget mobileDataParameter(Color textColor) => Row(
    mainAxisAlignment: MainAxisAlignment.spaceBetween,
    children: [
      Flexible(
          child: Padding(
            padding: const EdgeInsets.all(8.0),
            child: Text("Utilisation des données mobile",
                maxLines: 2, textAlign: TextAlign.start, style: TextStyle(color: textColor)),
          )),
      Checkbox(
        value: UserInfoManagement.mobileDataUse,
        onChanged: (value) {
          setState(() {
            UserInfoManagement.mobileDataUse = value ?? false;
            UserInfoManagement.writeUserInfoToJsonFile();
          });
        },
      )
    ],
  );

   */

  Widget parameterWarning(Color bgColor, Color textColor) => Container(
    decoration: BoxDecoration(
      border: Border.all(width: 2, color: errorColor),
      borderRadius: BorderRadius.circular(10.0),
      color: bgColor,
    ),
    child: Padding(
      padding: const EdgeInsets.all(8.0),
      child: Text(
        "Sans profil de recherche actif, impossible de valider la connexion à un job board",
        maxLines: 2,
        textAlign: TextAlign.center,
        style: TextStyle(
          fontSize: 20,
          color: textColor,
        ),
      ),
    ),
  );

 /*
  Widget defineParameterWarning() {
    if (SearchProfileBox.checkValidSearchProfile(UserInfoManagement.selectedUserId)) {
      return const SizedBox.shrink();
    } else {
      return parameterWarning(errorColor.withOpacity(0.15), errorColor);
    }
  }

  */

  Widget buildIdentificationRow({
    required String label,
    required String value,
    required Widget Function(String) iconBuilder,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Flexible(
          child: Padding(
            padding: const EdgeInsets.all(8.0),
            child: Text(
              label,
              maxLines: 2,
              textAlign: TextAlign.start,
              style: const TextStyle(color: Color(0xFF263238)),
            ),
          ),
        ),
        Flexible(
          child: Padding(
            padding: const EdgeInsets.all(8.0),
            child: IconButton(
              icon: iconBuilder(value),
              onPressed: () {},
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: backgroundColor,
      appBar: AppBar(
        backgroundColor: primaryColor,
        title: const Center(child: Text("Paramètres")),
      ),
      body: Center(
        child: SizedBox(
          width: 430,
          height: 600,
          child: ListView(
            shrinkWrap: true,
            children: <Widget>[
              Center(
                child: Padding(
                  padding: const EdgeInsets.all(8.0),
                  child: Text(
                    "Préférences",
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 20,
                      color: primaryColor,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
              Column(
                children: [
                  //defineParameterWarning(),
                  //mobileDataParameter(labelTextColor),
                  scheduledTaskButton(borderColor, primaryColor, labelTextColor),
                  changeInfoButton(buttonColor, buttonTextColor),

                ],
              ),
              Center(
                child: Padding(
                  padding: const EdgeInsets.all(8.0),
                  child: Text(
                    "Identifications",
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 20,
                      color: primaryColor,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
              Column(
                children: [
                  addJobBoardAccount(),
                  if (indeedStatus != null)
                    buildIdentificationRow(
                      label: "Identification Indeed",
                      value: indeedStatus,
                      iconBuilder: defineIndeedIdentificationIcon,
                    ),

                  if (linkedinStatus != null)
                    buildIdentificationRow(
                      label: "Identification Linkedin",
                      value: linkedinStatus,
                      iconBuilder: defineLinkedinIdentificationIcon,
                    ),
                ],
              ),
              Center(
                child: Padding(
                  padding: const EdgeInsets.all(8.0),
                  child: Text(
                    "Aide",
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 20,
                      color: primaryColor,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
              helpFormScreenButton(buttonColor, buttonTextColor),
              //disconnect_button(buttonColor),
            ],
          ),
        ),
      ),
      bottomNavigationBar: const CustomNavyBar(currentIndex: 2),
    );
  }

}
