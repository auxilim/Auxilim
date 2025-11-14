
import 'dart:io';
import 'dart:io' show Platform;
import 'package:flutter/material.dart';
import 'package:hive_flutter/adapters.dart';
import 'package:window_manager/window_manager.dart';
import 'package:window_size/window_size.dart';
import 'ApplianceQuestion/BackEnd/ApplianceQuestionBox.dart';
import 'ApplianceQuestion/FrontEnd/ApplianceQuestionListScreen.dart';
import 'DeviceManagement/FileManagement.dart';
import 'DeviceManagement/LogManagement.dart';
import 'JobOffer/BackEnd/JobOfferBox.dart';
import 'LoadingScreen/SplashScreen.dart';
import 'Parameter/ParameterScreen.dart';
import 'UserData/Backend/SearchProfileBox.dart';
import 'UserData/Backend/UserInfoManagement.dart';
import 'package:path/path.dart' as p;

import 'UserData/Frontend/HistoryScreen.dart';
import '../DeviceManagement/WindowsAuxilimNodeManagement.dart';

Future<void> initApp() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Check if the working folder exists
  if (!FileManagement.checkFileLocation(await FileManagement.getWorkingPath())) {
    FileManagement.createFolder(await FileManagement.getWorkingPath());
  }

  // Enable the driver_extension
  //enableFlutterDriverExtension();
  await Hive.initFlutter(p.join(await FileManagement.getWorkingPath(), "hive_boxes"));

  // This is required to debug the web view with chrome
  WidgetsFlutterBinding.ensureInitialized();

  // Initialisation of the log
  LogManagement logManagement = LogManagement();
  await logManagement.logInitialisation();
  LogManagement.logger.d("Success to init the log file.");

  // Initialisation of the hive databases
  await JobOfferBox.init();
  await SearchProfileBox.init();
  await ApplianceQuestionBox.init();

  // Initialisation of UserInfoManagement to load the values in memory from a json file
  await UserInfoManagement.init();

  // Start the Auxilim Executable
  WindowsAuxilimNodeManagement windowsAuxilimNodeManagement = WindowsAuxilimNodeManagement();
  windowsAuxilimNodeManagement.startAuxilimNodeProcess();

  // Inserting now some values on the beginning
  LogManagement.logger.d("Here is the size taken by the app folder: " + FileManagement.dirStatSync(await FileManagement.getWorkingPath()));

  // Starting windows platform specifics
  if (Platform.isWindows) {
    setWindowTitle('Auxilim');
    WindowManager.instance.setMinimumSize(const Size(400, 719));
    WindowManager.instance.setMaximumSize(const Size(500, 890));

    // Follow this tutorial to change window size
    // https://stackoverflow.com/questions/69755091/set-min-max-screen-size-in-flutter-windows
    setWindowMaxSize(const Size(500, 890));
    setWindowMinSize(const Size(500, 890));
  }

  // Add the type of the platform to the logs
  if (Platform.isWindows) {
    LogManagement.logger.d("The current client is running on Windows");
  } else if (Platform.isAndroid) {
    LogManagement.logger.d("The current client is running on Android");
  } else {
    LogManagement.logger.d("Unable to determine to type of platform the client is running on.");
  }
}

void main() async {
  // Init the app
  await initApp();

  // Start the app
  runApp(const AuxilimMain());
}

class AuxilimMain extends StatelessWidget {
  const AuxilimMain({Key? key}) : super(key: key);

  Future<void> initApp() async {
    return initApp();
  }

  @override
  Widget build(BuildContext context) {

    return MaterialApp(
      title: 'Auxilim',
      initialRoute: '/',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        primarySwatch: Colors.blue,
      ),
      home:  const SplashScreen(),
    );
  }
}

class AuxilimMainWidget extends StatelessWidget {
  const AuxilimMainWidget({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final PageController controller = PageController();
    return PageView(
      /// [PageView.scrollDirection] defaults to [Axis.horizontal].
      /// Use [Axis.vertical] to scroll vertically.
      controller: controller,
      children: const <Widget>[
        JobOfferHistoryScreen(),
        ApplianceQuestionListScreen(),
        ParameterScreen()
      ],
    );
  }
}

