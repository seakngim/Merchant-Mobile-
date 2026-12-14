import 'package:flutter/foundation.dart';

import 'mock_photo.dart';

/// Mock state for the store's public media + pin (front-end only).
/// The store-area screens read it; entry points may set [cover] / [logo]
/// after `pickPhoto(...)`. `StoreLocationScreen` updates [address] on confirm.
class StoreMedia extends ChangeNotifier {
  StoreMedia._();
  static final instance = StoreMedia._();

  MockPhoto? cover;
  MockPhoto? logo;

  /// Street line of the store pin ("No. 42, St. 278, BKK1").
  String address = 'No. 42, St. 278, BKK1';
  String area = 'Chamkarmon';
  String landmark = 'Ground floor · red shopfront, next to the pharmacy';

  void setCover(MockPhoto? p) {
    cover = p;
    notifyListeners();
  }

  void setLogo(MockPhoto? p) {
    logo = p;
    notifyListeners();
  }

  void setAddress(String street, {String? area, String? landmark}) {
    address = street;
    if (area != null) this.area = area;
    if (landmark != null) this.landmark = landmark;
    notifyListeners();
  }
}
