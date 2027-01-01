import 'package:flutter/foundation.dart';

/// Holds a verified-destination notice until an eligible session can use it.
class NoticeInbox extends ChangeNotifier {
  bool _open = false;
  bool _foreground = false;
  bool consentDone = false;
  bool enabling = false;
  bool canCopy = false;

  void requestOpen() {
    _open = true;
    notifyListeners();
  }

  void requestForeground() {
    _foreground = true;
    notifyListeners();
  }

  bool takeOpen() {
    final v = _open;
    _open = false;
    return v;
  }

  bool takeForeground() {
    final v = _foreground;
    _foreground = false;
    return v;
  }

  void changed() => notifyListeners();

  /// Called on logout: no queued navigation survives.
  void clear() {
    _open = false;
    _foreground = false;
  }
}
