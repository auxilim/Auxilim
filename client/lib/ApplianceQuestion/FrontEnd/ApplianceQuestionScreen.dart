
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

import '../../DeviceManagement/FileManagement.dart';
import '../../DeviceManagement/LogManagement.dart';
import '../../ServerCommunication/ApiServerCommunication.dart';
import '../../Menu/CustomNavyBar.dart';
import '../BackEnd/ApplianceQuestion.dart';
import '../BackEnd/ApplianceQuestionBox.dart';
import 'ApplianceQuestionListScreen.dart';

class ApplianceQuestionScreen extends StatefulWidget {
  const ApplianceQuestionScreen({Key? key, required this.applianceQuestion}) : super(key: key);
  final ApplianceQuestion applianceQuestion;

  @override
  _ApplianceQuestionScreenState createState() => _ApplianceQuestionScreenState();
}

class _ApplianceQuestionScreenState extends State<ApplianceQuestionScreen> {
  // This variables for the question handling
  late String _questionType;

  // Controllers
  final formKey = GlobalKey<FormState>();
  TextEditingController textFieldApplianceQuestionController = TextEditingController();
  TextEditingController dateController = TextEditingController();
  TextEditingController intFieldApplianceQuestionController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  // Custom classes
  final ApiServerCommunication _apiServerCommunication = ApiServerCommunication();

  // Those are the variables for the upload question
  late String _filePath = "";

  // Those are the variables for the button question
  int? _buttonValue;
  String? _dropdownButton;
  late List<FocusNode> _focusNodes;

  // Those are the variables for the checkbox question
  String _checkBoxesUserAnswer = "";
  List<CheckBoxListTileModel> _checkBoxListTileModelList = [];
  bool _checkBoxesListBuild = false;  // This variable is used to avoid to add again new element to the checkbox question

  @override
  void initState() {
    _focusNodes = Iterable<int>.generate(10)
        .map((e) => FocusNode())
        .toList();

    // Choose if an answer need to be focused / pre-selected
    //_focusNodes[0].requestFocus();
  }

  @override
  void dispose() {
    super.dispose();
  }


  Widget _buildItem(String text, int value, FocusNode focusNode) {
    return ListTile(
      title: Text(text),
      leading: Radio<int>(
        groupValue: _buttonValue,
        value: value,
        onChanged: (int? value) {
          setState(() {
            _buttonValue = value;
          });
        },
        hoverColor: Colors.yellow,
        activeColor: Colors.pink,
        focusColor: Colors.purple,
        fillColor: WidgetStateColor.resolveWith((Set<WidgetState> states) {
          if (states.contains(WidgetState.hovered)) {
            return Colors.orange;
          } else if (states.contains(WidgetState.selected)) {
            return Colors.teal;
          } if (states.contains(WidgetState.focused)) {
            return Colors.blue;
          } else {
            return Colors.black12;
          }
        }),
        overlayColor: WidgetStateColor.resolveWith((Set<WidgetState> states) {
          if (states.contains(WidgetState.hovered)) {
            return Colors.lightGreenAccent;
          } if (states.contains(WidgetState.focused)) {
            return Colors.brown;
          } else {
            return Colors.white;
          }
        }),
        splashRadius: 25,
        toggleable: true,
        visualDensity: VisualDensity.compact,
        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
        focusNode: focusNode,
      ),
    );
  }


