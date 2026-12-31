import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/connected/rental_api.dart';
import 'booking_cache.dart';

class BookingState {
  BookingState({
    Iterable<Booking> rows = const [],
    Iterable<BookingDraft> pending = const [],
    this.loading = false,
    this.stale = false,
    this.busyId,
    this.errorCode,
  }) : rows = List.unmodifiable(rows),
       pending = List.unmodifiable(pending);
  final List<Booking> rows;
  final List<BookingDraft> pending;
  final bool loading, stale;
  final String? busyId, errorCode;
  bool get busy => loading || busyId != null;
  Booking? find(String id) => rows.where((r) => r.id == id).firstOrNull;
}

class BookingCubit extends Cubit<BookingState> {
  BookingCubit({
    required this.account,
    required this.workspace,
    required this.api,
    required this.cache,
  }) : super(BookingState());
  final Account account;
  final Workspace workspace;
  final RentalApi api;
  final BookingCache cache;
  String get _uid => account.uid;
  bool get _renter => workspace == Workspace.renter;
  bool _started = false;
  bool _closing = false;
  bool get _disposed => isClosed || _closing;
  List<Booking> _rows = [];
  final Map<String, BookingDraft> _pending = {};
  bool _stale = true;
  bool _diskError = false;

  void _publish({String? busyId, bool loading = false, String? error}) {
    if (_disposed) return;
    emit(
      BookingState(
        rows: _rows,
        pending: _pending.values,
        loading: loading,
        stale: _stale,
        busyId: busyId,
        errorCode: error ?? (_diskError ? 'cache' : null),
      ),
    );
  }

  Booking _visible(Booking row) {
    if (row.arrival == null ||
        (!_stale && _renter && row.status == BookingStatus.accepted)) {
      return row;
    }
    return Booking.fromJson(row.toJson()..remove('arrival'));
  }

  Future<void> refresh() async {
    if (_disposed || state.busy || !account.roles.contains(workspace)) return;
    _diskError = false;
    _stale = true;
    _rows = _rows.map(_visible).toList();
    _publish(loading: true);
    if (!_started) {
      _started = true;
      try {
        if (_renter) {
          final drafts = await cache.pending(_uid);
          if (_disposed) return;
          for (final d in drafts) {
            _pending[d.id] = d;
          }
        }
        final saved = await cache.read(_uid, workspace);
        if (_disposed) return;
        _rows = saved.map(_visible).toList();
        _publish(loading: true);
      } catch (_) {
        _diskError = true;
      }
    }
    if (!_disposed) await _read();
  }

  Future<void> _read({String? error}) async {
    try {
      final rows = await api.inbox(workspace);
      if (_disposed) return;
      _stale = false;
      _rows = rows.map(_visible).toList();
      await _save();
    } catch (e) {
      if (_disposed) return;
      _stale = true;
      final code = _code(e);
      if (code == 'forbidden' || code == 'unauthorized') {
        _rows = [];
        _pending.clear();
      } else {
        _rows = _rows.map(_visible).toList();
      }
      error ??= code;
    }
    _publish(error: error);
  }

  Future<void> _save() async {
    try {
      await cache.replace(_uid, workspace, _rows);
      if (_disposed) return;
      for (final row in _rows) {
        if (_pending.containsKey(row.id)) {
          await _forget(row.id);
          if (_disposed) return;
        }
      }
    } catch (_) {
      _diskError = true;
    }
    // Even if local storage fails, never invite a duplicate confirmed rental.
    for (final row in _rows) {
      _pending.remove(row.id);
    }
  }

  Future<void> _forget(String id) async {
    _pending.remove(id);
    try {
      await cache.forget(_uid, id);
    } catch (_) {
      _diskError = true;
    }
  }

  String _code(Object e) => e is ApiFailure ? e.code : 'unavailable';

  Future<void> submit(BookingDraft draft) async {
    if (!_renter || state.find(draft.id) != null) return;
    await _write(draft.id, () => api.submit(draft), draft: draft);
  }

  Future<void> decide(String id, HostDecision decision) async {
    if (_renter || _stale || state.find(id)?.status != BookingStatus.pending) {
      return;
    }
    await _write(id, () => api.decide(id, decision));
  }

  Future<void> cancel(String id) async {
    if (!_renter ||
        _stale ||
        !{
          BookingStatus.pending,
          BookingStatus.accepted,
        }.contains(state.find(id)?.status)) {
      return;
    }
    await _write(id, () => api.cancel(id));
  }

  Future<void> _write(
    String id,
    Future<Booking> Function() send, {
    BookingDraft? draft,
  }) async {
    if (_disposed || state.busy || !account.roles.contains(workspace)) return;
    _diskError = false;
    _publish(busyId: id);
    if (draft != null) {
      try {
        await cache.remember(_uid, draft);
        if (_disposed) return;
        _pending[id] = draft;
      } catch (_) {
        _publish(error: 'storage');
        return;
      }
    }
    try {
      final result = await send();
      if (_disposed) return;
      if (result.id != id) throw const ApiFailure('bad_response');
      final needsRefresh = _stale;
      _rows = [_visible(result), ..._rows.where((r) => r.id != id)];
      await _save();
      if (_disposed) return;
      if (_diskError || needsRefresh) {
        await _read();
        return;
      }
      _publish();
    } catch (e) {
      if (_disposed) return;
      final code = _code(e);
      final uncertain = {
        'timeout',
        'unavailable',
        'bad_response',
      }.contains(code);
      if (draft != null && !uncertain) await _forget(id);
      if (_disposed) return;
      if (uncertain && draft != null) {
        _stale = true;
        _rows = _rows.map(_visible).toList();
        _publish(error: code);
      } else {
        await _read(error: code);
      }
    }
  }

  @override
  Future<void> close() async {
    _closing = true;
    await cache.close();
    return super.close();
  }
}
