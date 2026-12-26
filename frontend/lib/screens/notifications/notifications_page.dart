import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../models/app_notification.dart';
import '../../providers/notification_provider.dart';
import '../../widgets/app_card.dart';
import '../../widgets/hero_header.dart';
import '../../widgets/state_message.dart';

class NotificationsPage extends StatefulWidget {
  const NotificationsPage({super.key});

  @override
  State<NotificationsPage> createState() => _NotificationsPageState();
}

class _NotificationsPageState extends State<NotificationsPage> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<NotificationProvider>().load();
    });
  }

  IconData _iconFor(String type) => switch (type) {
        'queue_soon' => Icons.hourglass_top,
        'queue_called' => Icons.campaign_outlined,
        'review_hidden' => Icons.visibility_off_outlined,
        _ => Icons.notifications_outlined,
      };

  String _date(DateTime d) {
    final l = d.toLocal();
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(l.day)}/${two(l.month)} ${two(l.hour)}:${two(l.minute)}';
  }

  Widget _buildItem(NotificationProvider p, AppNotification n) {
    return AppCard(
      padding: const EdgeInsets.all(16),
      onTap: () => p.markRead(n),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // En gris quand la notification est lue
          AvatarCircle(
            icon: _iconFor(n.type),
            size: 48,
            color: n.isRead ? AppColors.muted : AppColors.primary,
            background:
                n.isRead ? AppColors.background : AppColors.primarySoft,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  n.title,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight:
                        n.isRead ? FontWeight.normal : FontWeight.w800,
                    color: AppColors.ink,
                  ),
                ),
                const SizedBox(height: 2),
                Text(n.body, style: const TextStyle(color: AppColors.muted)),
                const SizedBox(height: 6),
                Text(
                  _date(n.createdAt),
                  style: const TextStyle(fontSize: 12, color: AppColors.muted),
                ),
              ],
            ),
          ),
          if (!n.isRead) ...[
            const SizedBox(width: 8),
            const Icon(Icons.circle, size: 10, color: AppColors.primary),
          ],
        ],
      ),
    );
  }

  Widget _buildBody(NotificationProvider p) {
    if (p.isLoading && p.items.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    if (p.error != null && p.items.isEmpty) {
      return StateMessage.error(p.error!, onRetry: p.load);
    }
    if (p.items.isEmpty) {
      return const StateMessage(
        icon: Icons.notifications_none,
        title: 'Aucune notification',
        subtitle: 'Vous serez prévenu ici quand votre tour approche.',
      );
    }
    return RefreshIndicator(
      onRefresh: p.load,
      child: MaxWidth(
        child: ListView.separated(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
          itemCount: p.items.length,
          separatorBuilder: (_, _) => const SizedBox(height: 12),
          itemBuilder: (context, i) => _buildItem(p, p.items[i]),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<NotificationProvider>(
      builder: (context, p, _) => Scaffold(
        body: Column(
          children: [
            HeroHeader(
              title: 'Notifications',
              illustration: const HeroIcon(icon: Icons.notifications),
              trailing: TextButton(
                style: TextButton.styleFrom(
                  foregroundColor: Colors.white,
                  disabledForegroundColor: Colors.white.withAlpha(140),
                ),
                onPressed: p.unreadCount > 0 ? p.markAllRead : null,
                child: const Text('Tout lire'),
              ),
            ),
            Expanded(child: _buildBody(p)),
          ],
        ),
      ),
    );
  }
}