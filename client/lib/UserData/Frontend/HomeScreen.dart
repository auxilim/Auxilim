import 'package:auxilim_client/JobOffer/BackEnd/JobOfferDB.dart';
import 'package:flutter/material.dart';
import 'package:logger/logger.dart';
import '../../DeviceManagement/LogManagement.dart';
import '../../JobOffer/BackEnd/JobOfferSynchronisation.dart';
import '../../Menu/CustomNavyBar.dart';
import '../../JobOffer/BackEnd/JobOfferListenable.dart';
import '../../Widgets/Messages.dart';
import '../Backend/UserInfoManagement.dart';
import 'SearchProfileCreationFormScreen.dart';
import 'SearchProfileScreen.dart';
import 'UserAdminManagementScreen.dart';

// Palette de couleurs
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

class HomeScreen extends StatefulWidget {
  const HomeScreen({Key? key}) : super(key: key);

  @override
  State<StatefulWidget> createState() => HomeScreenState();
}

class HomeScreenState extends State<HomeScreen> {
  int _globalJobOfferSearchedCounter = 0;
  int _globalJobOfferAppliedCounter = 0;

  String? _dropdownButton;
  var logger = Logger();

  Future<void> dataSynchronization() async {
    _globalJobOfferSearchedCounter = JobOfferDB.getTotalOffers();
    _globalJobOfferAppliedCounter = JobOfferDB.getTotalOffersByStatusS();
  }

  Widget defineUserInfoDropDown() {
    if (UserInfoManagement.role == "admin") {
      List userRelatedList = [];
      List<DropdownMenuItem<String>> menuItems = [];

      for (String user in userRelatedList) {
        if (user != "") {
          List userData = user.split(";");
          menuItems.add(DropdownMenuItem(value: userData[0], child: Text(userData[0])));
          if (int.parse(userData[1]) == "1") {
            _dropdownButton ??= userData[0];
          }
        }
      }

      menuItems.add(
        const DropdownMenuItem(
          value: "gestion",
          child: Text("Gestion utilisateur"),
        ),
      );

      return Card(
        elevation: 2,
        margin: const EdgeInsets.all(8),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          child: Row(
            children: [
              const Icon(Icons.person, color: primaryColor),
              const SizedBox(width: 8),
              const Text(
                "Utilisateur",
                style: TextStyle(fontWeight: FontWeight.bold, color: textPrimary),
              ),
              const Spacer(),
              DropdownButton<String>(
                value: _dropdownButton,
                iconEnabledColor: primaryColor,
                underline: const SizedBox(),
                onChanged: (newValue) {
                  setState(() {
                    if (newValue == "gestion") {
                      //Navigator.pushReplacement(
                        //context,
                        //MaterialPageRoute(builder: (context) => const UserAdminManagement()),
                      //);
                    } else {
                      _dropdownButton = newValue;
                      //UserInfoManagement.setSelectedUserInfoRelated(newValue!);
                      //SearchProfileListenable.getSearchProfileRelatedToUserInfo();
                    }
                  });
                },
                items: menuItems,
              ),
            ],
          ),
        ),
      );
    } else {
      return const SizedBox.shrink();
    }
  }

  Widget searchProfileGlobalStatistics() {
    Widget statItem(String title, int count, Color color) {
      return Column(
        children: [
          Text(title, style: const TextStyle(color: textPrimary, fontWeight: FontWeight.bold)),
          const SizedBox(height: 6),
          CircleAvatar(
            radius: 26,
            backgroundColor: color,
            child: Text(
              "$count",
              style: const TextStyle(color: surfaceColor, fontWeight: FontWeight.bold, fontSize: 18),
            ),
          ),
        ],
      );
    }

    return Card(
      margin: const EdgeInsets.all(12),
      color: surfaceColor,
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 16),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            statItem("Annonces trouvées", _globalJobOfferSearchedCounter, successColor),
            statItem("Annonces postulées", _globalJobOfferAppliedCounter, secondaryColor),
          ],
        ),
      ),
    );
  }

  Widget searchProfileList() {
    final searchProfilesMap = UserInfoManagement.searchProfiles;
    final searchProfileList = searchProfilesMap.values.toList();

    if (searchProfileList.isEmpty) {
      return Messages.getNoProfileMessage();
    }

    return ListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: searchProfileList.length,
      itemBuilder: (context, index) {
        final searchProfile = searchProfileList[index];
        return SearchProfileItemWidget(searchProfile: searchProfile);
      },
    );
  }


  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: backgroundColor,
      appBar: AppBar(
        backgroundColor: primaryColor,
        title: const Text("Accueil"),
        centerTitle: true,
        elevation: 4,
      ),
      body: FutureBuilder<void>(
        future: dataSynchronization(),
        builder: (context, AsyncSnapshot<void> snapshot) {
          if (snapshot.connectionState == ConnectionState.done) {
            return ListView(
              children: [
                defineUserInfoDropDown(),
                searchProfileGlobalStatistics(),
                searchProfileList(),
                const SizedBox(height: 80),
              ],
            );
          } else {
            return const Center(child: CircularProgressIndicator(color: primaryColor));
          }
        },
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
      floatingActionButton: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          FloatingActionButton.extended(
            backgroundColor: secondaryColor,
            foregroundColor: textPrimary,
            heroTag: "btn1",
            icon: const Icon(Icons.help_outline),
            label: const Text("Besoin d'aide ?"),
            onPressed: () => showDialog<String>(
              context: context,
              builder: (BuildContext context) => AlertDialog(
                title: const Text(
                  'Fonctionnement des profils',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                content: const Text(
                  "Créez un profil avec au moins un mot clé, un lieu et un CV. "
                      "Contrôlez ensuite les résultats régulièrement.",
                ),
                actions: [
                  TextButton(
                    style: TextButton.styleFrom(foregroundColor: primaryColor),
                    onPressed: () => Navigator.pop(context, 'OK'),
                    child: const Text('OK'),
                  ),
                ],
              ),
            ),
          ),
          FloatingActionButton.extended(
            backgroundColor: primaryColor,
            foregroundColor: surfaceColor,
            heroTag: "btn2",
            icon: const Icon(Icons.add),
            label: const Text("Ajouter un profil"),
            onPressed: () {
              Navigator.pushReplacement(
                context,
                PageRouteBuilder(
                  pageBuilder: (context, animation1, animation2) => const ProfileCreationFormScreen(),
                  transitionDuration: Duration.zero,
                  reverseTransitionDuration: Duration.zero,
                ),
              );
            },
          ),
        ],
      ),
      bottomNavigationBar: const CustomNavyBar(currentIndex: 0),
    );
  }
}

