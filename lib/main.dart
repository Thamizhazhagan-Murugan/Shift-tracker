import 'package:flutter/cupertino.dart';

import 'screens/root_screen.dart';
import 'services/repository.dart';
import 'services/widget_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final repository = await Repository.open();
  await WidgetService.registerCallback();
  await WidgetService.sync(
      repository.loadShifts(), repository.loadSettings().roundingMinutes);
  runApp(ShiftTrackerApp(repository: repository));
}

class ShiftTrackerApp extends StatelessWidget {
  final Repository repository;

  const ShiftTrackerApp({super.key, required this.repository});

  @override
  Widget build(BuildContext context) {
    // No fixed brightness: the app follows the phone's light or dark setting.
    return CupertinoApp(
      title: 'Shift Tracker',
      debugShowCheckedModeBanner: false,
      theme: const CupertinoThemeData(primaryColor: CupertinoColors.systemBlue),
      home: RootScreen(repository: repository),
    );
  }
}
