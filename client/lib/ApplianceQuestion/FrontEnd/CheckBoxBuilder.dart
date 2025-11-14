import 'package:flutter/material.dart';

class CheckBoxListTileBuild extends StatefulWidget {
  @override
  CheckBoxListTileBuild({Key? key, required this.checkboxContentList}) : super(key: key);
  CheckBoxListTileBuildState createState() => new CheckBoxListTileBuildState(checkboxContentList: checkboxContentList);
  List checkboxContentList;
}

class CheckBoxListTileBuildState extends State<CheckBoxListTileBuild> {
  CheckBoxListTileBuildState({Key? key, required this.checkboxContentList});
  List checkboxContentList;
  bool _checkboxParseStart = false;
  List<CheckBoxListTileModel> checkBoxListTileModelList = [];

  void getCheckBoxListTileModelList() {
    // This method will create a checkbox for each answer proposition
    for (String checkBoxTitle in checkboxContentList) {
      checkBoxListTileModelList.add(new CheckBoxListTileModel(checkBoxTitle, false));
    }
  }

  @override
  Widget build(BuildContext context) {
    // Every answer propositions will be created into CheckBoxListTileModel to have the answer proposition and checkbox associated

    if (!_checkboxParseStart) {
      getCheckBoxListTileModelList();
      _checkboxParseStart = true;
    }

    return ListView.builder(
        itemCount: checkBoxListTileModelList.length,
        scrollDirection: Axis.vertical,
        shrinkWrap: true,
        itemBuilder: (BuildContext context, int index) {
          final checkBoxListTileModel = checkBoxListTileModelList[index];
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
                      });
                    },
                  ),
                ],
              ),
            ),
          );
        }

    );
  }

}

class CheckBoxListTileModel {
  String title;
  bool isCheck;

  CheckBoxListTileModel(this.title, this.isCheck);
}