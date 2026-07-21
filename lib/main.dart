import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app/med_qbank_app.dart';
import 'core/di/providers.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final container = ProviderContainer();
  await container.read(appDatabaseProvider).initialize();
  runApp(UncontrolledProviderScope(
      container: container, child: const MedQBankApp()));
}
