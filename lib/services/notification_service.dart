import 'dart:convert';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  final FirebaseMessaging _firebaseMessaging = FirebaseMessaging.instance;
  final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();

  // مفاتيح الإعدادات
  static const String _notificationSettingsKey = 'notification_settings';

  // إعدادات الإشعارات الافتراضية
  static const Map<String, bool> _defaultSettings = {
    'newProperties': true,
    'propertyUpdates': true,
    'messages': true,
    'general': true,
  };

  /// تهيئة خدمة الإشعارات
  Future<void> initialize() async {
    // طلب الأذونات
    await _requestPermissions();

    // تهيئة الإشعارات المحلية
    await _initializeLocalNotifications();

    // تهيئة Firebase Messaging
    await _initializeFirebaseMessaging();

    // الحصول على رمز FCM وحفظه
    await _getFCMTokenAndSave();
  }

  /// طلب أذونات الإشعارات
  Future<void> _requestPermissions() async {
    NotificationSettings settings = await _firebaseMessaging.requestPermission(
      alert: true,
      announcement: false,
      badge: true,
      carPlay: false,
      criticalAlert: false,
      provisional: false,
      sound: true,
    );

    print('إذن الإشعارات: ${settings.authorizationStatus}');
  }

  /// تهيئة الإشعارات المحلية
  Future<void> _initializeLocalNotifications() async {
    const AndroidInitializationSettings initializationSettingsAndroid =
        AndroidInitializationSettings('@mipmap/ic_launcher');

    const DarwinInitializationSettings initializationSettingsIOS =
        DarwinInitializationSettings(
          requestAlertPermission: true,
          requestBadgePermission: true,
          requestSoundPermission: true,
        );

    const InitializationSettings initializationSettings =
        InitializationSettings(
          android: initializationSettingsAndroid,
          iOS: initializationSettingsIOS,
        );

    await _localNotifications.initialize(
      initializationSettings,
      onDidReceiveNotificationResponse: _onNotificationTapped,
    );
  }

  /// تهيئة Firebase Messaging
  Future<void> _initializeFirebaseMessaging() async {
    // معالجة الإشعارات عندما يكون التطبيق في المقدمة
    FirebaseMessaging.onMessage.listen(_handleForegroundMessage);

    // معالجة الإشعارات عندما يكون التطبيق في الخلفية ويتم النقر عليها
    FirebaseMessaging.onMessageOpenedApp.listen(_handleBackgroundMessage);

    // معالجة الإشعارات عندما يكون التطبيق مغلقًا ويتم فتحه من خلال الإشعار
    RemoteMessage? initialMessage = await _firebaseMessaging
        .getInitialMessage();
    if (initialMessage != null) {
      _handleBackgroundMessage(initialMessage);
    }
  }

  /// الحصول على رمز FCM وحفظه في Firestore
  Future<void> _getFCMTokenAndSave() async {
    try {
      String? token = await _firebaseMessaging.getToken();
      if (token != null) {
        print('رمز FCM: $token');
        await _saveFCMTokenToFirestore(token);
      }

      // الاستماع لتحديثات الرمز
      _firebaseMessaging.onTokenRefresh.listen(_saveFCMTokenToFirestore);
    } catch (e) {
      print('خطأ في الحصول على رمز FCM: $e');
    }
  }

  /// حفظ رمز FCM في Firestore
  Future<void> _saveFCMTokenToFirestore(String token) async {
    try {
      User? user = FirebaseAuth.instance.currentUser;
      if (user != null) {
        await FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .update({
              'fcmToken': token,
              'lastTokenUpdate': FieldValue.serverTimestamp(),
            });
        print('تم حفظ رمز FCM في Firestore');
      }
    } catch (e) {
      print('خطأ في حفظ رمز FCM: $e');
    }
  }

  /// معالجة الإشعارات في المقدمة
  void _handleForegroundMessage(RemoteMessage message) async {
    print('تم استلام إشعار في المقدمة: ${message.notification?.title}');

    // عرض الإشعار محليًا
    await _showLocalNotification(message);
  }

  /// معالجة الإشعارات في الخلفية
  void _handleBackgroundMessage(RemoteMessage message) {
    print('تم النقر على إشعار: ${message.notification?.title}');

    // التنقل حسب نوع الإشعار
    _navigateBasedOnNotificationType(message);
  }

  /// عرض إشعار محلي
  Future<void> _showLocalNotification(RemoteMessage message) async {
    const AndroidNotificationDetails androidPlatformChannelSpecifics =
        AndroidNotificationDetails(
          'mosellspace_channel',
          'MosellSpace Notifications',
          channelDescription: 'إشعارات تطبيق MosellSpace',
          importance: Importance.max,
          priority: Priority.high,
          showWhen: false,
        );

    const DarwinNotificationDetails iOSPlatformChannelSpecifics =
        DarwinNotificationDetails();

    const NotificationDetails platformChannelSpecifics = NotificationDetails(
      android: androidPlatformChannelSpecifics,
      iOS: iOSPlatformChannelSpecifics,
    );

    await _localNotifications.show(
      message.hashCode,
      message.notification?.title ?? 'إشعار جديد',
      message.notification?.body ?? '',
      platformChannelSpecifics,
      payload: jsonEncode(message.data),
    );
  }

  /// معالجة النقر على الإشعار
  void _onNotificationTapped(NotificationResponse notificationResponse) {
    if (notificationResponse.payload != null) {
      Map<String, dynamic> data = jsonDecode(notificationResponse.payload!);
      RemoteMessage message = RemoteMessage(data: data);
      _navigateBasedOnNotificationType(message);
    }
  }

  /// التنقل حسب نوع الإشعار
  void _navigateBasedOnNotificationType(RemoteMessage message) {
    String? type = message.data['type'];

    switch (type) {
      case 'new_property':
      case 'property_update':
        // التنقل إلى صفحة تفاصيل العقار
        String? propertyId = message.data['propertyId'];
        if (propertyId != null) {
          _navigateToPropertyDetails(propertyId);
        }
        break;
      case 'new_message':
        // التنقل إلى صفحة الرسائل
        String? senderId = message.data['senderId'];
        if (senderId != null) {
          _navigateToMessages(senderId);
        }
        break;
      default:
        // التنقل إلى الصفحة الرئيسية
        _navigateToHome();
        break;
    }
  }

  /// التنقل إلى تفاصيل العقار
  void _navigateToPropertyDetails(String propertyId) {
    // يجب تنفيذ هذا حسب بنية التطبيق
    print('التنقل إلى تفاصيل العقار: $propertyId');
  }

  /// التنقل إلى الرسائل
  void _navigateToMessages(String senderId) {
    // يجب تنفيذ هذا حسب بنية التطبيق
    print('التنقل إلى الرسائل من: $senderId');
  }

  /// التنقل إلى الصفحة الرئيسية
  void _navigateToHome() {
    // يجب تنفيذ هذا حسب بنية التطبيق
    print('التنقل إلى الصفحة الرئيسية');
  }

  /// الحصول على إعدادات الإشعارات
  Future<Map<String, bool>> getNotificationSettings() async {
    try {
      SharedPreferences prefs = await SharedPreferences.getInstance();
      String? settingsJson = prefs.getString(_notificationSettingsKey);

      if (settingsJson != null) {
        Map<String, dynamic> settings = jsonDecode(settingsJson);
        return settings.map((key, value) => MapEntry(key, value as bool));
      }

      return Map.from(_defaultSettings);
    } catch (e) {
      print('خطأ في الحصول على إعدادات الإشعارات: $e');
      return Map.from(_defaultSettings);
    }
  }

  /// حفظ إعدادات الإشعارات
  Future<void> saveNotificationSettings(Map<String, bool> settings) async {
    try {
      SharedPreferences prefs = await SharedPreferences.getInstance();
      String settingsJson = jsonEncode(settings);
      await prefs.setString(_notificationSettingsKey, settingsJson);

      // حفظ الإعدادات في Firestore أيضًا
      await _saveSettingsToFirestore(settings);

      print('تم حفظ إعدادات الإشعارات');
    } catch (e) {
      print('خطأ في حفظ إعدادات الإشعارات: $e');
    }
  }

  /// حفظ إعدادات الإشعارات في Firestore
  Future<void> _saveSettingsToFirestore(Map<String, bool> settings) async {
    try {
      User? user = FirebaseAuth.instance.currentUser;
      if (user != null) {
        await FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .update({
              'notificationSettings': settings,
              'lastSettingsUpdate': FieldValue.serverTimestamp(),
            });
      }
    } catch (e) {
      print('خطأ في حفظ الإعدادات في Firestore: $e');
    }
  }

  /// تحديث إعداد إشعار محدد
  Future<void> updateNotificationSetting(String key, bool value) async {
    Map<String, bool> settings = await getNotificationSettings();
    settings[key] = value;
    await saveNotificationSettings(settings);
  }

  /// إرسال إشعار مخصص (للمطورين/المديرين)
  Future<bool> sendCustomNotification({
    required String title,
    required String body,
    Map<String, String>? data,
    List<String>? targetUsers,
    bool targetAll = false,
  }) async {
    try {
      // استدعاء Cloud Function لإرسال الإشعار
      // يجب تنفيذ هذا باستخدام Firebase Functions
      print('إرسال إشعار مخصص: $title');
      return true;
    } catch (e) {
      print('خطأ في إرسال الإشعار المخصص: $e');
      return false;
    }
  }

  /// إلغاء جميع الإشعارات
  Future<void> cancelAllNotifications() async {
    await _localNotifications.cancelAll();
  }

  /// إلغاء إشعار محدد
  Future<void> cancelNotification(int id) async {
    await _localNotifications.cancel(id);
  }
}
