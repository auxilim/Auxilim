import 'package:flutter/foundation.dart';


class FavoriteChangeNotifier with ChangeNotifier {

  FavoriteChangeNotifier();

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
