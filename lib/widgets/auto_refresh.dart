import 'dart:async';
import 'package:flutter/widgets.dart';

mixin AutoRefreshMixin<T extends StatefulWidget> on State<T> {
  Timer? _autoRefreshTimer;
  bool _autoRefreshInFlight = false;

  Duration get autoRefreshInterval => const Duration(seconds: 30);

  Future<void> handleAutoRefresh();

  void startAutoRefresh() {
    _autoRefreshTimer?.cancel();
    _autoRefreshTimer = Timer.periodic(
      autoRefreshInterval,
      (_) => _refreshIfVisible(),
    );
  }

  Future<void> _refreshIfVisible() async {
    if (!mounted || _autoRefreshInFlight) return;
    final route = ModalRoute.of(context);
    if (route?.isCurrent != true) return;

    _autoRefreshInFlight = true;
    try {
      await handleAutoRefresh();
    } finally {
      _autoRefreshInFlight = false;
    }
  }

  @override
  void dispose() {
    _autoRefreshTimer?.cancel();
    super.dispose();
  }
}
