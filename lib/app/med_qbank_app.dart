import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/di/providers.dart';
import '../core/theme/app_theme.dart';
import 'router.dart';

class MedQBankApp extends ConsumerWidget {
  const MedQBankApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    final startup = ref.watch(appStartupProvider);
    return startup.when(
      loading: () => _materialApp(settings.themeMode, const _StartupScreen()),
      error: (error, _) =>
          _materialApp(settings.themeMode, _StartupFailure(error: error)),
      data: (_) => MaterialApp.router(
        title: 'MedQBank',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        darkTheme: AppTheme.dark,
        themeMode: settings.themeMode,
        routerConfig: appRouter,
      ),
    );
  }

  Widget _materialApp(ThemeMode themeMode, Widget home) => MaterialApp(
        title: 'MedQBank',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        darkTheme: AppTheme.dark,
        themeMode: themeMode,
        home: home,
      );
}

class _StartupScreen extends StatelessWidget {
  const _StartupScreen();
  @override
  Widget build(BuildContext context) => const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
}

class _StartupFailure extends ConsumerWidget {
  const _StartupFailure({required this.error});
  final Object error;

  @override
  Widget build(BuildContext context, WidgetRef ref) => Scaffold(
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.storage_outlined, size: 52),
                const SizedBox(height: 16),
                Text('MedQBank could not open local storage.',
                    style: Theme.of(context).textTheme.titleLarge,
                    textAlign: TextAlign.center),
                const SizedBox(height: 8),
                const Text(
                    'Please restart the app. If this continues, clear the app’s storage and try again.',
                    textAlign: TextAlign.center),
                const SizedBox(height: 20),
                FilledButton.icon(
                  onPressed: () => ref.invalidate(appStartupProvider),
                  icon: const Icon(Icons.refresh_rounded),
                  label: const Text('Try again'),
                ),
              ],
            ),
          ),
        ),
      );
}
