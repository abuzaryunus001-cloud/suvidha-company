
import 'package:demandium_serviceman/utils/core_export.dart';
import 'package:get/get.dart';
import 'helper/get_di.dart' as di;

final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin =
FlutterLocalNotificationsPlugin();

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  NotificationHelper.markProcessStarted();

  if (ResponsiveHelper.isMobilePhone()) {
    HttpOverrides.global = MyHttpOverrides();
  }

  // Firebase initialize
  if (GetPlatform.isAndroid) {
    await Firebase.initializeApp(
      options: const FirebaseOptions(
        apiKey: "AIzaSyD4GRalrJIouZwEhnWgYWLbtYBdj8__SUg",
        appId: "1:898778885970:android:c10e53886528491d6c948b",
        messagingSenderId: "898778885970",
        projectId: "suvidha-otp-9c9f5",
      ),
    );
  } else {
    await Firebase.initializeApp();
  }

  // Register background FCM handler immediately after Firebase initialization
  FirebaseMessaging.onBackgroundMessage(
    myBackgroundMessageHandler,
  );

  // Flutter downloader
  await FlutterDownloader.initialize(
    debug: true,
    ignoreSsl: true,
  );

  // Notification permission
  if (defaultTargetPlatform == TargetPlatform.android) {
    await FirebaseMessaging.instance.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );
    await FirebaseMessaging.instance
        .setForegroundNotificationPresentationOptions(
      alert: false,
      badge: true,
      sound: false,
    );
  }

  // Dependency initialization
  Map<String, Map<String, String>> languages = await di.init();

  NotificationBody? body;

  try {
    // Initialize local notifications
    await NotificationHelper.initialize(
      flutterLocalNotificationsPlugin,
    );

    // Check notification that opened the app
    if (GetPlatform.isMobile) {
      final RemoteMessage? remoteMessage =
          await FirebaseMessaging.instance.getInitialMessage();

      if (remoteMessage != null) {
        body = NotificationHelper.convertNotification(
          remoteMessage.data,
        );
        final String? bookingId = remoteMessage.data['booking_id']?.toString();
        if (bookingId != null && bookingId.isNotEmpty) {
          await NotificationHelper.markLeadAlerted(bookingId);
        }
      }
    }
  } catch (e) {
    if (kDebugMode) {
      print("Notification initialization error: $e");
    }
  }

  runApp(
    MyApp(
      languages: languages,
      body: body,
    ),
  );
}

class MyApp extends StatelessWidget {
  final Map<String, Map<String, String>>? languages;
  final NotificationBody? body;

  const MyApp({
    super.key,
    required this.languages,
    required this.body,
  });

  @override
  Widget build(BuildContext context) {
    return GetBuilder<ThemeController>(
      builder: (themeController) {
        return GetBuilder<LocalizationController>(
          builder: (localizeController) {
            return GetMaterialApp(
              title: AppConstants.appName,
              debugShowCheckedModeBanner: false,
              navigatorKey: Get.key,
              theme: themeController.darkTheme ? dark : light,
              locale: localizeController.locale,
              translations: Messages(languages: languages),
              fallbackLocale: Locale(
                AppConstants.languages[0].languageCode!,
                AppConstants.languages[0].countryCode,
              ),
              initialRoute: RouteHelper.getSplashRoute(
                body: body,
              ),
              getPages: RouteHelper.routes,
              defaultTransition: Transition.topLevel,
              transitionDuration: const Duration(
                milliseconds: 500,
              ),
              builder: (context, widget) => MediaQuery(
                data: MediaQuery.of(context).copyWith(
                  textScaler: const TextScaler.linear(1),
                ),
                child: Material(
                  child: SafeArea(
                    top: false,
                    bottom: GetPlatform.isAndroid,
                    child: Stack(
                      children: [widget!],
                    ),
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }
}

class MyHttpOverrides extends HttpOverrides {
  @override
  HttpClient createHttpClient(SecurityContext? context) {
    return super.createHttpClient(context)
      ..badCertificateCallback =
          (X509Certificate cert, String host, int port) => true;
  }
}
