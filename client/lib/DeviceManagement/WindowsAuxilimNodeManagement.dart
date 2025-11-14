import 'dart:io';
import 'package:path/path.dart' as p;

import '../UserData/Backend/UserInfoManagement.dart';
import 'FileManagement.dart';
import 'LogManagement.dart';

class WindowsAuxilimNodeManagement {
  // This class contains every methods to interact with the auxilim node running in a Windows host
  String _auxilimNodeExecutableName = "AuxilimNode.exe";

  String getWindowsAuxilimNodeLocation() {
    // This method will provide the location of the Auxilim Executable
    String currentPath = Directory.current.path;
    List fullPathPart = currentPath.split("\\");
    fullPathPart.remove("windows_client_data");
    String auxilimNodeExecutablePath = p.join(fullPathPart.join("\\"), _auxilimNodeExecutableName);

    if (FileManagement.checkFileLocation(auxilimNodeExecutablePath)) {
      LogManagement.logger.d("Success to find the AuxilimNode executable: " + auxilimNodeExecutablePath);
      return auxilimNodeExecutablePath;
    } else {
      LogManagement.logger.e("Fail to find the AuxilimNode executable:" + auxilimNodeExecutablePath);
      return "";
    }
  }

  Future<void> startAuxilimNodeProcess() async {
    // Start the Auxilim Node Executable
    try {
      String auxilimNodeFilePath = getWindowsAuxilimNodeLocation();
      //String auxilimNodeFilePath = "C:\\Users\\mouge\\AppData\\Auxilim\\AuxilimNode.exe";

      if (auxilimNodeFilePath != "" && UserInfoManagement.auxilimNodeExecution == "none") {
        LogManagement.logger.d("Success to find the Auxilim node executable. Path: " + auxilimNodeFilePath);

        // Start the Auxilim node executable in the AuxilimNode default folder
        var process = await Process.start(auxilimNodeFilePath, [], workingDirectory: FileManagement.getPathFromFilePath(auxilimNodeFilePath));

        // Update the UserInfoManagement.auxilimNodeExecution value
        UserInfoManagement.auxilimNodeExecution = "executed";
        UserInfoManagement.writeUserInfoToJsonFile();
      } else {
        LogManagement.logger.d("The condition are not validated to start the Auxilim node executable.");
      }

    } on Exception catch (e) {
      LogManagement.logger.e("There has been an error while trying to start the Auxilim Node: " + e.toString());
      return;
    }
  }

  void enableWindowsScheduledTask() {
    // This method will change the
  }
}