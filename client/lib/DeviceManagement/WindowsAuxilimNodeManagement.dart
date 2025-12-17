import 'dart:io';
import 'package:path/path.dart' as p;

import '../UserData/Backend/UserInfoManagement.dart';
import 'FileManagement.dart';
import 'LogManagement.dart';

class WindowsAuxilimNodeManagement {
  // This class contains every methods to interact with the auxilim node running in a Windows host
  late final String _auxilimNodeExecutablePath;

  WindowsAuxilimNodeManagement() {
    final relative = p.join("..", "AuxilimNode.exe");
    _auxilimNodeExecutablePath = p.normalize(p.absolute(relative));
  }

  String getWindowsAuxilimNodeLocation() {
    // This method will provide the location of the Auxilim Executable

    if (FileManagement.checkFileLocation(_auxilimNodeExecutablePath)) {
      return _auxilimNodeExecutablePath;
    } else {
      LogManagement.logger.e("Fail to find the AuxilimNode executable:" + _auxilimNodeExecutablePath);
      return "";
    }
  }

  Future<void> startAuxilimNodeProcess() async {
    // Start the Auxilim Node Executable
    try {
      String auxilimNodeFilePath = getWindowsAuxilimNodeLocation();

      if (auxilimNodeFilePath != "") {
        LogManagement.logger.d("Success to find the Auxilim node executable. Path: " + auxilimNodeFilePath);

        // Start the Auxilim node executable in the AuxilimNode default folder
        LogManagement.logger.d("working directory! " + p.dirname(auxilimNodeFilePath));
        var process = await Process.start(auxilimNodeFilePath, [], workingDirectory: p.dirname(auxilimNodeFilePath));
        int code = await process.exitCode;
        LogManagement.logger.d("The Auxilim process end with this exit code: " + code.toString());

        // Update the UserInfoManagement.auxilimNodeExecution value
      } else {
        LogManagement.logger.d("The condition are not validated to start the Auxilim node executable.");
      }

    } on Exception catch (e) {
      LogManagement.logger.e("There has been an error while trying to start the Auxilim Node: " + e.toString());
      return;
    }
  }

}