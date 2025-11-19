/*// Import standard pour les tests Flutter
import 'package:auxilim_client/main.dart';
import 'package:flutter_test/flutter_test.dart';

// Import http
import 'package:http/http.dart' as http;

// Import mockito pour générer les mocks
import 'package:mockito/annotations.dart';
import 'package:mockito/mockito.dart';

// Import de ta classe à tester
import 'package:auxilim_client/ServerCommunication/ApiServerCommunication.dart';

// Import du fichier généré automatiquement par mockito
import 'widget_test.mocks.dart'; // <- Attention adapte le chemin si besoin

@GenerateMocks([http.Client])
void main() {
  group('ApiServerCommunication', () {
    late ApiServerCommunication apiServer;
    late MockClient mockClient;

    setUp(() async {
      await initApp();
      mockClient = MockClient();
      apiServer = ApiServerCommunication(client: mockClient); // Injection du mock
    });

    test('pingApiServer returns true when response is 200', () async {
      when(mockClient.get(any)).thenAnswer(
            (_) async => http.Response('', 200),
      );

      bool result = await apiServer.pingApiServer();
      expect(result, true);
    });

    test('pingApiServer returns false when response is not 200', () async {
      when(mockClient.get(any)).thenAnswer(
            (_) async => http.Response('', 500),
      );

      bool result = await apiServer.pingApiServer();
      expect(result, false);
    });

    test('sendConnexionRequest returns true for valid credentials', () async {
      when(mockClient.post(any, body: anyNamed('body'), headers: anyNamed('headers')))
          .thenAnswer(
            (_) async => http.Response('{"userId": "123"}', 200),
      );

      bool result = await apiServer.sendConnexionRequest("testuser", "password123");
      expect(result, true);
    });

    test('sendConnexionRequest returns false for invalid credentials', () async {
      when(mockClient.post(any, body: anyNamed('body'), headers: anyNamed('headers')))
          .thenAnswer(
            (_) async => http.Response('null', 200),
      );

      bool result = await apiServer.sendConnexionRequest("wronguser", "wrongpass");
      expect(result, false);
    });

    test('sendSearchProfile returns profile ID when request is successful', () async {
      when(mockClient.post(any, body: anyNamed('body'), headers: anyNamed('headers')))
          .thenAnswer(
            (_) async => http.Response('42', 200),
      );

      int profileId = await apiServer.sendSearchProfile(
          "Developer", "Paris", "path/to/resume.pdf", "Title", "Company", "{}", "Active");
      expect(profileId, 42);
    });

    test('sendSearchProfile returns -1 when request fails', () async {
      when(mockClient.post(any, body: anyNamed('body'), headers: anyNamed('headers')))
          .thenAnswer(
            (_) async => http.Response('', 500),
      );

      int profileId = await apiServer.sendSearchProfile(
          "Developer", "Paris", "path/to/resume.pdf", "Title", "Company", "{}", "Active");
      expect(profileId, -1);
    });
  });
}

 */