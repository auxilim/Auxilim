import 'package:intl/intl.dart';
import 'package:logger/logger.dart';
import 'dart:convert';
import 'dart:io';

import '../ServerCommunication/ApiServerCommunication.dart';
import '../UserData/Backend/UserInfoManagement.dart';
import 'FileManagement.dart';

import 'package:path/path.dart' as p;

class LogManagement {
  static late Logger logger;

  static String _defaultLogFile = "auxilim_client.log";
  static String log_folder = p.join("..", "logs");
  late File mainLogFile;

  LogManagement();

  /// Appelée au démarrage de l'app :
  /// - Envoie le log précédent s'il existe
  /// - Crée un nouveau fichier de log
  /// - Initialise le Logger
  Future<void> initialize() async {
    // Ensure logs folder exists
    if (!FileManagement.checkFileLocation(log_folder)) {
      await FileManagement.createFolder(log_folder);
      await Future.delayed(Duration(seconds: 1));
    }

    mainLogFile = File(p.join(log_folder, _defaultLogFile));

    // 1) Si un fichier auxilim_client.log existe déjà → le renvoyer avant d'écrire dessus
    String logSentOutput;
    if (mainLogFile.existsSync() && mainLogFile.lengthSync() > 0) {
      logSentOutput =  await _archiveAndSendPreviousLog(mainLogFile);
    } else {
      logSentOutput = "No file to send";
    }

    // 2) On recrée un fichier vierge pour cette session
    mainLogFile.writeAsStringSync("");

    // 3) Installer le logger
    logger = Logger(
      filter: ProductionFilter(),
      printer: PrettyPrinter(
        methodCount: 2,
        errorMethodCount: 8,
        lineLength: 120,
        colors: false,
        printEmojis: false,
        printTime: true,
      ),
      output: FileLogOutput(file: mainLogFile),
    );

    logger.i("Log system initialised (fresh session).");
    logger.d("This is the output to send the previous log file: " + logSentOutput);
  }

  /// Renomme + envoie le fichier précédent
  Future<String> _archiveAndSendPreviousLog(File previousLog) async {
    final now = DateTime.now();
    final timestamp = DateFormat('ddMMyyyy_HHmmss').format(now);

    String archiveFilePath =
    p.join(log_folder, "auxilim_client_$timestamp.log");

    File archivedLog = previousLog.renameSync(archiveFilePath);

    ApiServerCommunication api = ApiServerCommunication();
    String logSentOutput = await api.uploadLogFile(
      archivedLog,
      p.basename(archivedLog.path),
    );

    return logSentOutput;
  }
}

class FileLogOutput extends LogOutput {
  final File file;
  final Encoding encoding;

  FileLogOutput({
    required this.file,
    this.encoding = utf8,
  });

  @override
  void output(OutputEvent event) {
    for (var line in event.lines) {
      print(line); // console output
      file.writeAsStringSync(line + '\n',
          mode: FileMode.append, encoding: encoding);
    }
  }
}
