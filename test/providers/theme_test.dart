import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:inventory_app/core/theme/theme_provider.dart';

Future<ThemeModeNotifier> makeNotifier() async {
  final notifier = ThemeModeNotifier();
  // Allow the async _load() inside the constructor to complete
  await Future.delayed(Duration.zero);
  return notifier;
}

void main() {
  group('ThemeModeNotifier', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
    });

    test('initial state is light when no preference is stored', () async {
      final notifier = await makeNotifier();
      expect(notifier.state, ThemeMode.light);
    });

    test('restores dark mode from stored preference', () async {
      SharedPreferences.setMockInitialValues({'theme_mode': 'dark'});
      final notifier = await makeNotifier();
      expect(notifier.state, ThemeMode.dark);
    });

    test('toggle switches light → dark', () async {
      final notifier = await makeNotifier();
      expect(notifier.state, ThemeMode.light);
      await notifier.toggle();
      expect(notifier.state, ThemeMode.dark);
    });

    test('toggle switches dark → light', () async {
      SharedPreferences.setMockInitialValues({'theme_mode': 'dark'});
      final notifier = await makeNotifier();
      await notifier.toggle();
      expect(notifier.state, ThemeMode.light);
    });

    test('toggle persists the new value to SharedPreferences', () async {
      final notifier = await makeNotifier();
      await notifier.toggle(); // light → dark
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('theme_mode'), 'dark');
    });

    test('double toggle returns to original state', () async {
      final notifier = await makeNotifier();
      await notifier.toggle();
      await notifier.toggle();
      expect(notifier.state, ThemeMode.light);
    });
  });
}
