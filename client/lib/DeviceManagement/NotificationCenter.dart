import 'package:local_notifier/local_notifier.dart';

class NotificationCenter {
  // This class will handle every on the app, no matter the platform

  Future<void> createWindowsOtPNotification() async {
    // This function will create a notification to notice the user an otp is waiting
    await localNotifier.setup(
      appName: 'Alerte Identification Auxilim',
      // The parameter shortcutPolicy only works on Windows
      shortcutPolicy: ShortcutPolicy.requireCreate,
    );

    LocalNotification notification = LocalNotification(
      title: "Code de connexion Indeed",
      body: "Un code unique vous a été envoyé par mail pour l'identification Indeed. Renseignez le au plus vite dans l'application Auxilim.",
    );
    notification.onShow = () {
      print('onShow ${notification.identifier}');
    };
    notification.onClose = (closeReason) {
      // Only supported on windows, other platforms closeReason is always unknown.
      switch (closeReason) {
        case LocalNotificationCloseReason.userCanceled:
        // do something
          break;
        case LocalNotificationCloseReason.timedOut:
        // do something
          break;
        default:
      }
      print('onClose  - $closeReason');
    };
    notification.onClick = () {
      print('onClick ${notification.identifier}');
    };
    notification.onClickAction = (actionIndex) {
      print('onClickAction ${notification.identifier} - $actionIndex');
    };

    notification.show();
  }

}