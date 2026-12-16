import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'providers/kas_provider.dart';
import 'screens/main_shell.dart';
import 'services/kas_repository.dart';
import 'theme/app_theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const KasBanjarApp());
}

class KasBanjarApp extends StatelessWidget {
  final KasRepository? repository;
  final KasProvider? provider;

  const KasBanjarApp({super.key, this.repository, this.provider});

  @override
  Widget build(BuildContext context) {
    final app = MaterialApp(
      title: 'Kas Banjar',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      home: const MainShell(),
    );

    if (provider != null) {
      return ChangeNotifierProvider.value(
        value: provider!,
        child: app,
      );
    }

    return ChangeNotifierProvider(
      create: (_) => KasProvider(repository: repository)..initialize(),
      child: app,
    );
  }
}
