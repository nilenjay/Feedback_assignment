import 'package:feedback_flow/app/theme/theme_mode_cubit.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('ThemeModeCubit', () {
    test('starts in system mode', () {
      final ThemeModeCubit cubit = ThemeModeCubit();
      addTearDown(cubit.close);

      expect(cubit.state, ThemeMode.system);
    });

    test('toggle cycles between light and dark', () {
      final ThemeModeCubit cubit = ThemeModeCubit();
      addTearDown(cubit.close);

      cubit.toggle();
      expect(cubit.state, ThemeMode.light);

      cubit.toggle();
      expect(cubit.state, ThemeMode.dark);

      cubit.toggle();
      expect(cubit.state, ThemeMode.light);
    });

    test('setThemeMode emits only when the value changes', () async {
      final ThemeModeCubit cubit = ThemeModeCubit();
      addTearDown(cubit.close);

      final List<ThemeMode> emissions = <ThemeMode>[];
      final subscription = cubit.stream.listen(emissions.add);
      addTearDown(subscription.cancel);

      cubit.setThemeMode(ThemeMode.system);
      cubit.setThemeMode(ThemeMode.dark);
      await Future<void>.delayed(Duration.zero);

      expect(emissions, <ThemeMode>[ThemeMode.dark]);
    });
  });
}
