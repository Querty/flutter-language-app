import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'repository/flashcards_repository.dart';
import 'repository/media_repository.dart';
import 'view/app_shell.dart';
import 'view/flashcards_view.dart';
import 'view/tabs.dart';
import 'view_model/flashcards_view_model.dart';
import 'view_model/media_view_model.dart';

void main() {
  final mediaVm = MediaViewModel(MediaRepository())..load();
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
                  parentNavigatorKey: rootKey, // full screen, above the tab bar
                  builder: (_, state) =>
                      DeckView(flashcardsVm, state.pathParameters['id']!),
                ),
              ],
            ),
          ]),
        ],
      ),
    ],
  );

  runApp(MaterialApp.router(routerConfig: router));
}