import 'package:flutter/material.dart';
import '../services/notification_service.dart';

class NotificationProvider extends ChangeNotifier {
  final NotificationService _notificationService = NotificationService();

  Map<String, bool> _notificationSettings = {};
  bool _isLoading = false;
  String? _error;

  // Getters
  Map<String, bool> get notificationSettings => _notificationSettings;
  bool get isLoading => _isLoading;
  String? get error => _error;

  /// تهيئة المزود
  Future<void> initialize() async {
    _setLoading(true);
    try {
      await _notificationService.initialize();
      await loadNotificationSettings();
      _error = null;
    } catch (e) {
      _error = 'خطأ في تهيئة الإشعارات: $e';
      print(_error);
    } finally {
      _setLoading(false);
    }
  }

  /// تحميل إعدادات الإشعارات
  Future<void> loadNotificationSettings() async {
    try {
      _notificationSettings = await _notificationService
          .getNotificationSettings();
      notifyListeners();
    } catch (e) {
      _error = 'خطأ في تحميل إعدادات الإشعارات: $e';
      print(_error);
    }
  }

  /// تحديث إعداد إشعار محدد
  Future<void> updateNotificationSetting(String key, bool value) async {
    try {
      _notificationSettings[key] = value;
      notifyListeners();

      await _notificationService.updateNotificationSetting(key, value);
      _error = null;
    } catch (e) {
      // إعادة القيمة السابقة في حالة الخطأ
      _notificationSettings[key] = !value;
      _error = 'خطأ في تحديث إعدادات الإشعارات: $e';
      notifyListeners();
      print(_error);
    }
  }

  /// حفظ جميع إعدادات الإشعارات
  Future<void> saveAllNotificationSettings() async {
    _setLoading(true);
    try {
      await _notificationService.saveNotificationSettings(
        _notificationSettings,
      );
      _error = null;
    } catch (e) {
      _error = 'خطأ في حفظ إعدادات الإشعارات: $e';
      print(_error);
    } finally {
      _setLoading(false);
    }
  }

  /// إرسال إشعار مخصص
  Future<bool> sendCustomNotification({
    required String title,
    required String body,
    Map<String, String>? data,
    List<String>? targetUsers,
    bool targetAll = false,
  }) async {
    try {
      bool success = await _notificationService.sendCustomNotification(
        title: title,
        body: body,
        data: data,
        targetUsers: targetUsers,
        targetAll: targetAll,
      );

      if (success) {
        _error = null;
      } else {
        _error = 'فشل في إرسال الإشعار';
      }

      return success;
    } catch (e) {
      _error = 'خطأ في إرسال الإشعار: $e';
      print(_error);
      return false;
    }
  }

  /// إلغاء جميع الإشعارات
  Future<void> cancelAllNotifications() async {
    try {
      await _notificationService.cancelAllNotifications();
      _error = null;
    } catch (e) {
      _error = 'خطأ في إلغاء الإشعارات: $e';
      print(_error);
    }
  }

  /// تعيين حالة التحميل
  void _setLoading(bool loading) {
    _isLoading = loading;
    notifyListeners();
  }

  /// مسح الخطأ
  void clearError() {
    _error = null;
    notifyListeners();
  }

  /// الحصول على عدد الإشعارات المفعلة
  int get enabledNotificationsCount {
    return _notificationSettings.values.where((enabled) => enabled).length;
  }

  /// التحقق من تفعيل نوع إشعار محدد
  bool isNotificationEnabled(String key) {
    return _notificationSettings[key] ?? false;
  }

  /// تفعيل جميع الإشعارات
  Future<void> enableAllNotifications() async {
    Map<String, bool> newSettings = {};
    for (String key in _notificationSettings.keys) {
      newSettings[key] = true;
    }

    _notificationSettings = newSettings;
    notifyListeners();

    await saveAllNotificationSettings();
  }

  /// إلغاء تفعيل جميع الإشعارات
  Future<void> disableAllNotifications() async {
    Map<String, bool> newSettings = {};
    for (String key in _notificationSettings.keys) {
      newSettings[key] = false;
    }

    _notificationSettings = newSettings;
    notifyListeners();

    await saveAllNotificationSettings();
  }
}
