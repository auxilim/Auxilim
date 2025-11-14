

import 'package:flutter/material.dart';

import '../../DeviceManagement/LogManagement.dart';
import '../Backend/SearchProfileListenable.dart';
import '../Backend/UserInfoManagement.dart';
import 'HistoryScreen.dart';

class UserAdminManagement extends StatefulWidget {
  const UserAdminManagement({Key? key}) : super(key: key);

  @override
  State<UserAdminManagement> createState() => _UserAdminManagementState();
}

class _UserAdminManagementState extends State<UserAdminManagement> {

  final formKey = GlobalKey<FormState>();
  final userNameController = TextEditingController();
  final userLastNameController = TextEditingController();

  String? _dropdownButton;

  Widget buildAttachUserFields() {
    // This function will build the fields to attach a user composed of 2 fields: name and username and a button
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Container(
        child: Form(
          key: formKey,
          child: ListView(
            children: <Widget>[
              const Center(child: Text("Ajouter un utilisateur existant")),
              Flexible(
                child: TextFormField(
                  controller: userLastNameController,
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Veuillez renseigner le prénom';
                    } else if (value.length <= 1) {
                      return "Le prénom n'est pas valide";
                    } else {
                      // This value must be null to be valid
                      return null;
                    }
                  },
                  decoration: InputDecoration(
                    labelText: 'Prénom',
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
              Flexible(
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
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                maximumSize: const Size(170.0, 90.0), backgroundColor: Colors.blue,
                minimumSize: const Size(10.0, 40.0),
                shape: const StadiumBorder(),
                ),
                onPressed: () async {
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
              )
            )
            ],
          ),
        ),
      ),
    );
  }

  Widget buildDetachUsersWidget() {
    // This function will build a dropdown menu with the already attached users
    // Get the list of user related to this admin
    List userRelatedList = UserInfoManagement.getUserNameRelatedFromJson();

    List<DropdownMenuItem<String>> menuItems = [];

    // Adding a line for each user already related to this admin account
    for (String user in userRelatedList) {
      if (user != "") {
        // The string contains the name and the last name, split by a semi colon
        List userData = user.split(";");

        // In every case, the name of user will be added
        menuItems.add(
            DropdownMenuItem(value: userData[0], child: Text(userData[0])));

        // Checking if this user is the selected one
        if (int.parse(userData[1]) == UserInfoManagement.selectedUserId) {
          _dropdownButton ??= userData[0];
        }
      }
    }

    return Container(
      decoration: BoxDecoration(
        border: Border.all(width: 3),
        shape: BoxShape.rectangle,
        // You can use like this way or like the below line
        //borderRadius:   BorderRadius.circular(30.0),
        //color: Colors.lightGreen,
      ),
      child: Padding(
            padding: const EdgeInsets.all(8.0),
            child: DropdownButton<String>(
              style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold, fontSize: 25),
              dropdownColor: Colors.white,
              focusColor: Colors.white,
              alignment: AlignmentDirectional.center,
              //borderRadius: BorderRadius.circular(10),
              isExpanded: false,
              onChanged: (newValue) {
                setState(() {
                  // When the admin select a profile, this is this profile whom profiles and question will be on the app
                  // The selected user info in the UserManagement will change
                  if (newValue == "gestion") {
                    LogManagement.logger.d("Redirecting to the admin user page to attach and detach users.");

                    Navigator.pushReplacement(context, MaterialPageRoute(builder: (context) => UserAdminManagement()));
                  } else {
                    _dropdownButton = newValue;
                    UserInfoManagement.setSelectedUserInfoRelated(newValue!);

                    // Get the list of search profile related to the selected user id
                    SearchProfileListenable.getSearchProfileRelatedToUserInfo();

                    // The data synchronization and the updated of the counter will be made when the screen re build
                    LogManagement.logger.d("This is the user selected: " + newValue);
                  }
                }
                );
              },
              value: _dropdownButton,
              items: menuItems,
            ),
          ),
    );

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
                Navigator.pushReplacement(context, MaterialPageRoute(builder: (context) => const JobOfferHistoryScreen()));
              },
            ),
          ),
          LimitedBox(
            maxWidth: 300,
            child: const Text("Gestion des utilisateurs"),
          )

        ]
        )
        ),
        body: ListView(
            children: <Widget>[
              buildAttachUserFields(),
              buildDetachUsersWidget()
            ],
          )

        )
        );
  }
}
