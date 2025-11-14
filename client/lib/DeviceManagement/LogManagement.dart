
import 'package:intl/intl.dart';
import 'package:logger/logger.dart';
import 'dart:convert';
import 'dart:io';

import '../ServerCommunication/ApiServerCommunication.dart';
import '../UserData/Backend/UserInfoManagement.dart';

import 'package:path/path.dart' as p;

import 'FileManagement.dart';

class LogManagement {
   late File file;
   static late Logger logger;
   static String _baseLogFolder = "auxilim_client_log";

   LogManagement();

  Future<void> logInitialisation() async {
    // Create the client folder if not existing
    if (!FileManagement.checkFileLocation(p.join(await FileManagement.getTemporaryFolderPath(), _baseLogFolder))) {
      FileManagement.createFolder(p.join(await FileManagement.getTemporaryFolderPath(), _baseLogFolder));
    }

    await getDirectoryForLogRecord().whenComplete(
          () async {
            FileOutput fileOutPut = FileOutput(file: file);
            ConsoleOutput consoleOutput = ConsoleOutput();
            List<LogOutput> multiOutput = [fileOutPut, consoleOutput];

            // Checking if the folder that will hold the log file exists
            final currentTimeDateFormat = DateTime.now();
            String logFolder = await getLogFolder(currentTimeDateFormat);
            await FileManagement.createFolder(logFolder);

            logger = Logger(
                filter: ProductionFilter(),
                // Use the default LogFilter (-> only log in debug mode)
                printer: PrettyPrinter(
                    methodCount: 2,
                    // number of method calls to be displayed
                    errorMethodCount: 8,
                    // number of method calls if stacktrace is provided
                    lineLength: 120,
                    // width of the output
                    colors: false,
                    // Colorful log messages
                    printEmojis: false,
                    // Print an emoji for each log message
                    printTime: true // Should each log print contain a timestamp
                ),
                // Use the PrettyPrinter to format and print log
                output: MultiOutput(multiOutput) // send everything to console and to the file
            );
      },
    );
  }

   Future<String> getLogFolder(DateTime time) async {
     // This method will return the path of the log file of the day given as parameter

     // Convert the day into the folder name
     String lastFolderLogName = DateFormat('ddMMyyyy').format(time);
     return p.join(await FileManagement.getTemporaryFolderPath(), _baseLogFolder, lastFolderLogName);
   }


  Future<void> getDirectoryForLogRecord() async {
    final currentTimeDateFormat = DateTime.now();
    String logFolder = await getLogFolder(currentTimeDateFormat);

    String lastFolderLogName = DateFormat('ddMMyyyy').format(currentTimeDateFormat);

    // The file name will be different for each execution of the app
    // The file name will start with report- then the same name as the loth the date) and then the number index
    int index = 0;
    bool keepGoing = true;
    while (keepGoing) {
      // Build the report path
      if (FileManagement.checkFileLocation(p.join(logFolder, "report-" + lastFolderLogName + "-" + index.toString() + ".txt"))) {
        ++index;
      } else {
        file = File(p.join(logFolder, "report-" + lastFolderLogName + "-" + index.toString() + ".txt"));
        keepGoing = false;
      }
    }
  }

   Future<void> serverLogSynchronisation() async {
     // This method will check if the logs need to be sent to the server
     // Every 24 hours, the logs of the previous day need to be sent to the server
     LogManagement.logger.d("Start of the method to send the android client log to the server.");

     // Checking if the value is not 0, which means it's the first use of the app on this device
     final currentTimeDateFormat = DateTime.now();
     if (UserInfoManagement.lastLogUploadTime == "0") {
       UserInfoManagement.lastLogUploadTime = DateFormat('yyyy-MM-dd HH:mm:ss').format(currentTimeDateFormat);
       UserInfoManagement.writeUserInfoToJsonFile();
     }

     // Collect the list of the log folder in the app directory
     List<String> logDirectoryList = FileManagement.getEveryDirectoryInDirectory(p.join(await FileManagement.getTemporaryFolderPath(), _baseLogFolder));

     // Checking the value of UserInfoManagement lastLogUploadTime, converting the string value into date format
     final lastUploadTimeDateFormat = DateTime.parse(UserInfoManagement.lastLogUploadTime);
     LogManagement.logger.d("The last time the log were uploaded: " + lastUploadTimeDateFormat.toString());

     // Very log folder that is not the today need to be send to the server and deleted
     for (String logDirectory in logDirectoryList) {
       // Start to check if the log folder is not today log folder
         LogManagement.logger.d("This log folder need to be sent to the server: " + logDirectory);

         // Get the list of the files to sent
         List<String> logFileToSent = FileManagement.getEveryFilesInDirectory(logDirectory);
         LogManagement.logger.d("This is the number of files in this log directory: " + logFileToSent.length.toString());
         
         // Remove the current log file
         if (logFileToSent.isNotEmpty) {
           logFileToSent.removeLast();
         }

         // Upload every files in the log folder
         ApiServerCommunication apiServerCommunication = ApiServerCommunication();
         apiServerCommunication.initApiCommunication();
         for (String logFile in logFileToSent) {
           await apiServerCommunication.uploadLogFile(File(logFile), FileManagement.getFilenameFromFullPath(logFile));
           //File(logFile).delete();
         }

         // Change the value of UserInfoManagement lastLogUploadTime
         UserInfoManagement.lastLogUploadTime = DateFormat('yyyy-MM-dd HH:mm:ss').format(currentTimeDateFormat);
         UserInfoManagement.writeUserInfoToJsonFile();

         LogManagement.logger.d("End of the method to send the android client log to the server and delete the log folder.");
     }
     LogManagement.logger.d("End of the log synchronisation.");
   }
}


class FileLogOutput extends LogOutput {
  final File file;
  final bool overrideExisting;
  final Encoding encoding;

  FileLogOutput({
    required this.file,
    this.overrideExisting = false,
    this.encoding = utf8,
  });

  @override
  void output(OutputEvent event) {
    // Afficher dans la console
    for (var line in event.lines) {
      print(line);
    }
    // Écrire dans le fichier
    if (file.existsSync()) {
      file.writeAsStringSync(event.lines.join('\n') + '\n', mode: FileMode.append);
    }
  }
}