import 'dart:async';
import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:path_provider/path_provider.dart';

import 'LogManagement.dart';

import 'package:path/path.dart' as p;


class FileManagement {

  static String _windowsUsername = Platform.environment['USERNAME']!;
  static String log_folder = p.join("..", "logs");

  static String getPathFromFilePath(String fullPath) {
    // This method will separate the filename at the end to the rest of the path
    if (Platform.isWindows) {
      List fullPathPart = fullPath.split("\\");
      fullPathPart.removeLast();
      return fullPathPart.join("\\");
    } else {
      List fullPathPart = fullPath.split("/");
      return fullPathPart.removeLast().join("/");
    }
  }

  static String getFilenameFromFullPath(String fullPath) {
    // This method will separate the filename at the end to the rest of the path
    if (Platform.isWindows) {
      List fullPathPart = fullPath.split("\\");
      return fullPathPart.last;
    } else {
      List fullPathPart = fullPath.split("/");
      return fullPathPart.last;
    }
  }

  static String dirStatSync(String dirPath) {
    int totalSize = 0;
    var dir = Directory(dirPath);
    try {
      if (dir.existsSync()) {
        dir.listSync(recursive: true, followLinks: false)
            .forEach((FileSystemEntity entity) {
          if (entity is File) {
            totalSize += entity.lengthSync();
          }
        });
      }
    } catch (e) {
      LogManagement.logger.e("There has been an error trying to get the size of a folder. Here is the error: $e");
    }

    return totalSize.toString();
  }

  static Future<String> selectFile() async {

    FilePickerResult? result = await FilePicker.platform.pickFiles();
    if(result != null) {
      File file = File(result.files.single.path!);
      //file.readAsBytes();
      return file.path;

    } else {
      // User canceled the picker
      return "";
    }
  }

  static Future<String> getTemporaryFolderPath() async {
    Directory tempDir = await getTemporaryDirectory();
    return tempDir.path;
  }

  static Future<String> getWorkingPath() async {
    // This method will return the base ath that will be used to store the user data and the logs
    var directory;
    if (Platform.isWindows) {
      // The default path for Windows is C:\Users\user\Documents which delete every files in it
      return p.join(Directory.current.path, "client_data");
    } else if (Platform.isAndroid) {
      // The default path for android is /data/data/fr.auxilim.android_client
      directory = await getApplicationDocumentsDirectory();
      return directory.path;
    } else {
      return directory.path;
    }
  }

  static Future<void> creationFile(String newFilePath, String fileContent) async {
    try {
      final path = p.join(await getWorkingPath(), newFilePath);
      File file = File(path);
      await file.writeAsString(fileContent);
      LogManagement.logger.d("Success to create the file: $path");
    } on Exception catch (e) {
      LogManagement.logger.e("Fail to create the file: $newFilePath. Here is the error: $e");
    }
  }

  static Future<String> createFolder(String cow) async {
    final folderName = cow;
    final path = Directory(folderName);
    if ((await path.exists())) {
      return path.path;
    } else {
      path.create(recursive: true);
      return path.path;
    }
  }

  static String readFile(String filePath) {
    if (checkFileLocation(filePath)) {
      File file = File(filePath);
      return file.readAsStringSync();
    } else {
      return "none";
    }
  }

  static List<String> getEveryFilesInDirectory(String directoryPath) {
    List<String> fileNameList = [];
    try {
      List<FileSystemEntity> test = Directory(directoryPath).listSync().whereType<File>().toList();

      for (FileSystemEntity file in test) {
        fileNameList.add(file.path);
      }
    } catch (e) {
      LogManagement.logger.d("Issue trying to search the directory $directoryPath: $e");
    }

    return fileNameList;
  }

  static List<String> getEveryDirectoryInDirectory(String directoryPath) {
    List<String> fileNameList = [];
    try {
      List<FileSystemEntity> test = Directory(directoryPath).listSync().whereType<Directory>().toList();

      for (FileSystemEntity file in test) {
        fileNameList.add(file.path);
      }
    } catch (e) {
      LogManagement.logger.d("Issue trying to search the directory $directoryPath: $e");
    }

    return fileNameList;
  }

  static bool checkFileLocation(String filePath) {
    // This method will check if the file path given as parameter really exist
    return File(filePath).existsSync();
  }

  static Future<String> getWindowsHostname() async {
    if (!Platform.isWindows) {
      return "O";
    }

    try {
      final result = await Process.run('hostname', []);
      if (result.exitCode == 0) {
        return result.stdout.toString().trim();
      } else {
        LogManagement.logger.d('Erreur lors de l’exécution de hostname: ${result.stderr}');
      }
    } catch (e) {
      LogManagement.logger.d('Exception lors de la récupération du nom d’hôte: $e');
    }
    return "0";
  }
}
