/*import 'package:intl/intl.dart';
import '../../DeviceManagement/LogManagement.dart';
import '../../ServerCommunication/ApiServerCommunication.dart';
import '../../UserData/Backend/UserInfoManagement.dart';
import 'JobOfferDB.dart';

class JobOfferSynchronisation {
  final ApiServerCommunication _api = ApiServerCommunication();

  Future<void> synchronizeJobOffersWithServer() async {
    final now = DateTime.now();

    // --- Vérification de la dernière synchronisation ---
    if (UserInfoManagement.jobOfferSynchronization != "0" &&
        UserInfoManagement.jobOfferSynchronizedUserList.contains(UserInfoManagement.selectedUserId)) {
      final nextSync = DateTime.parse(UserInfoManagement.jobOfferSynchronization).add(Duration(hours: 2));
      if (now.isBefore(nextSync)) {
        return;
      }
    } else {
      LogManagement.logger.d("First job offer synchronisation for this client.");
    }

    LogManagement.logger.d("Start synchronizing job offers for user id: ${UserInfoManagement.selectedUserId}");

    // Mise à jour du timestamp de synchronisation
    UserInfoManagement.jobOfferSynchronization = DateFormat('yyyy-MM-dd HH:mm:ss').format(now);
    if (!UserInfoManagement.jobOfferSynchronizedUserList.contains(UserInfoManagement.selectedUserId)) {
      UserInfoManagement.jobOfferSynchronizedUserList.add(UserInfoManagement.selectedUserId);
    }

    await _api.initApiCommunication();

    if (!await _api.pingApiServer()) {
      LogManagement.logger.w("Unable to ping the server.");
      return;
    }

    try {
      final localOffers = JobOfferBox.getJobOfferFromHiveBox();
      final serverOffers = await _api.getUserJobOffersList();

      final localById = {for (var o in localOffers) o.id: o};
      final serverById = {for (var o in serverOffers) o.id: o};

      int modifiedCount = 0;
      int addedCount = 0;

      // --- Mettre à jour le local à partir du serveur ---
      for (final serverOffer in serverOffers) {
        final local = localById[serverOffer.id];
        if (local == null) {
          await JobOfferBox.box.add(serverOffer);
          addedCount++;
          LogManagement.logger.d("Offer ${serverOffer.id} added locally.");
        } else if (!JobOfferBox.customJobOfferComparison(serverOffer, local)) {
          await JobOfferBox.updateJobOffer(serverOffer);
          modifiedCount++;
          LogManagement.logger.d("Offer ${serverOffer.id} updated locally.");
        }
      }

      LogManagement.logger.i("✅ Synchronisation terminée : $modifiedCount offres modifiées, $addedCount offres ajoutées.");
    } catch (e, st) {
      LogManagement.logger.e("❌ Erreur lors de la synchronisation des offres d'emploi : $e");
    }
  }
}
*/