import 'package:flutter/material.dart';

import '../ApplianceQuestion/BackEnd/ApplianceQuestionJson.dart';
import '../ApplianceQuestion/FrontEnd/ApplianceQuestionListScreen.dart';
import '../Parameter/ParameterScreen.dart';
import '../UserData/Backend/UserInfoManagement.dart';
import '../UserData/Frontend/HomeScreen.dart';
import '../ApplianceQuestion/BackEnd/ApplianceQuestionListenable.dart';


class CustomNavyBar extends StatefulWidget {
  const CustomNavyBar({Key? key, required this.currentIndex}) : super(key: key);
  final int currentIndex;

  @override
  State<CustomNavyBar> createState() => _CustomNavyBarState(currentIndex: currentIndex);
}

class _CustomNavyBarState extends State<CustomNavyBar> {
  _CustomNavyBarState({required this.currentIndex});
  int currentIndex;
  late final int questionsCount = ApplianceQuestionJson.getAllUnAnsweredQuestions().length;

  void _onItemTapped(int index) {
    setState(() {
      if (index == 0) {
        Navigator.pushReplacement(
          context,
          PageRouteBuilder(
            pageBuilder: (context, animation1, animation2) => HomeScreen(),
            transitionDuration: Duration.zero,
            reverseTransitionDuration: Duration.zero,
          ),
        );
      }
      if (index == 1) {
        Navigator.pushReplacement(
          context,
          PageRouteBuilder(
            pageBuilder: (context, animation1, animation2) => ApplianceQuestionListScreen(),
            transitionDuration: Duration.zero,
            reverseTransitionDuration: Duration.zero,
          ),
        );
      }
      if (index == 2) {
        Navigator.pushReplacement(
          context,
          PageRouteBuilder(
            pageBuilder: (context, animation1, animation2) => const ParameterScreen(),
            transitionDuration: Duration.zero,
            reverseTransitionDuration: Duration.zero,
          ),
        );
      }
      currentIndex = index;
    });
  }

  Widget buildErrorParameterIcon() {
    return Stack(
      alignment: Alignment.topRight,
      children: [
        const SizedBox(
            width: 75,
            child: Icon(Icons.settings)
        ),
        Positioned(
          top: -5,
          right: -2,
          child: Container(
              padding: EdgeInsets.all(1),
              decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.red
              ),
              child: Image.asset('../assets/icons/exclamation-mark.png',
                fit: BoxFit.contain,
                width: 20,)
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        border: Border.all(width: 2),
        shape: BoxShape.rectangle,
        // You can use like this way or like the below line
        //borderRadius: new BorderRadius.circular(30.0),
      ),
      child: BottomNavigationBar(
        elevation: 3,
        currentIndex: currentIndex,
          selectedItemColor: Colors.deepPurple,
          unselectedItemColor: Colors.blue,
          backgroundColor: Colors.black12,
          onTap: _onItemTapped,
          //fixedColor: Colors.blue,
          items: <BottomNavigationBarItem>[
            BottomNavigationBarItem(
              icon: Icon(Icons.account_circle_rounded),
              label: 'Profils',
            ),
            BottomNavigationBarItem(
              icon: Stack(
                alignment: Alignment.topRight,
                children: [
                  const SizedBox(
                      width: 75,
                      child: Icon(Icons.question_mark)),
                  Positioned(
                    top: -8,
                    right: -3,
                    child: Container(
                      padding: EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Colors.red,
                        shape: BoxShape.circle,
                      ),
                      child: Text(
                        questionsCount.toString(),
                        style: TextStyle(color: Colors.white, fontSize: 12),
                      ),
                    ),
                  ),
                ],
              ),
              label: 'Questions',
            ),
            BottomNavigationBarItem(
              //icon: UserInfoManagement.indeedIdentification != "F" ? Icon(Icons.settings) : buildErrorParameterIcon(),
              icon: Icon(Icons.settings),
              label: 'Paramètres',
            ),
          ],
        ),
    );
  }
}
