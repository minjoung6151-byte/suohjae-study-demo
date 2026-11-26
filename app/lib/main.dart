import 'package:material_ui/material_ui.dart';

import 'data/app_store.dart';
import 'ui/entry_screen.dart';
import 'ui/scope.dart';
import 'ui/theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final store = AppStore(storage: BrowserStorage());
  await store.load();
  store.startSync();
  runApp(SuohjaeApp(store: store));
}

class SuohjaeApp extends StatelessWidget {
  const SuohjaeApp({super.key, required this.store});

  final AppStore store;

  @override
  Widget build(BuildContext context) {
    return StoreScope(
      store: store,
      child: MaterialApp(
        title: '수오재 스토리',
        debugShowCheckedModeBanner: false,
        theme: buildTheme(),
        home: const EntryScreen(),
      ),
    );
  }
}
