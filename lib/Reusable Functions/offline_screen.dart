import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';

import 'reusable_functions.dart';

/// Wraps the app navigator so a network change never pushes or replaces a route.
class OfflineScreenController with WidgetsBindingObserver {
  OfflineScreenController({Connectivity? connectivity})
    : _connectivity = connectivity ?? Connectivity();

  final Connectivity _connectivity;
  final _online = ValueNotifier<bool?>(null);
  StreamSubscription<List<ConnectivityResult>>? _subscription;
  bool _hasConnected = false;
  int _revision = 0;

  void start() {
    WidgetsBinding.instance.addObserver(this);
    _subscription = _connectivity.onConnectivityChanged.listen((results) {
      // A change event supersedes any check already in flight.
      _revision++;
      _update(results.hasConnectivity);
    }, onError: (Object error) => _check());
    _check();
  }

  Future<void> _check() async {
    final revision = ++_revision;
    try {
      final results = await _connectivity.checkConnectivity().timeout(
        const Duration(seconds: 3),
      );
      if (revision == _revision) _update(results.hasConnectivity);
    } catch (error) {
      // An unavailable platform plugin should not block app startup.
      debugPrint('Network check failed: $error');
      if (revision == _revision && _online.value == null) _update(true);
    }
  }

  void _update(bool online) {
    if (online) _hasConnected = true;
    _online.value = online;
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _check();
  }

  // Keep the system back button from popping a hidden page or dialog.
  @override
  Future<bool> didPopRoute() async => _online.value == false;

  Widget build(BuildContext context, Widget? navigator) {
    return ValueListenableBuilder<bool?>(
      valueListenable: _online,
      child: navigator,
      builder: (context, online, child) {
        if (online == null) {
          return const DecoratedBox(
            decoration: BoxDecoration(gradient: GradientColors.primaryGradient),
          );
        }
        return Stack(
          fit: StackFit.expand,
          children: [
            // Delay login on an offline launch, then preserve the entire stack.
            if (_hasConnected)
              Visibility(visible: online, maintainState: true, child: child!),
            if (!online) OfflineScreen(onRetry: _check),
          ],
        );
      },
    );
  }

  void dispose() {
    _revision++;
    WidgetsBinding.instance.removeObserver(this);
    _subscription?.cancel();
    _online.dispose();
  }
}

class OfflineScreen extends StatelessWidget {
  const OfflineScreen({super.key, required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Material(
        color: Colors.white,
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(24, 30, 24, 12),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 304),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SvgPicture.asset(
                      'Assets/offline_tower.svg',
                      width: 74,
                      height: 70,
                      excludeFromSemantics: true,
                    ),
                    const SizedBox(height: 36),
                    const Text(
                      "“Oops! You're Offline.”",
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Colors.black,
                        fontSize: 16.5,
                        height: 1.2,
                        letterSpacing: 0.55,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      'Looks like your internet took a little break. Please '
                      'reconnect and try again!',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Color(0xFF666666),
                        fontSize: 12.5,
                        height: 1.2,
                        letterSpacing: 0.45,
                      ),
                    ),
                    const SizedBox(height: 14),
                    _retryButton(context),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _retryButton(BuildContext context) {
    return TextButton(
      onPressed: onRetry,
      style: TextButton.styleFrom(
        minimumSize: const Size(100, 38),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
        foregroundColor: Colors.white,
        textStyle: Theme.of(context).textTheme.labelLarge?.copyWith(
          fontSize: 16,
          height: 1.25,
          letterSpacing: 0.35,
        ),
        backgroundBuilder: (context, states, child) => Ink(
          decoration: ShapeDecoration(
            shape: const StadiumBorder(),
            gradient: LinearGradient(
              begin: const Alignment(-0.25, 0.55),
              end: Alignment.topRight,
              colors: GradientColors.primaryGradient.colors,
            ),
          ),
          child: child,
        ),
      ),
      child: const Text('Okay'),
    );
  }
}
