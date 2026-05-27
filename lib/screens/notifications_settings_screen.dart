import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '../services/app_localizations.dart';
import '../services/auth_service.dart';
import '../services/firestore_service.dart';
import '../services/notification_service.dart';
import 'expiration_tracker_screen.dart';

class NotificationsSettingsScreen extends StatefulWidget {
  const NotificationsSettingsScreen({
    super.key,
    this.firestoreService,
    this.authService,
  });

  final FirestoreService? firestoreService;
  final AuthService? authService;

  @override
  State<NotificationsSettingsScreen> createState() =>
      _NotificationsSettingsScreenState();
}

class _NotificationsSettingsScreenState
    extends State<NotificationsSettingsScreen> {
  late final FirestoreService _firestoreService;
  late final AuthService _authService;

  @override
  void initState() {
    super.initState();
    _firestoreService = widget.firestoreService ?? FirestoreService();
    _authService = widget.authService ?? AuthService();
  }

  Future<void> _updateSetting(String key, dynamic value) async {
    final String? userId = _authService.currentUser?.uid;
    if (userId != null) {
      await _firestoreService.updateNotificationSettings(
        userId,
        <String, dynamic>{key: value},
      );

      // Special action: if Expiration Reminders is toggled ON, check for expiring items and trigger notification
      if (key == 'expirationReminders' && value == true) {
        // We need to retrieve the current days threshold first, which we can get from Firestore
        final DocumentSnapshot<Map<String, dynamic>> doc =
            await FirebaseFirestore.instance
                .collection('users')
                .doc(userId)
                .get();
        final int threshold = doc.data()?['notifyBeforeDays'] as int? ?? 3;
        await _checkAndTriggerNotification(userId, threshold);
      }
    }
  }

  Future<void> _checkAndTriggerNotification(
    String userId,
    int threshold,
  ) async {
    final List<Map<String, dynamic>> expiringFoods = await _firestoreService
        .getExpiringFoods(userId, threshold);

    if (expiringFoods.isNotEmpty && mounted) {
      final String bodyText = expiringFoods.length == 1
          ? '${expiringFoods.first['name']} is expiring soon!'
          : '${expiringFoods.first['name']} and ${expiringFoods.length - 1} other items are expiring soon!';

      NotificationService.show(
        context,
        title: 'Expiring Items Alert',
        body: bodyText,
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute<void>(
              builder: (BuildContext context) => ExpirationTrackerScreen(
                firestoreService: _firestoreService,
                authService: _authService,
              ),
            ),
          );
        },
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final String? userId = _authService.currentUser?.uid;
    final ColorScheme colorScheme = Theme.of(context).colorScheme;

    if (userId == null) {
      return Scaffold(
        appBar: AppBar(title: Text(context.tr('notifications'))),
        body: Center(child: Text(context.tr('pleaseSignIn'))),
      );
    }

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          context.tr('notifications'),
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 22),
        ),
      ),
      body: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        stream: _firestoreService.userPrefsStream(userId),
        builder:
            (
              BuildContext context,
              AsyncSnapshot<DocumentSnapshot<Map<String, dynamic>>> snapshot,
            ) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }
              if (snapshot.hasError) {
                return Center(
                  child: Text(
                    'Error: ${snapshot.error}',
                    style: const TextStyle(color: Colors.red),
                  ),
                );
              }

              final Map<String, dynamic> data =
                  snapshot.data?.data() ?? <String, dynamic>{};

              // Notification settings state mapping
              final bool expirationReminders =
                  data['expirationReminders'] as bool? ?? false;
              final bool lowStockWarnings =
                  data['lowStockWarnings'] as bool? ?? false;
              final int notifyBeforeDays =
                  (data['notifyBeforeDays'] as num?)?.toInt() ?? 3;

              return ListView(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 16,
                ),
                children: <Widget>[
                  // PANTRY ALERTS SECTION
                  _buildSectionHeader(context.tr('pantryAlerts')),
                  _buildCardContainer(<Widget>[
                    _buildToggleRow(
                      icon: Icons.access_time_rounded,
                      iconColor: Colors.orange,
                      iconBgColor: Colors.orange.withAlpha(25),
                      title: context.tr('expirationReminders'),
                      subtitle: context.tr('expirationRemindersDesc'),
                      value: expirationReminders,
                      onChanged: (bool val) =>
                          _updateSetting('expirationReminders', val),
                      key: const ValueKey<String>(
                        'toggle_expiration_reminders',
                      ),
                    ),
                    const Divider(height: 1, indent: 64, color: Colors.grey),
                    _buildToggleRow(
                      icon: Icons.notifications_off_outlined,
                      iconColor: colorScheme.primary,
                      iconBgColor: colorScheme.primary.withAlpha(25),
                      title: context.tr('lowStockWarnings'),
                      subtitle: context.tr('lowStockWarningsDesc'),
                      value: lowStockWarnings,
                      onChanged: (bool val) =>
                          _updateSetting('lowStockWarnings', val),
                      key: const ValueKey<String>('toggle_low_stock_warnings'),
                    ),
                  ]),
                  const SizedBox(height: 24),

                  // REMINDER TIMING SECTION
                  _buildSectionHeader(context.tr('reminderTiming')),
                  _buildCardContainer(<Widget>[
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: <Widget>[
                          Text(
                            context.tr('notifyMeBefore'),
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          Text(
                            '$notifyBeforeDays ${notifyBeforeDays == 1 ? 'day' : 'days'}',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                    SliderTheme(
                      data: SliderTheme.of(context).copyWith(
                        trackHeight: 6,
                        activeTrackColor: colorScheme.primary,
                        inactiveTrackColor: Colors.grey.withAlpha(50),
                        thumbColor: colorScheme.primary,
                        overlayColor: colorScheme.primary.withAlpha(30),
                      ),
                      child: Slider(
                        key: const ValueKey<String>('slider_notify_days'),
                        value: notifyBeforeDays.toDouble(),
                        min: 1.0,
                        max: 7.0,
                        divisions: 6,
                        onChanged: (double val) {
                          setState(() {
                            // Optimistic UI update before write
                          });
                          _updateSetting('notifyBeforeDays', val.toInt());
                        },
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: <Widget>[
                          Text(
                            '1 day',
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.grey.shade500,
                            ),
                          ),
                          Text(
                            '7 days',
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.grey.shade500,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ]),
                ],
              );
            },
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 8),
      child: Text(
        title.toUpperCase(),
        style: TextStyle(
          color: Colors.grey.shade500,
          fontSize: 12,
          fontWeight: FontWeight.bold,
          letterSpacing: 1.2,
        ),
      ),
    );
  }

  Widget _buildCardContainer(List<Widget> children) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E1E24) : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark ? Colors.white.withAlpha(15) : Colors.transparent,
        ),
        boxShadow: <BoxShadow>[
          if (!isDark)
            BoxShadow(
              color: Colors.black.withAlpha(15),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
        ],
      ),
      child: Column(children: children),
    );
  }

  Widget _buildToggleRow({
    required IconData icon,
    required Color iconColor,
    required Color iconBgColor,
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
    required Key key,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: <Widget>[
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: iconBgColor,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: iconColor, size: 20),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: TextStyle(fontSize: 12, color: Colors.grey.shade500),
                ),
              ],
            ),
          ),
          Switch(
            key: key,
            value: value,
            onChanged: onChanged,
            activeThumbColor: Colors.teal.shade400,
          ),
        ],
      ),
    );
  }
}
