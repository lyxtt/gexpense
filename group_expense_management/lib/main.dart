import 'dart:async';
import 'package:flutter/material.dart';
import 'package:group_expense_management/screens/group_details_screen.dart';
import 'package:provider/provider.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'screens/login_screen.dart';
import 'screens/signup_screen.dart';
import 'screens/reset_password_screen.dart';
import 'providers/auth_provider.dart';
import 'providers/notification_provider.dart';
import 'providers/funding_provider.dart';
import 'providers/group_provider.dart';
import 'providers/chat_provider.dart';
import 'providers/expense_provider.dart';

import 'firebase_options.dart';
final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin =
FlutterLocalNotificationsPlugin();

Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp();
  print('Background Message: ${message.messageId}');
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  const AndroidInitializationSettings androidSettings =
  AndroidInitializationSettings('@mipmap/ic_launcher');

  const InitializationSettings initializationSettings =
  InitializationSettings(android: androidSettings);

  await flutterLocalNotificationsPlugin.initialize(initializationSettings);

  FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);

  await Supabase.initialize(
    url: 'https://nwtptokualfcqlwfnire.supabase.co',
    anonKey:
    'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6Im53dHB0b2t1YWxmY3Fsd2ZuaXJlIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NDc4MTkyMjksImV4cCI6MjA2MzM5NTIyOX0.0FMMVUdqNGG5oWSNbibfVvhCPdc1xPvh5fVuLxn4dOQ',
  );

  runApp(const MyApp());
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  late AndroidNotificationChannel channel;

  @override
  void initState() {
    super.initState();
    initFCM();
  }

  void initFCM() async {
    NotificationSettings settings = await FirebaseMessaging.instance.requestPermission();
    print('🔔 Notification permission status: ${settings.authorizationStatus}');

    channel = const AndroidNotificationChannel(
      'default_channel', // id
      'Notifications', // title
      description: 'This channel is used for important notifications.',
      importance: Importance.high,
    );

    await flutterLocalNotificationsPlugin
        .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(channel);

    FirebaseMessaging messaging = FirebaseMessaging.instance;

    String? token = await messaging.getToken();
    print("FCM Token: $token");

    FirebaseMessaging.instance.onTokenRefresh.listen((newToken) async {
      try {
        await AuthProvider.updateAccount(deviceToken: newToken);
        print('FCM token updated on server: $newToken');
      } catch (e) {
        print('Failed to update FCM token: $e');
      }
    });

    FirebaseMessaging.onMessage.listen((RemoteMessage message) {
      print("Foreground Notification: ${message.notification?.title}");
      RemoteNotification? notification = message.notification;
      AndroidNotification? android = message.notification?.android;

      if (notification != null && android != null) {
        flutterLocalNotificationsPlugin.show(
          notification.hashCode,
          notification.title,
          notification.body,
          NotificationDetails(
            android: AndroidNotificationDetails(
              channel.id,
              channel.name,
              channelDescription: channel.description,
              importance: Importance.max,
              priority: Priority.high,
              icon: '@mipmap/ic_launcher',
            ),
          ),
        );
      }
    });

    FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
      print("Notification clicked: ${message.notification?.title}");
    });
  }

  @override
  void dispose() {
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthProvider()),
        ChangeNotifierProvider(create: (_) => NotificationProvider()),
        ChangeNotifierProvider(
          create: (context) =>
              FundingProvider(context.read<AuthProvider>()),
        ),
        ChangeNotifierProvider<GroupProvider>(
          create: (context) => GroupProvider(context.read<FundingProvider>()),
        ),
        ChangeNotifierProvider(create: (_) => ChatProvider()),
        ChangeNotifierProvider(
          create: (context) =>
              ExpenseProvider(context.read<AuthProvider>()),
        ),
      ],
      child: MaterialApp(
        title: 'Flutter Demo',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
          useMaterial3: true,
        ),
        initialRoute: '/',
        routes: {
          '/': (context) => const LoginScreen(),
          '/login': (context) => const LoginScreen(),
          '/signup': (context) => SignUpScreen(),
          '/reset-password': (context) => ResetPasswordScreen(),
        },
        onGenerateRoute: (settings) {
          if (settings.name != null && settings.name!.startsWith('/group')) {
            Uri uri = Uri.parse(settings.name!);
            final idStr = uri.queryParameters['id'];
            if (idStr != null) {
              final groupId = int.tryParse(idStr);
              if (groupId != null) {
                return MaterialPageRoute(
                  builder: (_) => GroupDetailScreen(groupId: groupId),
                  settings: settings,
                );
              }
            }
            return MaterialPageRoute(
              builder: (_) => const LoginScreen(),
              settings: settings,
            );
          }
          return null;
        },
      ),
    );
  }
}
