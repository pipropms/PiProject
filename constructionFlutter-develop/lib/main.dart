import 'dart:async';
import 'dart:io';
import 'dart:ui';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:get/get.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:logger/logger.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:timeago/timeago.dart' as timeago;

import 'app/config/config.dart';
import 'app/core/core.dart';
import 'app/core/services/deep_link.dart';
import 'app/core/services/firebase_messaging_service.dart';
import 'app/features/notification/presentation/manager/controller/notification_controller.dart';

const bool _enableDebugFcm = bool.fromEnvironment('ENABLE_DEBUG_FCM');

Future<void> _initFirebase({String from = 'main'}) async {
  try {
    if (Firebase.apps.isEmpty) {
      await Firebase.initializeApp();
      debugPrint('Firebase initialized from $from');
    }
  } catch (e) {
    debugPrint('Firebase init ignored from $from: $e');
  }
}

@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await _initFirebase(from: 'background');

  debugPrint('Handling a background message: ${message.messageId}');
  debugPrint('Background message data: ${message.data}');

  final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin =
      FlutterLocalNotificationsPlugin();

  if (!kIsWeb && Platform.isAndroid) {
    PermissionStatus status = await Permission.notification.status;

    if (status.isDenied) {
      status = await Permission.notification.request();
      debugPrint(
        'Background handler: Android notification permission status: $status',
      );
    }

    const AndroidNotificationChannel channel = AndroidNotificationChannel(
      'zetabox_channel',
      'ZetaBox Notifications',
      description: 'Notifications from ZetaBox Construction',
      importance: Importance.max,
    );

    await flutterLocalNotificationsPlugin
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(channel);
  }

  const AndroidInitializationSettings initializationSettingsAndroid =
      AndroidInitializationSettings('@mipmap/ic_launcher');

  const InitializationSettings initializationSettings = InitializationSettings(
    android: initializationSettingsAndroid,
  );

  await flutterLocalNotificationsPlugin.initialize(
    settings: initializationSettings,
  );

  const AndroidNotificationDetails androidPlatformChannelSpecifics =
      AndroidNotificationDetails(
    'zetabox_channel',
    'ZetaBox Notifications',
    channelDescription: 'Notifications from ZetaBox Construction',
    importance: Importance.max,
    priority: Priority.high,
    showWhen: true,
    enableLights: true,
    enableVibration: true,
    playSound: true,
  );

  const NotificationDetails platformChannelSpecifics = NotificationDetails(
    android: androidPlatformChannelSpecifics,
  );

  await flutterLocalNotificationsPlugin.show(
    id: message.hashCode,
    title: message.notification?.title ?? 'New Notification',
    body: message.notification?.body ?? '',
    notificationDetails: platformChannelSpecifics,
    payload: message.data.toString(),
  );
}

void main() {
  runZonedGuarded(() async {
    WidgetsFlutterBinding.ensureInitialized();

    FlutterError.onError = (details) {
      FlutterError.presentError(details);
      debugPrint('[FLUTTER ERROR] ${details.exceptionAsString()}');
      debugPrintStack(stackTrace: details.stack);
    };

    PlatformDispatcher.instance.onError = (error, stackTrace) {
      debugPrint('[UNCAUGHT PLATFORM ERROR] $error');
      debugPrintStack(stackTrace: stackTrace);
      return true;
    };

    await SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
    ]);

    await _initFirebase(from: 'main');

    if (!kDebugMode || _enableDebugFcm) {
      FirebaseMessaging.onBackgroundMessage(
        _firebaseMessagingBackgroundHandler,
      );
    }

    await initServices();

    runApp(const MyApp());

    DeepLinkService().init();
  }, (error, stackTrace) {
    debugPrint('[UNCAUGHT ZONE ERROR] $error');
    debugPrintStack(stackTrace: stackTrace);
  });
}

Future<void> initServices() async {
  final logger = Logger();
  logger.w('starting services ...');

  await initSingletons();
  await Hive.initFlutter();
  await injector<HiveHelper>().initHiveBoxes();

  final subscriptionAccessService = injector<SubscriptionAccessService>();
  subscriptionAccessService.hydrateFromCache();

  if (injector<HiveHelper>().getToken() != null) {
    await subscriptionAccessService.refresh(redirect: false);
  }

  if (injector<HiveHelper>().getToken() != null &&
      !subscriptionAccessService.isExpired.value &&
      (!kDebugMode || _enableDebugFcm)) {
    Get.put(NotificationController());

    try {
      final messagingService = FirebaseMessagingService();
      await messagingService.initialize();

      final currentUser = injector<HiveHelper>().getUser();

      if (currentUser != null && currentUser.id != null) {
        final fcmToken = await messagingService.getToken();

        if (fcmToken != null) {
          await messagingService.updateUserToken(fcmToken, currentUser.id!);
        }
      }
    } catch (e) {
      logger.e('Error initializing Firebase Messaging: $e');
    }
  }

  timeago.setLocaleMessages('fr', timeago.FrMessages());

  Future.delayed(Duration.zero, () {
    NetworkConnectivity.initConnectivityListener();
  });

  logger.d('All services started...');
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) => GetMaterialApp(
        title: 'PI Project',
        debugShowCheckedModeBanner: false,
        initialRoute: AppPages.INITIAL,
        getPages: AppPages.routes,
        translations: Languages(),
        locale: const Locale('fr', 'FR'),
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(
            seedColor: AppColors.primaryColor,
          ),
          scaffoldBackgroundColor: AppColors.constructionGrey,
          appBarTheme: const AppBarTheme(
            backgroundColor: AppColors.constructionGrey,
            surfaceTintColor: Colors.transparent,
            elevation: 0,
            systemOverlayStyle: SystemUiOverlayStyle.dark,
          ),
          elevatedButtonTheme: ElevatedButtonThemeData(
            style: ElevatedButton.styleFrom(
              minimumSize: const Size(48, 52),
              padding: const EdgeInsets.symmetric(horizontal: 18),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              textStyle: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          outlinedButtonTheme: OutlinedButtonThemeData(
            style: OutlinedButton.styleFrom(
              minimumSize: const Size(48, 52),
              padding: const EdgeInsets.symmetric(horizontal: 18),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              side: const BorderSide(color: AppColors.borderGrey),
              textStyle: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          textButtonTheme: TextButtonThemeData(
            style: TextButton.styleFrom(
              minimumSize: const Size(48, 48),
              padding: const EdgeInsets.symmetric(horizontal: 16),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              textStyle: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          floatingActionButtonTheme: FloatingActionButtonThemeData(
            backgroundColor: AppColors.primaryColor,
            foregroundColor: Colors.white,
            elevation: 8,
            highlightElevation: 4,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
            ),
          ),
          cardTheme: CardThemeData(
            color: Colors.white,
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(22),
              side: const BorderSide(color: AppColors.borderGrey),
            ),
          ),
          useMaterial3: true,
        ),
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: const [
          Locale('fr', 'FR'),
          Locale('en', 'US'),
        ],
      );
}
