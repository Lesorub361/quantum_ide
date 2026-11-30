import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Web stub: the on-device PocketStrike runtime (dart:io / native plugins) is
/// Android-only, so the embedded workstation is unavailable on the web build.
final pocketStrikeExitProvider = Provider<VoidCallback>((ref) => () {});

class PocketStrikeHost extends StatelessWidget {
  const PocketStrikeHost({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            'PocketStrike on-device models are only available in the Android build.',
            textAlign: TextAlign.center,
          ),
        ),
      ),
    );
  }
}
