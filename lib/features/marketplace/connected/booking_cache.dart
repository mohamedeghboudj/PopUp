import 'dart:convert';

import 'package:sqflite/sqflite.dart';

import '../../../core/connected/rental_api.dart';

/// No unscoped history is imported. Arrival instructions live in memory only.
class BookingCache {
  BookingCache([this._path = 'popup_bookings.db']);
  final String _path;
  Future<Database>? _opening;
  Future<Database> get _db => _opening ??= openDatabase(
    _path,
    version: 1,
    singleInstance: false,
    onCreate: (db, _) async {
      await db.execute(
        'CREATE TABLE snapshots(uid TEXT NOT NULL, workspace TEXT NOT NULL, id TEXT NOT NULL, payload TEXT NOT NULL, PRIMARY KEY(uid,workspace,id))',
      );
      await db.execute(
        'CREATE TABLE outbox(uid TEXT NOT NULL, id TEXT NOT NULL, payload TEXT NOT NULL, PRIMARY KEY(uid,id))',
      );
    },
  );
  Future<List<Booking>> read(String uid, Workspace workspace) async {
    final rows = await (await _db).query(
      'snapshots',
      where: 'uid=? AND workspace=?',
      whereArgs: [uid, workspace.name],
      orderBy: 'rowid',
    );
    return rows
        .map((row) => Booking.fromJson(jsonDecode(row['payload'] as String)))
        .toList();
  }

  Future<void> replace(
    String uid,
    Workspace workspace,
    List<Booking> rows,
  ) async {
    await (await _db).transaction((tx) async {
      await tx.delete(
        'snapshots',
        where: 'uid=? AND workspace=?',
        whereArgs: [uid, workspace.name],
      );
      for (final row in rows) {
        await tx.insert('snapshots', {
          'uid': uid,
          'workspace': workspace.name,
          'id': row.id,
          'payload': jsonEncode(row.toJson()..remove('arrival')),
        });
      }
    });
  }

  Future<void> remember(String uid, BookingDraft draft) async {
    await (await _db).insert('outbox', {
      'uid': uid,
      'id': draft.id,
      'payload': jsonEncode(draft.toJson()),
    }, conflictAlgorithm: ConflictAlgorithm.ignore);
  }

  Future<List<BookingDraft>> pending(String uid) async {
    final rows = await (await _db).query(
      'outbox',
      where: 'uid=?',
      whereArgs: [uid],
    );
    return rows
        .map(
          (row) => BookingDraft.fromJson(jsonDecode(row['payload'] as String)),
        )
        .toList();
  }

  Future<void> forget(String uid, String id) async {
    await (await _db).delete(
      'outbox',
      where: 'uid=? AND id=?',
      whereArgs: [uid, id],
    );
  }

  Future<void> close() async {
    final opening = _opening;
    if (opening == null) return;
    try {
      await (await opening).close();
    } catch (_) {
      // A failed open has no usable handle to close.
    }
  }
}
