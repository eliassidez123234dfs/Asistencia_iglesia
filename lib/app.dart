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
      darkTheme: buildAppDarkTheme(),
      themeMode: ThemeMode.system,
      locale: const Locale('es'),
      supportedLocales: const [Locale('es')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      builder: (context, child) {
        final MediaQueryData mediaQueryData = MediaQuery.of(context);

        return MediaQuery(
          data: mediaQueryData.copyWith(
            textScaler: mediaQueryData.textScaler.clamp(
              maxScaleFactor: 1.1,
            ),
          ),
          child: child!,
        );
      },
      home: const StartupScreen(),
    );
  }
}
