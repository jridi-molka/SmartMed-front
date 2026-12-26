import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/app_notification.dart';
import '../../providers/notification_provider.dart';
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
    final color = Theme.of(context).colorScheme.primary;
    return ListTile(
      leading: Icon(_iconFor(n.type), color: n.isRead ? null : color),
      title: Text(
        n.title,
        style: TextStyle(
          fontWeight: n.isRead ? FontWeight.normal : FontWeight.bold,
        ),
      ),
      subtitle: Text('${n.body}\n${_date(n.createdAt)}'),
      isThreeLine: true,
      trailing: n.isRead
          ? null
          : Icon(Icons.circle, size: 10, color: color),
      onTap: () => p.markRead(n),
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
      child: ListView.separated(
        itemCount: p.items.length,
        separatorBuilder: (_, _) => const Divider(height: 1),
        itemBuilder: (context, i) => _buildItem(p, p.items[i]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<NotificationProvider>(
      builder: (context, p, _) => Scaffold(
        appBar: AppBar(
          title: const Text('Notifications'),
          actions: [
            TextButton(
              onPressed: p.unreadCount > 0 ? p.markAllRead : null,
              child: const Text('Tout lire'),
            ),
          ],
        ),
        body: _buildBody(p),
      ),
    );
  }
}