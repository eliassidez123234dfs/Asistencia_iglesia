import 'package:material_ui/material_ui.dart';

import 'ui/screens/startup_screen.dart';
import 'ui/theme.dart';

class IglesiaApp extends StatelessWidget {
  const IglesiaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Asistencia de cultos',
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(),
      locale: const Locale('es'),
      supportedLocales: const [Locale('es')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      home: const StartupScreen(),
    );
  }
}
