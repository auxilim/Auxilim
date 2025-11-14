// Imports remain unchanged
import 'package:auxilim_client/UserData/Backend/SearchProfileBox.dart';
import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import '../Connexion/FrontEnd/LoginPageScreen.dart';
import '../DeviceManagement/WindowsAuxilimNodeManagement.dart';
import '../Menu/CustomNavyBar.dart';
import '../ServerCommunication/ApiServerCommunication.dart';
import '../UserData/Backend/UserInfoManagement.dart';
import 'AuthentificationListener.dart';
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
  final _indeedLoginController = TextEditingController(text: UserInfoManagement.userMail);
  final _indeedPasswordController = TextEditingController();
  final _indeedOtpController = TextEditingController();
  bool _linkedinExpansionListDisplay = true;
  final _linkedinLoginController = TextEditingController(text: UserInfoManagement.userMail);
  final _linkedinPasswordController = TextEditingController();
  final _linkedinOtpController = TextEditingController();
  Timer? _timer;
  int _counter = 0;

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
    // Refresh the page every 30 secs
    _timer = Timer.periodic(Duration(seconds: 30), (timer) {
      setState(() {
        _counter++;
      });
    });
  }

  @override
  void dispose() {
    _timer?.cancel(); // Important pour éviter des fuites de mémoire
    super.dispose();
  }

  Future<void> updateJobBoardIdentification() async {
    await Authentificationlistener.getIndeedIdentification();
    await Authentificationlistener.getLinkedinIdentification();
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
                  await apiServerCommunication.initApiCommunication();
                  await apiServerCommunication.setJobBoardCredentials(
                      _indeedLoginController.text, _indeedPasswordController.text, 'indeed');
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
                  await apiServerCommunication.initApiCommunication();
                  await apiServerCommunication.setJobBoardCredentials(
                      _linkedinLoginController.text, _linkedinPasswordController.text, 'linkedin');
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
                  final ApiServerCommunication apiServerCommunication = ApiServerCommunication();
                  await apiServerCommunication.initApiCommunication();
                  await apiServerCommunication.setJobBoardOtpForUserId(_indeedOtpController.text, 'indeed');
                  await apiServerCommunication.setIndeedStatusForUserId("W");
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
                  final ApiServerCommunication apiServerCommunication = ApiServerCommunication();
                  await apiServerCommunication.initApiCommunication();
                  await apiServerCommunication.setJobBoardOtpForUserId(_linkedinOtpController.text, 'linkedin');
                  await apiServerCommunication.setIndeedStatusForUserId("W");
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

  Widget defineIndeedIdentificationIssue() {
    if (Authentificationlistener.indeedOtpDisplayNotifier.value) {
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
    } else if (Authentificationlistener.indeedIdentificationNotifier.value == "F") {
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
    } else if (Authentificationlistener.indeedIdentificationNotifier.value == "E") {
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
    if (Authentificationlistener.linkedinOtpDisplayNotifier.value) {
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
    } else if (Authentificationlistener.linkedinIdentificationNotifier.value == "F") {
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
    } else if (Authentificationlistener.linkedinIdentificationNotifier.value == "E") {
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
          value: UserInfoManagement.scheduledTask,
          onChanged: (value) {
            setState(() {
              UserInfoManagement.scheduledTask = value ?? false;
              UserInfoManagement.writeUserInfoToJsonFile();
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

  Widget defineParameterWarning() {
    if (SearchProfileBox.checkValidSearchProfile(UserInfoManagement.selectedUserId)) {
      return const SizedBox.shrink();
    } else {
      return parameterWarning(errorColor.withOpacity(0.15), errorColor);
    }
  }

  Widget buildIdentificationRow({
    required String label,
    required ValueNotifier<String> notifier,
    required Widget Function(String) iconBuilder,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Flexible(
          child: Padding(
            padding: EdgeInsets.all(8.0),
            child: Text(
              label,
              maxLines: 2,
              textAlign: TextAlign.start,
              style: TextStyle(color: Color(0xFF263238)),
            ),
          ),
        ),
        Flexible(
          child: Padding(
            padding: EdgeInsets.all(8.0),
            child: ValueListenableBuilder<String>(
              valueListenable: notifier,
              builder: (context, value, _) {
                return IconButton(
                  icon: iconBuilder(value),
                  onPressed: () {},
                );
              },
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
      body: FutureBuilder<void>(
          future: updateJobBoardIdentification(),
          builder: (context, AsyncSnapshot<void> snapshot) {
            return Center(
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
                              color: primaryColor),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ),
                    Column(
                      children: [
                        defineParameterWarning(),
                        mobileDataParameter(labelTextColor),
                        scheduledTaskButton(borderColor, primaryColor, labelTextColor),
                        changeInfoButton(buttonColor, buttonTextColor)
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
                              color: primaryColor),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ),
                    Column(
                      children: [
                        buildIdentificationRow(
                          label: "Identification Indeed",
                          notifier: Authentificationlistener.indeedIdentificationNotifier,
                          iconBuilder: defineIndeedIdentificationIcon,
                         ),
                        buildIdentificationRow(
                          label: "Identification Linkedin",
                          notifier: Authentificationlistener.linkedinIdentificationNotifier,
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
                              color: primaryColor),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ),
                    helpFormScreenButton(buttonColor, buttonTextColor),
                    disconnect_button(buttonColor),
                  ],
                ),
              ),
            );
          }),
      bottomNavigationBar: const CustomNavyBar(currentIndex: 2),
    );
  }
}
