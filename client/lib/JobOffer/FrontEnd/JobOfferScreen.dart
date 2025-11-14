import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cached_network_image/cached_network_image.dart';

import '../../UserData/Backend/SearchProfile.dart';
import '../BackEnd/JobOffer.dart';
import '../BackEnd/JobOfferChangeNotifier.dart';
import 'SearchProfileRelatedJobOfferScreen.dart';

class JobOfferScreen extends StatelessWidget {
  const JobOfferScreen({Key? key, required this.jobOffer, required this.searchProfile}) : super(key: key);
  final JobOffer jobOffer;
  final SearchProfile searchProfile;

  // 🎨 Palette de couleurs
  final Color primaryColor = const Color(0xFF1565C0); // Bleu principal
  final Color secondaryColor = const Color(0xFF1976D2); // Bleu secondaire
  final Color accentColor = const Color(0xFF42A5F5); // Bleu clair
  final Color borderColor = const Color(0xFF90CAF9); // Bleu clair/gris bleuté

  final Color backgroundColor = const Color(0xFFF5F7FA); // Gris très clair
  final Color buttonColor = const Color(0xFF1976D2);     // Boutons
  final Color buttonTextColor = Colors.white;
  final Color labelTextColor = const Color(0xFF0D47A1);

  @override
  Widget build(BuildContext context) {
    /// 🔵 Bouton externe (ouvrir l'offre)


    /// 📝 Description de l’offre
    Widget descriptionSection = Container(
      padding: const EdgeInsets.all(15),
      child: Text(
        jobOffer.jobOfferDescription,
        softWrap: true,
        textAlign: TextAlign.start,
        style: TextStyle(color: Colors.black87, fontSize: 16, height: 1.4),
      ),
    );

    /// 🏢 Nom de l’entreprise
    Widget jobCompanySection = Container(
      padding: const EdgeInsets.all(8),
      child: Text(
        "Entreprise : ${jobOffer.jobOfferCompany}",
        textAlign: TextAlign.center,
        softWrap: true,
        style: TextStyle(
          fontWeight: FontWeight.bold,
          fontSize: 18,
          color: labelTextColor,
        ),
      ),
    );

    /// 🔹 Header (entreprise + bouton)
    Widget headerSection = Container(
      decoration: BoxDecoration(
        border: Border.all(width: 2, color: borderColor),
        borderRadius: BorderRadius.circular(12),
        color: accentColor.withOpacity(0.2),
      ),
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
      child: jobCompanySection
    );

    return ChangeNotifierProvider(
      create: (context) => FavoriteChangeNotifier(jobOffer),
      child: Scaffold(
        backgroundColor: backgroundColor,
        appBar: AppBar(
          backgroundColor: primaryColor,
          title: Row(
            children: <Widget>[
              IconButton(
                icon: const Icon(Icons.arrow_back, color: Colors.white),
                onPressed: () {
                  Navigator.pushReplacement(
                    context,
                    PageRouteBuilder(
                      pageBuilder: (context, animation1, animation2) =>
                          SearchProfileRelatedJobOffer(searchProfile: searchProfile),
                      transitionDuration: Duration.zero,
                      reverseTransitionDuration: Duration.zero,
                    ),
                  );
                },
              ),
              Expanded(
                child: Text(
                  jobOffer.jobOfferTitle,
                  softWrap: false,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
        ),
        body: ListView(
          padding: const EdgeInsets.all(12),
          children: [
            Hero(
              tag: "jobOfferTitle${jobOffer.jobOfferTitle}",
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: CachedNetworkImage(
                  imageUrl:
                  "https://www.lecoindesentrepreneurs.fr/wp-content/uploads/2021/01/se-faire-conseiller-pour-creer-une-entreprise.png",
                  placeholder: (context, url) => const Center(child: CircularProgressIndicator()),
                  errorWidget: (context, url, error) => Icon(Icons.error, color: Colors.redAccent),
                  width: double.infinity,
                  height: 180,
                  fit: BoxFit.cover,
                ),
              ),
            ),
            const SizedBox(height: 12),
            headerSection,
            const SizedBox(height: 12),
            descriptionSection,
          ],
        ),
      ),
    );
  }
}
