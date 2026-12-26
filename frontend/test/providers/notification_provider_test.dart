import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/models/app_notification.dart';
import 'package:frontend/providers/notification_provider.dart';
import 'package:frontend/services/notification_service.dart';

AppNotification _notification(int id, {bool read = false}) => AppNotification(
      id: id,
      type: 'queue_soon',
      title: 'Bientôt votre tour',
      body: 'Il reste 2 patients avant vous.',
      createdAt: DateTime(2026, 12, 25, 10),
      readAt: read ? DateTime(2026, 12, 25, 11) : null,
    );

/// Faux service : aucune connexion au serveur.
class FakeNotificationService extends NotificationService {
  int unread;
  List<AppNotification> items;
  Completer<int>? pendingCount; // simule une réponse qui arrive en retard

  FakeNotificationService({this.unread = 0, List<AppNotification>? items})
      : items = items ?? [];

  @override
  Future<int> getUnreadCount() {
    if (pendingCount != null) return pendingCount!.future;
    return Future.value(unread);
  }

  @override
  Future<AppNotificationPage> getNotifications({
    bool unreadOnly = false,
    int skip = 0,
    int limit = 50,
  }) async =>
      AppNotificationPage(items: items, total: items.length);

  @override
  Future<AppNotification> markRead(int id) async =>
      _notification(id, read: true);
}

void main() {
  test('refreshCount remplit le badge', () async {
    final provider =
        NotificationProvider(service: FakeNotificationService(unread: 3));

    await provider.refreshCount();

    expect(provider.unreadCount, 3);
  });

  test('load remplit la liste et le badge', () async {
    final provider = NotificationProvider(
      service: FakeNotificationService(
        unread: 2,
        items: [_notification(1), _notification(2)],
      ),
    );

    await provider.load();

    expect(provider.items.length, 2);
    expect(provider.unreadCount, 2);
    expect(provider.isLoading, false);
    expect(provider.error, isNull);
  });

  test('markRead marque la notification comme lue et baisse le badge',
      () async {
    final provider = NotificationProvider(
      service: FakeNotificationService(
        unread: 2,
        items: [_notification(1), _notification(2)],
      ),
    );
    await provider.load();

    await provider.markRead(provider.items.first);

    expect(provider.items.first.isRead, true);
    expect(provider.unreadCount, 1);
  });

  test('clear vide tout à la déconnexion', () async {
    final provider = NotificationProvider(
      service: FakeNotificationService(
        unread: 2,
        items: [_notification(1), _notification(2)],
      ),
    );
    await provider.load();

    provider.clear();

    expect(provider.items, isEmpty);
    expect(provider.unreadCount, 0);
    expect(provider.error, isNull);
    expect(provider.isLoading, false);
  });

  test('une réponse qui arrive après la déconnexion est ignorée', () async {
    final fake = FakeNotificationService()..pendingCount = Completer<int>();
    final provider = NotificationProvider(service: fake);

    final pending = provider.refreshCount(); // la réponse n'est pas encore arrivée
    provider.clear(); // l'utilisateur se déconnecte
    fake.pendingCount!.complete(5); // la réponse de l'ancien utilisateur arrive
    await pending;

    // Le compteur de l'ancien utilisateur ne doit PAS s'afficher chez le suivant.
    expect(provider.unreadCount, 0);
  });
}