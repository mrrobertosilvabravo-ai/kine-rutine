import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'config.dart';
import 'pantallas/acceso.dart';
import 'tema.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (configuracionLista) {
    await Supabase.initialize(
      url: supabaseUrl,
      publishableKey: supabasePublishableKey,
    );
  }
  runApp(const AppKine());
}

class AppKine extends StatelessWidget {
  const AppKine({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Kine Rutine',
      debugShowCheckedModeBanner: false,
      theme: construirTema(),
      locale: const Locale('es'),
      supportedLocales: const [Locale('es'), Locale('en')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      home: configuracionLista
          ? const PuertaDeEntrada()
          : const FaltaConfiguracion(),
    );
  }
}