  @override
  Widget build(BuildContext context) {

    Widget defineDropDownButton(List answerPropositions) {
      List<DropdownMenuItem<String>> menuItems = [];
      if (answerPropositions[0] != "") {
        _dropdownButton ??= answerPropositions[0];
      } else {
        _dropdownButton ??= answerPropositions[1];
      }

      for (String answerProposition in answerPropositions) {
        if (answerProposition != "") {
          menuItems.add(DropdownMenuItem(value: answerProposition, child: Text(answerProposition)));
        }

      }
      return Center(
        child: Container(
            width: 250,
            padding: const EdgeInsets.symmetric(vertical: 5, horizontal: 15),
            decoration: BoxDecoration(
                color: Colors.greenAccent,
                borderRadius: BorderRadius.circular(30)),
          child: DropdownButton<String>(
            dropdownColor: Colors.greenAccent,
            focusColor: Colors.red,
            alignment: AlignmentDirectional.center,
            borderRadius: BorderRadius.circular(30),
            isExpanded: true,
            onChanged: (newValue) {
              setState(() {
                _dropdownButton = newValue;
              });
            },
            value: _dropdownButton,
            items: menuItems,
          ),
        ),
      );
    }

    Widget defineIntInput() {
      return TextField(
        decoration: const InputDecoration(),
        keyboardType: TextInputType.number,
        controller: intFieldApplianceQuestionController,
        inputFormatters: <TextInputFormatter>[
          FilteringTextInputFormatter.digitsOnly
        ], // Only numbers can be entered
      );
    }

    Widget defineTextFieldElement() {
      return TextFormField(
        keyboardType: TextInputType.multiline,
        minLines: 5,
        maxLines: 10,
        controller: textFieldApplianceQuestionController,
        decoration: const InputDecoration(
            border: OutlineInputBorder(
                borderRadius:
                BorderRadius.all(Radius.circular(20.0)))),
        validator: (value) {
          if (value!.isEmpty) {
            return 'Veuillez renseigner la description du problème';
          }
          return null;
        },
      );
    }

    List<Widget> defineButtonElement(List answerPropositions) {

      List<Widget> answerPropositionWidget = [];
      int index = 0;
      for (String answerProposition in answerPropositions) {
        if (answerProposition != "") {
          answerPropositionWidget.add(Container(
              margin: const EdgeInsets.all(15.0),
              padding: const EdgeInsets.all(3.0),
              decoration: BoxDecoration(
                  color: Colors.greenAccent,
                  border: Border.all(color: Colors.blueAccent, width: 2), borderRadius: const BorderRadius.all(Radius.circular(20))
              ),

              child: _buildItem(answerProposition, index, _focusNodes[index])));
          index = index + 1;
        }
      }

      return answerPropositionWidget;
    }

    Widget determineUploadElement() {
      return Form(
        key: formKey,
        child: Container(
          padding: const EdgeInsets.only(
              top: 8.0, left: 8.0, right: 8.0, bottom: 8.0),
          child: ElevatedButton(
            onPressed: () async {
              if (formKey.currentState!.validate()) {
                _filePath = FileManagement.getFilenameFromFullPath(await FileManagement.selectFile());
              }
            },
            child: const Text('Importer un fichier'),
          ),
        ),
      );
    }

    Widget determineCheckboxElement(List answerPropositions) {
      // Adding the answer propositions to the _checkBoxListTileModelList
      if (!_checkBoxesListBuild) {
        for (String checkBoxTitle in answerPropositions) {
          if (checkBoxTitle != "") {
            _checkBoxListTileModelList.add(new CheckBoxListTileModel(checkBoxTitle, false));
          }
        }
        _checkBoxesListBuild = true;
      }

      return SingleChildScrollView(
              child: ListView.builder(
                  itemCount: _checkBoxListTileModelList.length,
                  scrollDirection: Axis.vertical,
                  shrinkWrap: true,
                  controller: _scrollController,
                  itemBuilder: (BuildContext context, int index) {
                    final checkBoxListTileModel = _checkBoxListTileModelList[index];
                    return Card(
                      child: Container(
                        padding: new EdgeInsets.all(10.0),
                        child: Column(
                          children: <Widget>[
                            CheckboxListTile(
                              title: Text(checkBoxListTileModel.title),
                              value: checkBoxListTileModel.isCheck,
                              onChanged: (bool? value) {
                                setState(() {
                                  checkBoxListTileModel.isCheck = value!;
                                  _checkBoxesUserAnswer += checkBoxListTileModel.title+";";
                                });
                              },
                            ),
                          ],
                        ),
                      ),
                    );
                  }
              ),
      );
    }

    Widget determineDateElement() {
      return Center(
          child:TextField(
          controller: dateController, //editing controller of this TextField
          decoration: const InputDecoration(
            icon: Icon(Icons.calendar_today), //icon of text field
            labelText: "Enter Date" //label text of field
          ),
          readOnly: true,  // when true user cannot edit text
          onTap: () async {
            DateTime? pickedDate = await showDatePicker(
            context: context,
            initialDate: DateTime.now(), //get today's date
            firstDate: DateTime(1960), //DateTime.now() - not to allow to choose before today.
            lastDate: DateTime(2050)
            );

            print(pickedDate);  //get the picked date in the format => 2022-07-04 00:00:00.000
            String formattedDate = DateFormat('dd-MM-yyyy').format(pickedDate!); // format date in required form here we use yyyy-MM-dd that means time is removed
            print(formattedDate); //formatted date output using intl package =>  2022-07-04
            //You can format date as per your need

            setState(() {
            dateController.text = formattedDate; //set formatted date to TextField value.
            }
            );

                    },
          )
        );
    }

    Widget determineApplianceQuestionType() {
      // This method will return the right widget depending on the type of the appliance question
      List answerPropositions = ApplianceQuestionBox.parseApplianceQuestionPropositions(widget.applianceQuestion);
      LogManagement.logger.d("Start to answer this appliance question :${widget.applianceQuestion}");

      if (widget.applianceQuestion.questionType == "button" || widget.applianceQuestion.questionType == "generic_button") {
        _questionType = "button";
        return Column(
            mainAxisAlignment: MainAxisAlignment.start,
            children: defineButtonElement(answerPropositions)
        );
      } else if (widget.applianceQuestion.questionType == "text_field") {
        _questionType = "text_field";
        return defineTextFieldElement();
      } else if (widget.applianceQuestion.questionType == "dropdown_list") {
        _questionType = "dropdown_list";
        return defineDropDownButton(answerPropositions);
      } else if (widget.applianceQuestion.questionType == "int_field") {
        _questionType = "int_field";
        return defineIntInput();
      } else if (widget.applianceQuestion.questionType == "checkbox") {
        _questionType = "checkbox";

        return determineCheckboxElement(answerPropositions);
      } else if (widget.applianceQuestion.questionType == "date") {
        _questionType = "date";

        return determineDateElement();
      } else if (widget.applianceQuestion.questionType == "upload") {
        _questionType = "upload";
        return determineUploadElement();
      } else {
        return const Text(
            "Il y a un problème avec la question de l'employeur. Veuillez soumettre un ticket.");
      }
    }

    Future<void> sendUserDataWithApi() async {
      // This method will collect every data to send the user answer to the server

      // Initialize the api communication object
      _apiServerCommunication.initApiCommunication();

      // Determine exactly the user answer depending on the question type
      late String userData;
      if (_questionType == "button") {
        // The value is the position of the answer in the proposition answer
        List<String> rawData = widget.applianceQuestion.answerPropositions.split(";");

        userData = rawData[_buttonValue!];
      } else if (_questionType == "text_field") {
        userData = textFieldApplianceQuestionController.text;
      } else if (_questionType == "dropdown_list") {
        userData = _dropdownButton!;
      } else if (_questionType == "int_field") {
        userData = intFieldApplianceQuestionController.text;
      } else if (_questionType == "checkbox") {
        userData = _checkBoxesUserAnswer;
      } else if (_questionType == "date") {
        userData = dateController.text;
      } else if (_questionType == "upload") {
        userData = FileManagement.getFilenameFromFullPath(_filePath);

        // The file it self need to be sent to the server

      } else{
        userData = "unknown";
      }

      // Sending the request to the server if the user answer is not null
      // The file will be in the same place as the resumes
      if (_questionType == "upload") {
        _apiServerCommunication.uploadResumeFile(File(_filePath), FileManagement.getFilenameFromFullPath(_filePath));
      }

      await _apiServerCommunication.setApplianceQuestionAnswerDataFromUserId(userData, widget.applianceQuestion.id);
        }

    return Scaffold(
        floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
        appBar: AppBar(
        // Here we take the value from the MyHomePage object that was created by
        // the App.build method, and use it to set our appbar title.
          backgroundColor: Colors.blue,
          leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () {
            // Redirecting the user to the Job Search form screen
            Navigator.pushReplacement(
              context,
              PageRouteBuilder(
                pageBuilder: (context, animation1, animation2) => const ApplianceQuestionListScreen(),
                transitionDuration: Duration.zero,
                reverseTransitionDuration: Duration.zero,
              ),
            );
          },
        ),
        title: const Text("Question de l'employeur"),
      ),
      body:
        ListView(
          children: [
            Container(
              padding: const EdgeInsets.only(bottom: 15),
              child: Text(widget.applianceQuestion.questionText,
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 20),
                textAlign: TextAlign.center,
              ),
            ),
            determineApplianceQuestionType(),
          ],
        ),

      bottomNavigationBar: const CustomNavyBar(currentIndex: 0),
      floatingActionButton: FloatingActionButton.extended(
        label: const Text("Confirmer"),
        elevation: 5.0,
        onPressed: () async {
          // Send this appliance question to the server
          await sendUserDataWithApi();

          // Delete this appliance question from hive
          LogManagement.logger.d("The user pressed the button and this question will be deleted: " + widget.applianceQuestion.key.toString());
          ApplianceQuestionBox.box.delete(widget.applianceQuestion.key);

          // Redirecting to the appliance question list
          Navigator.pushReplacement(context, MaterialPageRoute(builder: (context) => const ApplianceQuestionListScreen()));

          // Print the snack bar
          const snackBar = SnackBar(
            content: Text('Merci de votre réponse.'),
          );
          ScaffoldMessenger.of(context).showSnackBar(snackBar);
        },
        icon: const Icon(Icons.add),
      )
    );
  }
}

class CheckBoxListTileModel {
  String title;
  bool isCheck;

  CheckBoxListTileModel(this.title, this.isCheck);
}