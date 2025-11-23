import 'package:flutter/material.dart';

import '../../DeviceManagement/LogManagement.dart';
import '../../Menu/CustomNavyBar.dart';
import '../../Widgets/Messages.dart';
import '../BackEnd/ApplianceQuestionJson.dart';
import 'ApplianceQuestionScreen.dart';

class ApplianceQuestionListScreen extends StatefulWidget {
  const ApplianceQuestionListScreen({Key? key}) : super(key: key);

  @override
  State<StatefulWidget> createState() {
    return ApplianceQuestionListScreenState();
  }
}

class ApplianceQuestionListScreenState extends State<ApplianceQuestionListScreen> {
  final ScrollController _scrollController = ScrollController();
  List<Map<String, dynamic>> _applianceQuestionsList = [];

  @override
  void dispose() {
    super.dispose();
  }

  Future<void> collectApplianceQuestion() async {
    LogManagement.logger.d("Start of the appliance question collector.");
    _applianceQuestionsList = ApplianceQuestionJson.getAllUnAnsweredQuestions();
  }

  @override
  Widget build(BuildContext context) {
    const primaryColor = Color(0xFF1976D2);
    const primaryVariant = Color(0xFF0D47A1);
    const secondaryColor = Color(0xFFFFB300);
    const backgroundColor = Color(0xFFF5F5F5);
    const surfaceColor = Color(0xFFFFFFFF);
    const textPrimary = Color(0xFF212121);
    const textSecondary = Color(0xFF757575);

    Widget applianceQuestionExplanation = Container(
      margin: const EdgeInsets.only(left: 8),
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: secondaryColor.withOpacity(0.15),
      ),
      child: IconButton(
        onPressed: () => showDialog<String>(
          context: context,
          builder: (BuildContext context) => AlertDialog(
            backgroundColor: surfaceColor,
            title: const Text(
              "Les questions de l'employeur",
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            content: const Text(
              'La réponse sera sauvegardée au cas où elle serait de nouveau demandée.',
            ),
            actions: <Widget>[
              TextButton(
                style: TextButton.styleFrom(foregroundColor: primaryColor),
                onPressed: () => Navigator.pop(context, 'OK'),
                child: const Text('OK'),
              ),
            ],
          ),
        ),
        icon: const Icon(Icons.question_mark, color: primaryVariant),
      ),
    );

    Widget searchProfileList() {
      return Card(
        elevation: 0,
        color: backgroundColor,
        child: FutureBuilder(
          future: ApplianceQuestionJson.init(),
          builder: (context, snapshot) {
            // --- Chargement ---
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }

            // --- Erreur lors du chargement ---
            if (snapshot.hasError) {
              return Center(
                child: Text(
                  "Erreur lors du chargement des questions : ${snapshot.error}",
                  style: const TextStyle(color: Colors.red),
                ),
              );
            }

            if (_applianceQuestionsList.isEmpty) {
              return Messages.getNoApplianceQuestionMessage();
            }

            // --- Affichage normal ---
            return ListView.builder(
              controller: _scrollController,
              itemCount: _applianceQuestionsList.length,
              itemBuilder: (context, index) {
                final applianceQuestion = _applianceQuestionsList[index];
                return ApplianceQuestionBoxItemWidget(
                  applianceQuestion: applianceQuestion,
                );
              },
            );
          },
        ),
      );
    }


    Widget defineAppBarWidget() {
      return Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: <Widget>[
          const Center(
            child: Text(
              "Questions de l'employeur",
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
          applianceQuestionExplanation
        ],
      );
    }

    return MaterialApp(
      home: Scaffold(
        backgroundColor: backgroundColor,
        appBar: AppBar(
          backgroundColor: primaryColor,
          title: defineAppBarWidget(),
          centerTitle: true,
          elevation: 4,
        ),
        body: Center(
          child: FutureBuilder<void>(
            future: collectApplianceQuestion(),
            builder: (context, AsyncSnapshot<void> snapshot) {
              if (snapshot.connectionState == ConnectionState.done) {
                return searchProfileList();
              } else {
                return const Center(child: CircularProgressIndicator(color: primaryColor));
              }
            },
          ),
        ),
        bottomNavigationBar: const CustomNavyBar(currentIndex: 1),
      ),
    );
  }
}

class ApplianceQuestionBoxItemWidget extends StatelessWidget {
  const ApplianceQuestionBoxItemWidget({Key? key, required this.applianceQuestion}) : super(key: key);

  // Ici on passe directement un Map<String, dynamic>
  final Map<String, dynamic> applianceQuestion;

  @override
  Widget build(BuildContext context) {
    const primaryVariant = Color(0xFF0D47A1);
    const surfaceColor = Color(0xFFFFFFFF);
    const textPrimary = Color(0xFF212121);
    const secondaryColor = Color(0xFFFFB300);

    return GestureDetector(
      onTap: () {
        Navigator.pushReplacement(
          context,
          PageRouteBuilder(
            pageBuilder: (context, animation1, animation2) =>
                ApplianceQuestionScreen(applianceQuestion: applianceQuestion),
            transitionDuration: Duration.zero,
            reverseTransitionDuration: Duration.zero,
          ),
        );
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        child: Card(
          margin: EdgeInsets.zero,
          elevation: 4,
          color: surfaceColor,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: BorderSide(color: secondaryColor.withOpacity(0.5), width: 1),
          ),
          child: Padding(
            padding: const EdgeInsets.all(12.0),
            child: Text(
              // On récupère le texte directement depuis le JSON
              applianceQuestion['text'] ?? 'Question vide',
              style: const TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 18,
                color: textPrimary,
              ),
              textAlign: TextAlign.justify,
              softWrap: true,
            ),
          ),
        ),
      ),
    );
  }
}