Widget customSearchProfileIcon(Map<String, dynamic> searchProfile) {
  if (!UserInfoManagement.checkSearchProfileConformity(searchProfile)) {
    return const Icon(Icons.error_outline, color: errorColor);
  } else {
    return const Icon(Icons.campaign, color: successColor);
  }
}

ColorSwatch<int> customBackGroundCard(Map<String, dynamic> searchProfile) {
  if (!UserInfoManagement.checkSearchProfileConformity(searchProfile) || searchProfile["status"] == "E") {
    return Colors.redAccent;
  }
  if (searchProfile["status"] == "O" || searchProfile["status"] == "R") {
    return Colors.lightGreen;
  } else {
    return Colors.grey;
  }
}

String customSearchProfileText(Map<String, dynamic> searchProfile) {
  if (!UserInfoManagement.checkSearchProfileConformity(searchProfile)) {
    return "Erreur";
  } else if (searchProfile["status"] == "O" || searchProfile["status"] == "R") {
    return "Automatique";
  } else {
    return "Désactivé";
  }
}

class SearchProfileItemWidget extends StatelessWidget {
  const SearchProfileItemWidget({Key? key, required this.searchProfile}) : super(key: key);
  final Map<String, dynamic> searchProfile;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        Navigator.pushReplacement(
          context,
          PageRouteBuilder(
            pageBuilder: (context, animation1, animation2) =>
                SearchProfileScreen(searchProfile: searchProfile),
            transitionDuration: Duration.zero,
            reverseTransitionDuration: Duration.zero,
          ),
        );
      },
      child: Card(
        margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        elevation: 3,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        child: ListTile(
          leading: customSearchProfileIcon(searchProfile),
          title: Text(
            searchProfile["title"],
            style: const TextStyle(fontWeight: FontWeight.bold, color: textPrimary),
          ),
          subtitle: Text(
            searchProfile["location"],
            style: const TextStyle(color: textSecondary),
          ),
          trailing: Text(
            customSearchProfileText(searchProfile),
            style: const TextStyle(color: textPrimary, fontWeight: FontWeight.w500),
          ),
        ),
      ),
    );
  }
}
