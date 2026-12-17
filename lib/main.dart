import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'data/store.dart';
import 'services/fx.dart';
import 'services/notifications.dart';
import 'state/app_controller.dart';
import 'ui/app.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Bundled font licences (SIL OFL) show up in the licence registry.
  LicenseRegistry.addLicense(() async* {
    for (final f in ['Inter', 'Nunito', 'Caveat']) {
      final text = await rootBundle.loadString('assets/fonts/$f-OFL.txt');
      yield LicenseEntryWithLineBreaks([f], text);
    }
  });

  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);

  final store = await HiveStore.open();
  await Nudges.init();
  // Decode all 26 sounds in the background; the first frame never waits.
  Fx.init();

  runApp(
    ProviderScope(
      overrides: [storeProvider.overrideWithValue(store)],
      child: const TodoApp(),
    ),
  );
}
