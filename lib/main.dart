import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'repository/flashcards_repository.dart';
import 'repository/media_repository.dart';
import 'repository/settings_repository.dart';
import 'view/app_shell.dart';
import 'view/flashcards_view.dart';
import 'view/settings_view.dart';
import 'view/tabs.dart';
import 'view_model/flashcards_view_model.dart';
import 'view_model/media_view_model.dart';
import 'view_model/settings_view_model.dart';

ThemeData _theme(Brightness b) {
  final scheme = ColorScheme.fromSeed(
    seedColor: Colors.deepPurple, // swap for your existing purple if different
    brightness: b,
  );
  if (b == Brightness.light) return ThemeData(colorScheme: scheme);
  const grey = Color(0xFF2B2B2B);
  return ThemeData(
    colorScheme: scheme.copyWith(surface: grey),
    scaffoldBackgroundColor: grey,
  );
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final settingsRepo = SettingsRepository();
  final settingsVm = SettingsViewModel(settingsRepo, await settingsRepo.load());

  final mediaVm = MediaViewModel(MediaRepository(), settingsVm)
    ..selectLanguageByName(settingsVm.defaultLanguage)
    ..load();
  final flashcardsVm = FlashcardsViewModel(FlashcardsRepository());
  final rootKey = GlobalKey<NavigatorState>();

  final router = GoRouter(
    navigatorKey: rootKey,
    initialLocation: '/media',
    routes: [
      StatefulShellRoute(
        builder: (context, state, shell) => shell,
        navigatorContainerBuilder: (context, shell, children) =>
            SwipeTabs(shell: shell, children: children),
        branches: [
          StatefulShellBranch(routes: [
            GoRoute(
              path: '/media',
              builder: (_, __) => MediaView(mediaVm, flashcardsVm),
            ),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(
              path: '/flashcards',
              builder: (_, __) => FlashcardsView(flashcardsVm),
              routes: [
                GoRoute(
                  path: 'deck/:id',
                  parentNavigatorKey: rootKey,
                  builder: (_, state) =>
                      DeckView(flashcardsVm, state.pathParameters['id']!),
                ),
              ],
            ),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(
              path: '/settings',
              builder: (_, __) => SettingsView(settingsVm),
            ),
          ]),
        ],
      ),
    ],
  );

  runApp(
    ListenableBuilder(
      listenable: settingsVm,
      builder: (context, _) => MaterialApp.router(
        routerConfig: router,
        theme: _theme(Brightness.light),
        darkTheme: _theme(Brightness.dark),
        themeMode: settingsVm.themeMode,
      ),
    ),
  );
}