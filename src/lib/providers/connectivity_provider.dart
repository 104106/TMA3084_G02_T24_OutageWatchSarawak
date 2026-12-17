import 'package:flutter/foundation.dart';

/// Tracks network connectivity state for online-only flows such as UI-01
/// authentication so the UI can display a persistent offline warning banner
/// and disable submission gracefully when disconnected.
class ConnectivityProvider extends ChangeNotifier {
  bool _isOnline;

  ConnectivityProvider({this._isOnline = true});

  /// Whether the device currently has network connectivity.
  bool get isOnline => _isOnline;

  /// Updates connectivity state and notifies listeners if changed.
  void setOnline(bool value) {
    if (_isOnline == value) return;
    _isOnline = value;
    notifyListeners();
  }
}
