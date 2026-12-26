import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/models/admin.dart';
import 'package:frontend/screens/admin/admin_users_page.dart';
import 'package:frontend/services/admin_service.dart';

class FakeAdminService extends AdminService {
  FakeAdminService(this.items);
  final List<AdminUser> items;
  int updates = 0;

  @override
  Future<AdminUserPage> getUsers({
    String? q,
    String? role,
    bool? isActive,
    int skip = 0,
    int limit = 20,
  }) async => AdminUserPage(items: items, total: items.length);

  @override
  Future<AdminUser> setUserActive(int id, bool isActive) async {
    updates++;
    return items.single;
  }
}

void main() {
  testWidgets('Liste vide des utilisateurs', (tester) async {
    await tester.pumpWidget(
      MaterialApp(home: AdminUsersPage(service: FakeAdminService([]))),
    );
    await tester.pumpAndSettle();
    expect(find.text('Aucun utilisateur trouvé'), findsOneWidget);
  });

  testWidgets('Le nombre de RDV est visible avant la désactivation', (
    tester,
  ) async {
    final service = FakeAdminService([
      AdminUser.fromJson({
        'id': 1,
        'name': 'Dr Test',
        'email': 'test@example.com',
        'role': 'doctor',
        'is_active': true,
        'upcoming_appointments': 2,
      }),
    ]);
    await tester.pumpWidget(
      MaterialApp(home: AdminUsersPage(service: service)),
    );
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byType(Switch));
    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('2 rendez-vous à venir seront conservés'),
      findsOneWidget,
    );
    await tester.tap(find.text('Annuler'));
    await tester.pumpAndSettle();
    expect(service.updates, 0);
  });
}
