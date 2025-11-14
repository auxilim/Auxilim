import 'dart:io';
import 'package:flutter/material.dart';

import '../../DeviceManagement/FileManagement.dart';
import '../../JobOffer/BackEnd/JobOfferListenable.dart';
import '../../ServerCommunication/ApiServerCommunication.dart';
import '../Backend/SearchProfile.dart';
import '../Backend/SearchProfileBox.dart';
import 'HistoryScreen.dart';
import '../../JobOffer/FrontEnd/SearchProfileRelatedJobOfferScreen.dart';

class SearchProfileScreen extends StatefulWidget {
  SearchProfileScreen({Key? key, required this.searchProfile}) : super(key: key);
  SearchProfile searchProfile;

  @override
  _SearchProfileScreenState createState() =>
      _SearchProfileScreenState(searchProfile: searchProfile);
}

class _SearchProfileScreenState extends State<SearchProfileScreen> {
  _SearchProfileScreenState({required this.searchProfile});
  SearchProfile searchProfile;

  final formKey = GlobalKey<FormState>();
  late TextEditingController searchProfileJobTitleController;
  late TextEditingController searchProfileJobLocationController;
  late TextEditingController searchProfileWorkExperienceTitleController;
  late TextEditingController searchProfileWorkExperienceCompanyController;

  ApiServerCommunication _apiServerCommunication = ApiServerCommunication();

  late String _jobDistanceValue;
  late String _jobStatusValue;
  bool _advancedOptionsDisplay = false;

  final Color primaryColor = const Color(0xFF1976D2);
  final Color primaryVariant = const Color(0xFF0D47A1);
  final Color textPrimary = const Color(0xFF212121);
  final Color textSecondary = const Color(0xFF757575);

  @override
  void initState() {
    super.initState();
    searchProfileJobTitleController =
        TextEditingController(text: searchProfile.searchProfileTitle);
    searchProfileJobLocationController =
        TextEditingController(text: searchProfile.searchProfileLocation);
    searchProfileWorkExperienceTitleController =
        TextEditingController(text: searchProfile.userExperienceTitle);
    searchProfileWorkExperienceCompanyController =
        TextEditingController(text: searchProfile.userExperienceCompany);

    _jobDistanceValue =
        SearchProfileBox.getSearchProfileJobDistance(searchProfile.advancedSearchJson);
    _jobStatusValue =
        SearchProfileBox.getSearchProfileJobStatus(searchProfile.advancedSearchJson);
  }

  @override
  void dispose() {
    searchProfileJobTitleController.dispose();
    searchProfileJobLocationController.dispose();
    searchProfileWorkExperienceTitleController.dispose();
    searchProfileWorkExperienceCompanyController.dispose();
    super.dispose();
  }

