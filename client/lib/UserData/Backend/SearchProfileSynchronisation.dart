import '../../DeviceManagement/LogManagement.dart';
import '../../ServerCommunication/ApiServerCommunication.dart';
import 'SearchProfileBox.dart';
import 'UserInfoManagement.dart';

class SearchProfileSynchronisation {
  final ApiServerCommunication _api = ApiServerCommunication();

  Future<void> synchronizeSearchProfilesWithServer() async {

    await _api.initApiCommunication();

    if (!await _api.pingApiServer()) {
      LogManagement.logger.w("Unable to ping the server.");
      return;
    }

    try {
      // --- Étape 1 : récupérer les profils côté client et serveur ---
      final localProfiles = SearchProfileBox.box.values.toList();
      final serverProfiles = await _fetchServerProfiles();

      // Indexation par ID pour comparaison rapide
      final localById = {for (var p in localProfiles) p.id: p};
      final serverById = {for (var p in serverProfiles) p.id: p};

      int updatesSent = 0;

      // --- Étape 2 : synchroniser serveur à partir du local ---
      for (final local in localProfiles) {
        final server = serverById[local.id];
        if (server == null) {
          // Le profil local n’existe pas sur le serveur → créer
          await _api.createSearchProfile(local);
          updatesSent++;
          LogManagement.logger.d("⬆️ Profil ${local.id} added to the server.");
        } else if (!SearchProfileBox.customSearchProfileComparison(server, local)) {
          // Différence → mettre à jour le serveur
          await _api.updateSearchProfile(local);
          updatesSent++;
          LogManagement.logger.d("Profile ${local.id} updated on the server.");
        }
      }

      // --- Étape 3 : synchroniser local à partir du serveur ---
      for (final server in serverProfiles) {
        final local = localById[server.id];
        if (local == null) {
          // Nouveau profil depuis le serveur
          await SearchProfileBox.box.add(server);
          LogManagement.logger.d("Profile ${server.id} added locally.");
        } else if (!SearchProfileBox.customSearchProfileComparison(server, local)) {
          // Mise à jour locale
          await SearchProfileBox.updateSearchProfile(server);
          LogManagement.logger.d("Profile ${server.id} updated locally.");
        }
      }

      LogManagement.logger.i("End of synchronisation. $updatesSent sent to the server.");
    } catch (e, st) {
      LogManagement.logger.e("error while job offer synchronisation: $e");
    }
  }

  /// Récupère tous les profils côté serveur selon le rôle
  Future<List<dynamic>> _fetchServerProfiles() async {
    if (UserInfoManagement.role == "user") {
      return await _api.getUserSearchProfilesList(UserInfoManagement.selectedUserId);
    } else if (UserInfoManagement.role == "admin") {
      List<dynamic> allProfiles = [];
      final relatedUsers = UserInfoManagement.getUserInfoRelatedFromJson();
      for (final userId in relatedUsers) {
        final profiles = await _api.getUserSearchProfilesList(int.parse(userId));
        allProfiles.addAll(profiles);
      }
      return allProfiles;
    }
    return [];
  }
}
