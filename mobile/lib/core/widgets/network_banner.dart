import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:shagun/core/localization/language.dart';
import 'package:shagun/core/theme/app_colors.dart';

/// Shows only the device's lack of a network connection. API failures are handled separately.
class NetworkBanner extends StatefulWidget {
  const NetworkBanner({super.key, required this.child, this.connectivity});
  final Widget child;
  final Connectivity? connectivity;

  @override
  State<NetworkBanner> createState() => _NetworkBannerState();
}

class _NetworkBannerState extends State<NetworkBanner> with WidgetsBindingObserver {
  late final Connectivity _connectivity;
  StreamSubscription<List<ConnectivityResult>>? _subscription;
  bool _offline = false;
  int _revision = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _connectivity = widget.connectivity ?? Connectivity();
    _subscription = _connectivity.onConnectivityChanged.listen(_update, onError: (Object _) {});
    _check();
  }

  void _update(List<ConnectivityResult> results) {
    _revision++;
    if (!mounted || results.isEmpty) return;
    final offline = results.every((result) => result == ConnectivityResult.none);
    if (_offline != offline) setState(() => _offline = offline);
  }

  Future<void> _check() async {
    final revision = _revision;
    try {
      final results = await _connectivity.checkConnectivity();
      if (mounted && revision == _revision) _update(results);
    } catch (_) {
      // A platform check failure does not prove that the device is offline.
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _check();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _subscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(children: [
      if (_offline) Material(
        color: AppColors.warnSoft,
        child: SafeArea(bottom: false, child: Semantics(
          liveRegion: true,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: Row(children: [
              const Icon(Icons.wifi_off_rounded, color: AppColors.warn, size: 20),
              const SizedBox(width: 10),
              Expanded(child: Text(context.tr('No network connection. Check Wi-Fi or mobile data.'),
                  style: const TextStyle(color: AppColors.ink, fontSize: 13, fontWeight: FontWeight.w600))),
            ]),
          ),
        )),
      ),
      Expanded(
        key: const ValueKey('network-banner-content'),
        child: MediaQuery(
          data: _offline ? MediaQuery.of(context).removePadding(removeTop: true) : MediaQuery.of(context),
          child: widget.child,
        ),
      ),
    ]);
  }
}