  Widget defineAdvancedOptionsDropDown() {
    List<DropdownMenuItem<String>> jobDistanceItems = [
      "5km", "10km", "15km", "25km", "35km", "50km", "100km"
    ].map((dist) => DropdownMenuItem(
        value: dist,
        child: Text(dist, style: TextStyle(color: textPrimary)))).toList();

    List<DropdownMenuItem<String>> jobStatusItems = [
      "Tout", "CDI", "Temps plein", "Intérim", "CDD",
      "Apprentissage", "Contrat pro", "Temps partiel", "Stage",
      "Freelance/Indépendant"
    ].map((status) => DropdownMenuItem(
        value: status,
        child: Text(status, style: TextStyle(color: textPrimary)))).toList();

    return Center(
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Padding(
                  padding: const EdgeInsets.all(8.0),
                  child: Text("Distance de recherche", style: TextStyle(color: textPrimary))),
              SizedBox(
                width: 150,
                child: DropdownButton<String>(
                  dropdownColor: Colors.white,
                  borderRadius: BorderRadius.circular(15),
                  isExpanded: true,
                  onChanged: (val) => setState(() => _jobDistanceValue = val!),
                  value: _jobDistanceValue,
                  items: jobDistanceItems,
                ),
              )
            ],
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Padding(
                  padding: const EdgeInsets.all(8.0),
                  child: Text("Type de poste", style: TextStyle(color: textPrimary))),
              SizedBox(
                width: 150,
                child: DropdownButton<String>(
                  dropdownColor: Colors.white,
                  borderRadius: BorderRadius.circular(15),
                  isExpanded: true,
                  onChanged: (val) => setState(() => _jobStatusValue = val!),
                  value: _jobStatusValue,
                  items: jobStatusItems,
                ),
              )
            ],
          ),
        ],
      ),
    );
  }

  Widget advancedOptionsWidget() {
    return ExpansionPanelList(
      expansionCallback: (index, isExpanded) =>
          setState(() => _advancedOptionsDisplay = !_advancedOptionsDisplay),
      children: [
        ExpansionPanel(
          headerBuilder: (context, isExpanded) => ListTile(
              title: Text('Options avancées', style: TextStyle(color: textPrimary))),
          body: defineAdvancedOptionsDropDown(),
          isExpanded: _advancedOptionsDisplay,
        )
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final int _searchedCounter =
    JobOfferResultsListenableBuilder.getSearchProfileJobOfferSearched(searchProfile);
    final int _appliedCounter =
    JobOfferResultsListenableBuilder.getSearchProfileJobOfferApplied(searchProfile);

    /// --- Statistiques ---
    Widget searchProfileStatistics = Container(
      color: Colors.white,
      padding: const EdgeInsets.all(8.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          Column(children: [
            Text("Annonces trouvées",
                style: TextStyle(color: textPrimary, fontWeight: FontWeight.bold)),
            const SizedBox(height: 4),
            CircleAvatar(
                backgroundColor: primaryVariant,
                child: Text('$_searchedCounter',
                    style: const TextStyle(color: Colors.white)))
          ]),
          Column(children: [
            Text("Annonces postulées",
                style: TextStyle(color: textPrimary, fontWeight: FontWeight.bold)),
            const SizedBox(height: 4),
            CircleAvatar(
                backgroundColor: primaryVariant,
                child: Text('$_appliedCounter',
                    style: const TextStyle(color: Colors.white)))
          ]),
        ],
      ),
    );

    /// --- Formulaire paramètres ---
    Widget paramsForms = Container(
      color: Colors.white,
      margin: const EdgeInsets.symmetric(vertical: 8),
      padding: const EdgeInsets.all(12),
      child: Column(
        children: [
          Text("Modifier les préférences du profil de recherche",
              style: TextStyle(color: textPrimary, fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              LimitedBox(
                  maxWidth: 180,
                  child: TextFormField(
                      controller: searchProfileJobTitleController,
                      style: TextStyle(color: textPrimary),
                      decoration: _inputDecoration('Poste recherché'))),
              LimitedBox(
                  maxWidth: 180,
                  child: TextFormField(
                      controller: searchProfileJobLocationController,
                      style: TextStyle(color: textPrimary),
                      decoration: _inputDecoration('Lieu recherché'))),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              Text("Modifier l'expérience professionnelle",
                  style: TextStyle(color: textPrimary, fontWeight: FontWeight.w500)),
              IconButton(
                icon: Icon(Icons.help_outline, color: primaryColor),
                onPressed: () => showDialog(
                    context: context,
                    builder: (ctx) => AlertDialog(
                      title: Text("Info", style: TextStyle(color: textPrimary)),
                      content: Text(
                          "Vous pouvez mettre en avant un poste et une entreprise.",
                          style: TextStyle(color: textSecondary)),
                      actions: [
                        TextButton(
                            onPressed: () => Navigator.pop(ctx),
                            child: Text("OK", style: TextStyle(color: primaryColor)))
                      ],
                    )),
              )
            ],
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              LimitedBox(
                  maxWidth: 180,
                  child: TextFormField(
                      controller: searchProfileWorkExperienceTitleController,
                      style: TextStyle(color: textPrimary),
                      decoration: _inputDecoration('Intitulé du poste'))),
              LimitedBox(
                  maxWidth: 180,
                  child: TextFormField(
                      controller: searchProfileWorkExperienceCompanyController,
                      style: TextStyle(color: textPrimary),
                      decoration: _inputDecoration('Nom Entreprise'))),
            ],
          ),
          const SizedBox(height: 8),

          /// Ligne Nom du CV + bouton
          Row(
            children: [
              Expanded(
                  child: Text(
                    "Nom du CV: ${FileManagement.getFilenameFromFullPath(searchProfile.resumePath)}",
                    style: TextStyle(color: textPrimary, fontWeight: FontWeight.w500),
                    overflow: TextOverflow.ellipsis,
                  )),
              const SizedBox(width: 8),
              Form(
                  key: formKey,
                  child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                          backgroundColor: primaryColor,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(20))),
                      onPressed: () async {
                        if (formKey.currentState!.validate()) {
                          String fullPathResume =
                          await FileManagement.selectFile();
                          searchProfile.resumePath =
                              FileManagement.getFilenameFromFullPath(fullPathResume);
                          _apiServerCommunication.uploadResumeFile(
                              File(fullPathResume), searchProfile.resumePath);
                        }
                      },
                      child: Text("Changer le CV")))
            ],
          ),
        ],
      ),
    );

    /// --- Checkbox ---
    Widget searchProfileOptions = Container(
      margin: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(
          color: Colors.white,
          border: Border.all(color: primaryColor, width: 2),
          borderRadius: BorderRadius.circular(12)),
      child: CheckboxListTile(
        title: Text("Postuler automatiquement", style: TextStyle(color: textPrimary)),
        activeColor: primaryColor,
        value: (searchProfile.searchProfileStatus == "O" ||
            searchProfile.searchProfileStatus == "R"),
        onChanged: (val) {
          setState(() {
            if (searchProfile.searchProfileStatus == "O" ||
                searchProfile.searchProfileStatus == "R") {
              searchProfile.searchProfileStatus = "I";
            } else {
              searchProfile.searchProfileStatus = "O";
            }
          });
        },
      ),
    );

    /// --- Boutons ---
    Widget associatedJobOfferButton = Padding(
        padding: const EdgeInsets.all(8.0),
        child: ElevatedButton(
            style: ElevatedButton.styleFrom(
                backgroundColor: primaryColor,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(25))),
            onPressed: () => Navigator.pushReplacement(
                context,
                PageRouteBuilder(
                    pageBuilder: (c, a1, a2) =>
                        SearchProfileRelatedJobOffer(searchProfile: searchProfile),
                    transitionDuration: Duration.zero)),
            child: Text("Voir les offres d'emploi postulées")));

    Widget confirmButton = ElevatedButton(
        style: ElevatedButton.styleFrom(
            backgroundColor: primaryVariant,
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(25))),
        onPressed: () async {
          final snackBar = SnackBar(
              backgroundColor: primaryVariant,
              content: Text('Votre profil de recherche a été modifié',
                  style: TextStyle(color: Colors.white)));
          String advancedSearchJson =
              "{\"job_distance\":\"$_jobDistanceValue\", \"job_status\":\"$_jobStatusValue\"}";
          searchProfile.searchProfileTitle =
              searchProfileJobTitleController.text;
          searchProfile.searchProfileLocation =
              searchProfileJobLocationController.text;
          searchProfile.userExperienceCompany =
              searchProfileWorkExperienceCompanyController.text;
          searchProfile.userExperienceTitle =
              searchProfileWorkExperienceTitleController.text;
          searchProfile.advancedSearchJson = advancedSearchJson;
          if (searchProfile.searchProfileStatus == "O" &&
              SearchProfileBox.checkSearchProfileConformity(searchProfile)) {
            searchProfile.searchProfileStatus = "O";
          } else if (searchProfile.searchProfileStatus == "I") {
            searchProfile.searchProfileStatus = "I";
          } else {
            searchProfile.searchProfileStatus = "E";
          }
          await SearchProfileBox.updateSearchProfile(searchProfile);
          await _apiServerCommunication.initApiCommunication();
          await _apiServerCommunication.updateSearchProfile(searchProfile);
          ScaffoldMessenger.of(context).showSnackBar(snackBar);
          Navigator.pushReplacement(
              context,
              PageRouteBuilder(
                  pageBuilder: (c, a1, a2) => const JobOfferHistoryScreen(),
                  transitionDuration: Duration.zero));
        },
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 15, horizontal: 25),
          child: Text("Confirmer", style: TextStyle(fontWeight: FontWeight.bold)),
        ));

    return Scaffold(
        backgroundColor: const Color(0xFFF5F5F5),
        appBar: AppBar(
            backgroundColor: primaryColor,
            title: Text("${searchProfile.searchProfileTitle} à ${searchProfile.searchProfileLocation}",
                style: TextStyle(color: Colors.white)),
            leading: IconButton(
                icon: Icon(Icons.arrow_back, color: Colors.white),
                onPressed: () => Navigator.pushReplacement(
                    context,
                    PageRouteBuilder(
                        pageBuilder: (c, a1, a2) =>
                        const JobOfferHistoryScreen(),
                        transitionDuration: Duration.zero)))),
        body: Hero(
            tag: "jobOfferTitle${searchProfile.searchProfileTitle}",
            child: ListView(children: [
              searchProfileStatistics,
              paramsForms,
              searchProfileOptions,
              associatedJobOfferButton,
              confirmButton
            ])));
  }

  InputDecoration _inputDecoration(String label) {
    return InputDecoration(
        labelText: label,
        labelStyle: TextStyle(color: textSecondary),
        isDense: true,
        contentPadding:
        const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
        border: OutlineInputBorder(
          borderSide: BorderSide(color: primaryColor),
          borderRadius: BorderRadius.circular(20.0),
        ),
        focusedBorder: OutlineInputBorder(
          borderSide: BorderSide(color: primaryColor, width: 2),
          borderRadius: BorderRadius.circular(20.0),
        ));
  }
}
