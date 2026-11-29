import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'src/app_runtime.dart';
import 'src/app_update_ui.dart';
import 'src/app_settings.dart';
import 'src/boot_failure.dart';
import 'src/boot_status.dart';
import 'src/deep_links.dart';
import 'src/tutor/sync_join.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  final Widget home;
  try {
    home = await initializeAppRuntime();
  } catch (error) {
    // On web this runs before there is any Flutter view, so an error here shows
    // as a blank page and nothing else. Say so on the boot screen the reader is
    // already looking at, and let the error carry on to the console.
    reportBootFailure(
      'Haqor could not start.',
      detail: 'Reloading the page usually clears it. ($error)',
    );
    rethrow;
  }
  await loadThemeMode();
  // Before the app is drawn: on the web the link is the page's own address,
  // which the first frame rewrites.
  listenForLinks();
  runApp(Haqor(home: home));
  unawaited(checkForUpdatesOnStartup());
  // The boot screen stays up until something has actually been drawn; taking it
  // down any earlier trades a described wait for a blank one.
  WidgetsBinding.instance.addPostFrameCallback((_) => bootFinished());
}

class Haqor extends StatelessWidget {
  const Haqor({required this.home, super.key});

  final Widget home;

  Route<void> _homeRoute() => MaterialPageRoute<void>(
    settings: const RouteSettings(name: Navigator.defaultRouteName),
    builder: (_) => home,
  );

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder(
      valueListenable: themeMode,
      builder: (context, mode, _) => MaterialApp(
        title: 'הָקוֹר',
        debugShowCheckedModeBanner: false,
        scaffoldMessengerKey: appMessengerKey,
        navigatorKey: appNavigatorKey,
        themeMode: mode,
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(
            seedColor: const Color(0xFF2D5A27),
            brightness: Brightness.light,
          ),
          useMaterial3: true,
        ),
        darkTheme: ThemeData(
          colorScheme: ColorScheme.fromSeed(
            seedColor: const Color(0xFF2D5A27),
            brightness: Brightness.dark,
          ),
          useMaterial3: true,
        ),
        // Always start at home, the one route. On the web a shared link's
        // fragment (`#/Gen.1.1-3`) would otherwise be taken as a route to
        // push; listenForLinks opens what it names instead. (`home` cannot
        // be given alongside onGenerateInitialRoutes.)
        onGenerateRoute: (settings) =>
            settings.name == Navigator.defaultRouteName ? _homeRoute() : null,
        onGenerateInitialRoutes: (_) => [_homeRoute()],
      ),
    );
  }
}
