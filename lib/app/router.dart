import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../features/analytics/presentation/analytics_screen.dart';
import '../features/bookmarks/presentation/bookmarks_screen.dart';
import '../features/search/presentation/search_screen.dart';
import '../features/home/presentation/home_screen.dart';
import '../features/importer/presentation/admin_import_screen.dart';
import '../features/json_import/presentation/json_zip_import_screen.dart';
import '../features/profile/presentation/profile_screen.dart';
import '../features/questions/presentation/question_session_controller.dart';
import '../features/questions/presentation/question_session_screen.dart';
import '../features/results/presentation/results_screen.dart';
import '../features/revision/presentation/revision_screen.dart';
import '../features/subjects/presentation/catalog_screens.dart';
import '../shared/widgets/app_shell.dart';

final appRouter = GoRouter(
  initialLocation: '/home',
  routes: [
    ShellRoute(
      builder: (context, state, child) => AppShell(child: child),
      routes: [
        GoRoute(path: '/home', builder: (_, __) => const HomeScreen()),
        GoRoute(
            path: '/subjects',
            builder: (_, __) => const SubjectsScreen(),
            routes: [
              GoRoute(
                  path: ':subjectId',
                  builder: (_, state) => ModulesScreen(
                      subjectId: state.pathParameters['subjectId']!)),
              GoRoute(
                  path: ':subjectId/modules/:moduleId',
                  builder: (_, state) => TopicsScreen(
                      moduleId: state.pathParameters['moduleId']!)),
            ]),
        GoRoute(path: '/revision', builder: (_, __) => const RevisionScreen()),
        GoRoute(
            path: '/analytics', builder: (_, __) => const AnalyticsScreen()),
        GoRoute(path: '/profile', builder: (_, __) => const ProfileScreen()),
      ],
    ),
    GoRoute(
        path: '/admin/import', builder: (_, __) => const AdminImportScreen()),
    GoRoute(
        path: '/admin/json-import',
        builder: (_, __) => const JsonZipImportScreen()),
    GoRoute(path: '/bookmarks', builder: (_, __) => const BookmarksScreen()),
    GoRoute(path: '/search', builder: (_, __) => const SearchScreen()),
    GoRoute(
      path: '/session/:mode/:topicId',
      builder: (_, state) => QuestionSessionScreen(
        topicId: state.pathParameters['topicId']!,
        mode: state.pathParameters['mode'] == 'test'
            ? SessionMode.test
            : SessionMode.practice,
      ),
    ),
    GoRoute(
      path: '/results',
      builder: (_, state) =>
          ResultsScreen(result: state.extra! as SessionResult),
    ),
  ],
  errorBuilder: (_, __) =>
      const Scaffold(body: Center(child: Text('This page is unavailable.'))),
);
