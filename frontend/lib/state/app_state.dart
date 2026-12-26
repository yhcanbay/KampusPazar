import 'package:flutter/foundation.dart';

/// Ekranların paylaştığı durum. Uygulamadaki tek [ChangeNotifier]'dır.
class AppState extends ChangeNotifier {
  int _selectedTab = 0;

  /// Alt menüde seçili sekmenin sırası; 0, Defter'dir.
  int get selectedTab => _selectedTab;

  void selectTab(int index) {
    if (index == _selectedTab) return;
    _selectedTab = index;
    notifyListeners();
  }
}
