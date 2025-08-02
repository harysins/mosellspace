import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/notification_provider.dart';
import '../constants/app_colors.dart';

class NotificationSettingsScreen extends StatefulWidget {
  const NotificationSettingsScreen({super.key});

  @override
  State<NotificationSettingsScreen> createState() =>
      _NotificationSettingsScreenState();
}

class _NotificationSettingsScreenState
    extends State<NotificationSettingsScreen> {
  @override
  void initState() {
    super.initState();
    // تحميل الإعدادات عند فتح الشاشة
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<NotificationProvider>().loadNotificationSettings();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('إعدادات الإشعارات'),
        backgroundColor: AppColors.primaryBlue,
        foregroundColor: AppColors.white,
        actions: [
          Consumer<NotificationProvider>(
            builder: (context, notificationProvider, child) {
              return PopupMenuButton<String>(
                onSelected: (value) async {
                  switch (value) {
                    case 'enable_all':
                      await notificationProvider.enableAllNotifications();
                      _showSnackBar('تم تفعيل جميع الإشعارات');
                      break;
                    case 'disable_all':
                      await notificationProvider.disableAllNotifications();
                      _showSnackBar('تم إلغاء تفعيل جميع الإشعارات');
                      break;
                    case 'cancel_all':
                      await notificationProvider.cancelAllNotifications();
                      _showSnackBar('تم إلغاء جميع الإشعارات المعلقة');
                      break;
                  }
                },
                itemBuilder: (context) => [
                  const PopupMenuItem(
                    value: 'enable_all',
                    child: Row(
                      children: [
                        Icon(
                          Icons.notifications_active,
                          color: AppColors.primaryBlue,
                        ),
                        SizedBox(width: 8),
                        Text('تفعيل الكل'),
                      ],
                    ),
                  ),
                  const PopupMenuItem(
                    value: 'disable_all',
                    child: Row(
                      children: [
                        Icon(Icons.notifications_off, color: AppColors.grey),
                        SizedBox(width: 8),
                        Text('إلغاء تفعيل الكل'),
                      ],
                    ),
                  ),
                  const PopupMenuItem(
                    value: 'cancel_all',
                    child: Row(
                      children: [
                        Icon(Icons.clear_all, color: AppColors.error),
                        SizedBox(width: 8),
                        Text('إلغاء الإشعارات المعلقة'),
                      ],
                    ),
                  ),
                ],
              );
            },
          ),
        ],
      ),
      body: Consumer<NotificationProvider>(
        builder: (context, notificationProvider, child) {
          if (notificationProvider.isLoading) {
            return const Center(
              child: CircularProgressIndicator(color: AppColors.primaryBlue),
            );
          }

          if (notificationProvider.error != null) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.error_outline, size: 64, color: AppColors.error),
                  const SizedBox(height: 16),
                  Text(
                    'حدث خطأ',
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      color: AppColors.error,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 32),
                    child: Text(
                      notificationProvider.error!,
                      textAlign: TextAlign.center,
                      style: Theme.of(
                        context,
                      ).textTheme.bodyMedium?.copyWith(color: AppColors.grey),
                    ),
                  ),
                  const SizedBox(height: 24),
                  ElevatedButton.icon(
                    onPressed: () {
                      notificationProvider.clearError();
                      notificationProvider.loadNotificationSettings();
                    },
                    icon: const Icon(Icons.refresh),
                    label: const Text('إعادة المحاولة'),
                  ),
                ],
              ),
            );
          }

          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // معلومات عامة
                _buildInfoCard(notificationProvider),
                const SizedBox(height: 24),

                // إعدادات الإشعارات
                _buildNotificationSettings(notificationProvider),
                const SizedBox(height: 24),

                // معلومات إضافية
                _buildAdditionalInfo(),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildInfoCard(NotificationProvider notificationProvider) {
    int enabledCount = notificationProvider.enabledNotificationsCount;
    int totalCount = notificationProvider.notificationSettings.length;

    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.info_outline,
                  color: AppColors.primaryBlue,
                  size: 24,
                ),
                const SizedBox(width: 8),
                Text(
                  'معلومات الإشعارات',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: AppColors.primaryBlue,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'الإشعارات المفعلة:',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                Text(
                  '$enabledCount من $totalCount',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: enabledCount > 0
                        ? AppColors.primaryBlue
                        : AppColors.grey,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            LinearProgressIndicator(
              value: totalCount > 0 ? enabledCount / totalCount : 0,
              backgroundColor: AppColors.lightGrey,
              valueColor: AlwaysStoppedAnimation<Color>(
                enabledCount > 0 ? AppColors.primaryBlue : AppColors.grey,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNotificationSettings(NotificationProvider notificationProvider) {
    final settings = notificationProvider.notificationSettings;

    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'أنواع الإشعارات',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
                color: AppColors.primaryBlue,
              ),
            ),
            const SizedBox(height: 16),

            // إشعارات العقارات الجديدة
            _buildNotificationTile(
              title: 'العقارات الجديدة',
              subtitle: 'إشعار عند إضافة عقارات جديدة',
              icon: Icons.home_outlined,
              value: settings['newProperties'] ?? false,
              onChanged: (value) {
                notificationProvider.updateNotificationSetting(
                  'newProperties',
                  value,
                );
              },
            ),

            const Divider(height: 32),

            // إشعارات تحديث العقارات
            _buildNotificationTile(
              title: 'تحديثات العقارات',
              subtitle: 'إشعار عند تحديث معلومات العقارات',
              icon: Icons.update,
              value: settings['propertyUpdates'] ?? false,
              onChanged: (value) {
                notificationProvider.updateNotificationSetting(
                  'propertyUpdates',
                  value,
                );
              },
            ),

            const Divider(height: 32),

            // إشعارات الرسائل
            _buildNotificationTile(
              title: 'الرسائل',
              subtitle: 'إشعار عند تلقي رسائل جديدة',
              icon: Icons.message_outlined,
              value: settings['messages'] ?? false,
              onChanged: (value) {
                notificationProvider.updateNotificationSetting(
                  'messages',
                  value,
                );
              },
            ),

            const Divider(height: 32),

            // إشعارات عامة
            _buildNotificationTile(
              title: 'الإشعارات العامة',
              subtitle: 'إشعارات التطبيق والتحديثات العامة',
              icon: Icons.notifications_outlined,
              value: settings['general'] ?? false,
              onChanged: (value) {
                notificationProvider.updateNotificationSetting(
                  'general',
                  value,
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNotificationTile({
    required String title,
    required String subtitle,
    required IconData icon,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: value
                ? AppColors.primaryBlue.withOpacity(0.1)
                : AppColors.lightGrey.withOpacity(0.3),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(
            icon,
            color: value ? AppColors.primaryBlue : AppColors.grey,
            size: 24,
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: Theme.of(
                  context,
                ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 4),
              Text(
                subtitle,
                style: Theme.of(
                  context,
                ).textTheme.bodySmall?.copyWith(color: AppColors.grey),
              ),
            ],
          ),
        ),
        Switch(
          value: value,
          onChanged: onChanged,
          activeColor: AppColors.primaryBlue,
          activeTrackColor: AppColors.lightBlue,
        ),
      ],
    );
  }

  Widget _buildAdditionalInfo() {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.help_outline,
                  color: AppColors.primaryBlue,
                  size: 24,
                ),
                const SizedBox(width: 8),
                Text(
                  'معلومات مفيدة',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: AppColors.primaryBlue,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            _buildInfoItem(
              icon: Icons.schedule,
              text: 'يمكنك تغيير إعدادات الإشعارات في أي وقت',
            ),
            const SizedBox(height: 8),
            _buildInfoItem(
              icon: Icons.security,
              text: 'إعداداتك محفوظة بشكل آمن ومتزامنة عبر أجهزتك',
            ),
            const SizedBox(height: 8),
            _buildInfoItem(
              icon: Icons.battery_saver,
              text: 'إلغاء تفعيل الإشعارات غير المرغوبة يوفر البطارية',
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoItem({required IconData icon, required String text}) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 16, color: AppColors.grey),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: Theme.of(
              context,
            ).textTheme.bodySmall?.copyWith(color: AppColors.grey),
          ),
        ),
      ],
    );
  }

  void _showSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: AppColors.primaryBlue,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
    );
  }
}
