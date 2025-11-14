import 'package:flutter/material.dart';
import '../BackEnd/JobOffer.dart';
import '../BackEnd/JobOfferListenable.dart';
import '../../UserData/Backend/SearchProfile.dart';
import '../../UserData/Frontend/SearchProfileScreen.dart';
import 'JobOfferScreen.dart';

class SearchProfileRelatedJobOffer extends StatefulWidget {
  const SearchProfileRelatedJobOffer({Key? key, required this.searchProfile}) : super(key: key);
  final SearchProfile searchProfile;

  @override
  State<StatefulWidget> createState() {
    return SearchProfileRelatedJobOfferState();
  }
}

class SearchProfileRelatedJobOfferState extends State<SearchProfileRelatedJobOffer> {
  bool jobOfferListenableStarted = false;

  // 🎨 Palette de couleurs
  final Color primaryColor = const Color(0xFF1565C0);
  final Color secondaryColor = const Color(0xFF1976D2);
  final Color accentColor = const Color(0xFF42A5F5);
  final Color borderColor = const Color(0xFF90CAF9);
  final Color backgroundColor = const Color(0xFFF5F7FA);
  final Color labelTextColor = const Color(0xFF0D47A1);

  @override
  Widget build(BuildContext context) {
    // Collecting job offers related to this search profile
    JobOfferResultsListenableBuilder.getJobOfferAssociatedWithSearchProfile(widget.searchProfile);

    return Scaffold(
      backgroundColor: backgroundColor,
      appBar: AppBar(
        backgroundColor: primaryColor,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () {
            Navigator.pushReplacement(
              context,
              PageRouteBuilder(
                pageBuilder: (context, animation1, animation2) =>
                    SearchProfileScreen(searchProfile: widget.searchProfile),
                transitionDuration: Duration.zero,
                reverseTransitionDuration: Duration.zero,
              ),
            );
          },
        ),
        title: const Text(
          "Offres d'emploi postulées",
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
        ),
      ),
      body: ValueListenableBuilder(
        valueListenable: JobOfferResultsListenableBuilder.jobOfferRelatedToSearchProfileListNotifier,
        builder: (context, List jobOfferFinalList, _) {
          if (jobOfferFinalList.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(20.0),
                child: Text(
                  "Il n'y a pas encore d'offre d'emploi postulée avec ce profil",
                  style: TextStyle(fontSize: 16, color: Colors.black54),
                  textAlign: TextAlign.center,
                ),
              ),
            );
          } else {
            return ListView.builder(
              itemCount: jobOfferFinalList.length,
              scrollDirection: Axis.vertical,
              shrinkWrap: true,
              padding: const EdgeInsets.all(8),
              itemBuilder: (context, index) {
                final jobOffer = jobOfferFinalList[index];
                return JobOfferItemWidget(jobOffer: jobOffer, searchProfile: widget.searchProfile);
              },
            );
          }
        },
      ),
    );
  }
}

class JobOfferItemWidget extends StatelessWidget {
  const JobOfferItemWidget({Key? key, required this.jobOffer, required this.searchProfile})
      : super(key: key);

  final JobOffer jobOffer;
  final SearchProfile searchProfile;

  // 🎨 Palette de couleurs
  final Color accentColor = const Color(0xFF42A5F5);
  final Color borderColor = const Color(0xFF90CAF9);
  final Color labelTextColor = const Color(0xFF0D47A1);

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        Navigator.pushReplacement(
          context,
          PageRouteBuilder(
            pageBuilder: (context, animation1, animation2) =>
                JobOfferScreen(jobOffer: jobOffer, searchProfile: searchProfile),
            transitionDuration: Duration.zero,
            reverseTransitionDuration: Duration.zero,
          ),
        );
      },
      child: Card(
        margin: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
        elevation: 6,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: borderColor, width: 1.5),
        ),
        color: accentColor.withOpacity(0.1),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              /// 🔹 Titre de l’offre
              Text(
                jobOffer.jobOfferTitle,
                softWrap: true,
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 18,
                  color: labelTextColor,
                ),
              ),
              const SizedBox(height: 6),

              /// 🏢 Entreprise + lieu
              Text(
                "${jobOffer.jobOfferCompany} - ${jobOffer.jobOfferLocation}",
                style: const TextStyle(
                  fontSize: 15,
                  color: Colors.black87,
                ),
              ),
              const SizedBox(height: 6),

              /// 📅 Date de candidature
              Text(
                "Postulé le ${jobOffer.applianceDate}",
                style: const TextStyle(
                  fontSize: 13,
                  color: Colors.black54,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
