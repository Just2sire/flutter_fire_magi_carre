import "package:flutter_local_notifications/flutter_local_notifications.dart"
    show NotificationAppLaunchDetails;
import "package:flutter_riverpod/flutter_riverpod.dart";
import "package:go_router/go_router.dart" show GoRouterHelper;
import "package:magi_carre/l10n/app_localizations.dart";
import "package:magi_carre/shared/presentation/providers/index.dart"
    show
        appRouterProvider,
        appLocaleProvider,
        flutterLocalNotificationsPluginProvider,
        appThemeModeProvider,
        lightThemeProvider,
        darkThemeProvider;
import "package:material_ui/material_ui.dart";

import "core/configs/app_config.dart";
import "core/configs/logger.dart";
import "core/routing/app_navigator_key.dart";
import "shared/data/services/notification_service.dart";

class MainApp extends ConsumerStatefulWidget {
  const MainApp({super.key});

  @override
  ConsumerState<MainApp> createState() => _MainAppState();
}

class _MainAppState extends ConsumerState<MainApp> {
  @override
  void initState() {
    super.initState();
    _handleLaunchFromNotification();
  }

  // Gère le tap sur notification quand l'app était terminée.
  // Les cas foreground/background sont gérés par _onNotificationTap dans main.dart.
  Future<void> _handleLaunchFromNotification() async {
    final plugin = ref.read(flutterLocalNotificationsPluginProvider);
    NotificationAppLaunchDetails? details;
    try {
      details = await plugin.getNotificationAppLaunchDetails();
    } on Object catch (e) {
      Log.w("Lecture du lancement par notification impossible : $e");
      return;
    }

    if (details == null || !details.didNotificationLaunchApp) return;

    final rawPayload = details.notificationResponse?.payload;
    if (rawPayload == null || rawPayload.isEmpty) return;

    try {
      final payload = NotificationPayload.fromJsonString(rawPayload);
      Log.i(
        "App lancée depuis notification, route: ${payload.route}",
        tag: "App",
      );
      // addPostFrameCallback : GoRouter doit être monté avant de naviguer
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          AppNavigatorKey.instance.currentState?.context.go(payload.route);
        }
      });
    } catch (e, st) {
      Log.e("Échec parsing payload (cold launch)", error: e, stackTrace: st);
    }
  }

  @override
  Widget build(BuildContext context) {
    final themeMode = ref.watch(appThemeModeProvider);
    final lightTheme = ref.watch(lightThemeProvider);
    final darkTheme = ref.watch(darkThemeProvider);
    final router = ref.watch(appRouterProvider);
    final locale = ref.watch(appLocaleProvider);

    return MaterialApp.router(
      debugShowCheckedModeBanner: false,
      title: AppConfig.instance.appName,
      theme: lightTheme,
      darkTheme: darkTheme,
      themeMode: themeMode,
      routerConfig: router,
      locale: locale,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        ...GlobalMaterialLocalizations.delegates,
      ],
      // localizationsDelegates: AppLocalizations.localizationsDelegates,
      // supportedLocales: AppLocalizations.supportedLocales,
    );
  }
}
