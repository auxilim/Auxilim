import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../JobOffer/BackEnd/JobOffer.dart';
import '../JobOffer/BackEnd/JobOfferChangeNotifier.dart';


class AppliedIconWidget extends StatefulWidget {
  AppliedIconWidget({Key? key, required this.jobOffer, required this.userId}) : super(key: key);
  JobOffer jobOffer;
  String userId;

  @override
  _AppliedIconWidgetState createState() => _AppliedIconWidgetState();
}

class _AppliedIconWidgetState extends State<AppliedIconWidget> {
  late bool _isApplied;

  void _toggleFavorite(FavoriteChangeNotifier _notifier){
    setState(() {
      if (!_isApplied) {
        _isApplied = true;
      }

      _notifier.isApplied = _isApplied;
    });
  }

  @override
  Widget build(BuildContext context) {
    FavoriteChangeNotifier _notifier = Provider.of<FavoriteChangeNotifier>(context);
    _isApplied = _notifier.isApplied;
    return IconButton(
      icon : _isApplied ? const Icon(Icons.access_time_filled_rounded) : const Icon(Icons.waving_hand_sharp),
      color: Colors.blue,
      onPressed: () {
        // Changing the state of the icon
        _toggleFavorite(_notifier);

        // Instantiate the api communication object
        //ApiServerCommunication apiServerCommunication = ApiServerCommunication();
        //apiServerCommunication.initApiCommunication();

        // Adding the job offer to a list and send the user query to the server
        //List<JobOffer> jobOfferList = [widget.jobOffer];
        //apiServerCommunication.sendJobOfferApplianceUserQuery(jobOfferList, widget.userId);
      }
    );
    }

}

class FavoriteTextWidget extends StatefulWidget {
  const FavoriteTextWidget({Key? key}) : super(key: key);

  @override
  _FavoriteTextWidgetState createState() => _FavoriteTextWidgetState();
}

class _FavoriteTextWidgetState extends State<FavoriteTextWidget> {
  @override
  Widget build(BuildContext context) {
    return Consumer<FavoriteChangeNotifier>(
        builder: (context, notifier, _) => Text("test")
    );
  }
}
