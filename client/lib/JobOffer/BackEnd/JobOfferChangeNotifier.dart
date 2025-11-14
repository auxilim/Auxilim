import 'package:flutter/foundation.dart';

import 'JobOffer.dart';

class FavoriteChangeNotifier with ChangeNotifier {
  JobOffer jobOffer;

  FavoriteChangeNotifier(this.jobOffer);

  bool get isFavorite => false;

  bool get isApplied => false;

  set isFavorite(bool isFavorite) {
    //jobOffer.isFavorite = isFavorite;
    //JobOfferBox.box.put(jobOffer.key(), jobOffer);
    notifyListeners();
  }

  set isApplied(bool isApplied) {
    //jobOffer.isApplied = isApplied;
    //JobOfferBox.box.put(jobOffer.key(), jobOffer);
    notifyListeners();
  }
}
