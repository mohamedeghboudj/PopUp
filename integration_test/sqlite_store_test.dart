import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:popup/core/database/rental_database.dart';
import 'package:popup/features/requests/data/rental_request_store.dart';
import 'package:popup/features/requests/data/sqlite_rental_request_store.dart';
import 'package:popup/shared/marketplace.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('real SQLite store persists across database reopen', (
    tester,
  ) async {
    await tester.pumpWidget(const SizedBox.shrink());
    const dbName = 'popup_test_store.db';
    final db1 = RentalDatabase(databaseName: dbName);
    final raw = await db1.open();
    await raw.delete(RentalDatabase.tableName);

    final store1 = SqliteRentalRequestStore(db1);
    final cafe = demoListings.firstWhere((l) => l.id == 'cafe');
    final projector = demoListings.firstWhere((l) => l.id == 'projector');

    await store1.insert(
      RentalRequest(
        cafe,
        RequestStatus.pending,
        DateTime(2026, 12, 12),
        DateTime(2026, 12, 13),
        "L'atelier — ورشة",
      ),
    );
    await store1.insert(
      RentalRequest(
        projector,
        RequestStatus.pending,
        DateTime(2026, 12, 14),
        DateTime(2026, 12, 14),
        'Pitch',
      ),
    );
    await store1.decide(cafe.id, RequestStatus.accepted);
    await db1.close();

    final db2 = RentalDatabase(databaseName: dbName);
    final store2 = SqliteRentalRequestStore(db2);
    final loaded = await store2.load();

    expect(loaded, hasLength(2));
    expect(loaded[0].listing.id, cafe.id);
    expect(loaded[0].status, RequestStatus.accepted);
    expect(loaded[0].activity, "L'atelier — ورشة");
    expect(loaded[1].listing.id, projector.id);
    expect(loaded[1].status, RequestStatus.pending);

    await expectLater(
      store2.insert(
        RentalRequest(
          cafe,
          RequestStatus.pending,
          DateTime(2026, 12, 15),
          DateTime(2026, 12, 15),
          'Duplicate',
        ),
      ),
      throwsA(
        isA<RentalStoreException>().having(
          (e) => e.failure,
          'failure',
          RentalFailure.duplicate,
        ),
      ),
    );

    await expectLater(
      store2.decide(cafe.id, RequestStatus.declined),
      throwsA(
        isA<RentalStoreException>().having(
          (e) => e.failure,
          'failure',
          RentalFailure.conflict,
        ),
      ),
    );

    final raw2 = await db2.open();
    await expectLater(
      raw2.rawInsert(
        "INSERT INTO ${RentalDatabase.tableName} VALUES ('bad1', 'Bad', 'Hydra', 0, '2026-12-12', '2026-12-12', 'Test', 'pending')",
      ),
      throwsException,
    );
    await expectLater(
      raw2.rawInsert(
        "INSERT INTO ${RentalDatabase.tableName} VALUES ('bad2', 'Bad', 'Hydra', 1000, '2026-12-12', '2026-12-12', 'Test', 'unknown')",
      ),
      throwsException,
    );
    await expectLater(
      raw2.rawInsert(
        "INSERT INTO ${RentalDatabase.tableName} VALUES (NULL, 'Bad', 'Hydra', 1000, '2026-12-12', '2026-12-12', 'Test', 'pending')",
      ),
      throwsException,
    );

    await db2.close();
  });
}
