import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/connected/rental_api.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../shared/marketplace.dart';
import '../../explore/listing_presentation.dart';
import '../../requests/request_rules.dart';
import 'booking_copy.dart';
import 'booking_cubit.dart';
import 'booking_widgets.dart';

Listing _listing(Booking row) =>
    Listing(row.draft.listingId, row.name, row.commune, row.draft.dailyDzd);
bool _active(Booking row) =>
    row.status == BookingStatus.pending || row.status == BookingStatus.accepted;

class BookingInbox extends StatefulWidget {
  const BookingInbox({required this.workspace, super.key});
  final Workspace workspace;
  @override
  State<BookingInbox> createState() => _InboxState();
}

class _InboxState extends State<BookingInbox> {
  bool history = false;
  @override
  Widget build(BuildContext context) {
    final cubit = context.read<BookingCubit>();
    final s = context.watch<BookingCubit>().state;
    final l = AppLocalizations.of(context)!;
    final host = widget.workspace == Workspace.host;
    final rows = s.rows.where((r) => _active(r) != history);
    if (s.loading && s.rows.isEmpty && s.pending.isEmpty) {
      return Center(
        child: CircularProgressIndicator(semanticsLabel: l.requestsLoading),
      );
    }
    return RefreshIndicator(
      onRefresh: cubit.refresh,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(24, 12, 24, 28),
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  host ? l.navIncoming : l.requestsHeading,
                  style: Theme.of(context).textTheme.headlineMedium
                      ?.copyWith(fontWeight: FontWeight.bold),
                ),
              ),
              IconButton(
                tooltip: context.tr('Refresh', 'تحديث'),
                onPressed: s.busy ? null : cubit.refresh,
                icon: const Icon(Icons.refresh),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            children: [
              for (final isHistory in [false, true])
                ChoiceChip(
                  label: Text(
                    isHistory
                        ? context.tr('History', 'السجل')
                        : context.tr('Active', 'الحالية'),
                  ),
                  selected: history == isHistory,
                  onSelected: (_) => setState(() => history = isHistory),
                ),
            ],
          ),
          if (s.loading) const LinearProgressIndicator(),
          const SizedBox(height: 12),
          if (s.errorCode != null || s.stale) ...[
            BookingHint(
              s.errorCode == null
                  ? context.tr('Checking saved requests…', 'جار تحديث الطلبات…')
                  : context.failure(s.errorCode),
              warning: true,
            ),
            if (!s.busy)
              TextButton(
                onPressed: cubit.refresh,
                child: Text(l.requestsRetry),
              ),
          ],
          if (!history && !host)
            for (final draft in s.pending)
              Card.outlined(
                child: ListTile(
                  title: Text(
                    context.tr('Delivery unconfirmed', 'لم يتم تأكيد الإرسال'),
                  ),
                  subtitle: Text('${context.dates(draft)}\n${draft.activity}'),
                  onTap: s.busy ? null : () => cubit.submit(draft),
                  trailing: const Icon(Icons.refresh),
                ),
              ),
          if (rows.isEmpty && !s.loading && (s.pending.isEmpty || history))
            Padding(
              padding: const EdgeInsets.only(top: 20),
              child: BookingHint(
                history
                    ? context.tr(
                        'Past decisions and cancellations will appear here.',
                        'ستظهر هنا القرارات السابقة والإلغاءات.',
                      )
                    : host
                    ? context.tr(
                        'Requests for your listings will appear here.',
                        'ستظهر طلبات عروضك هنا.',
                      )
                    : l.requestsEmptyBody,
              ),
            ),
          for (final row in rows)
            Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: _Card(row),
            ),
        ],
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge(this.status);
  final BookingStatus status;
  @override
  Widget build(BuildContext context) {
    final (icon, bg, fg) = switch (status) {
      BookingStatus.pending => (
        Icons.schedule,
        const Color(0xfffff1d7),
        const Color(0xff825700),
      ),
      BookingStatus.accepted => (
        Icons.check_circle_outline,
        const Color(0xffe7f1eb),
        const Color(0xff106b56),
      ),
      _ => (Icons.history, const Color(0xffeceeec), const Color(0xff46544e)),
    };
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(24),
        ),
        child: Wrap(
          spacing: 6,
          children: [
            Icon(icon, size: 18, color: fg),
            Text(context.status(status), style: TextStyle(color: fg)),
          ],
        ),
      ),
    );
  }
}

class _Card extends StatelessWidget {
  const _Card(this.row);
  final Booking row;
  @override
  Widget build(BuildContext context) {
    final cubit = context.read<BookingCubit>();
    return Card.outlined(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 10,
          children: [
            _Badge(row.status),
            ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: SizedBox(
                height: row.draft.listingId == 'cafe' ? 140 : 72,
                child: ListingVisual(
                  presentation: ListingPresentation.forListing(_listing(row)),
                ),
              ),
            ),
            Text(row.name, style: Theme.of(context).textTheme.titleLarge),
            Text(context.dates(row.draft)),
            Text(
              row.draft.activity,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
            ),
            Text(
              AppLocalizations.of(context)!.requestTotal(row.totalDzd),
              style: Theme.of(context).textTheme.titleMedium,
            ),
            OutlinedButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => BlocProvider.value(
                    value: cubit,
                    child: BookingDetails(id: row.id),
                  ),
                ),
              ),
              child: Text(context.tr('View request', 'عرض الطلب')),
            ),
          ],
        ),
      ),
    );
  }
}

class BookingDetails extends StatelessWidget {
  const BookingDetails({required this.id, this.sent = false, super.key});
  final String id;
  final bool sent;

  Future<void> _confirm(BuildContext context, HostDecision? decision) async {
    final cubit = context.read<BookingCubit>();
    final title = _action(context, decision);
    final message = switch (decision) {
      HostDecision.accepted => context.tr(
        'Accepting reserves these dates. Overlapping requests cannot be accepted.',
        'سيتم حجز هذه التواريخ ولن يمكن قبول طلبات متداخلة.',
      ),
      HostDecision.declined => context.tr(
        'The renter will see your decision. This cannot be undone.',
        'سيظهر قرارك للمستأجر ولا يمكن التراجع عنه.',
      ),
      null => context.tr(
        'This cancels the request and releases any reserved days. There is no charge.',
        'سيتم إلغاء الطلب وتحرير الأيام المحجوزة دون رسوم.',
      ),
    };
    final confirmed = await showDialog<bool>(
      context: context,
      useRootNavigator: false,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(context.tr('Go back', 'رجوع')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(context.tr('Confirm', 'تأكيد')),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    if (decision == null) {
      await cubit.cancel(id);
    } else {
      await cubit.decide(id, decision);
    }
  }

  String _action(BuildContext context, HostDecision? d) => switch (d) {
    HostDecision.accepted => context.tr('Accept request', 'قبول الطلب'),
    HostDecision.declined => context.tr('Decline request', 'رفض الطلب'),
    null => context.tr('Cancel request', 'إلغاء الطلب'),
  };

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<BookingCubit>();
    final s = context.watch<BookingCubit>().state;
    final row = s.find(id);
    final host = cubit.workspace == Workspace.host;
    final header = host
        ? context.tr('Review request', 'مراجعة الطلب')
        : context.tr('Request details', 'تفاصيل الطلب');
    final pending = row?.status == BookingStatus.pending;
    final canAct =
        row != null &&
        !s.stale &&
        !s.busy &&
        (pending
            ? row.expiresAt.isAfter(DateTime.now().toUtc())
            : !host &&
                  row.status == BookingStatus.accepted &&
                  !rentalStarted(row.draft));
    return PopScope(
      canPop: s.busyId == null,
      child: Scaffold(
        appBar: AppBar(
          title: Text(header),
          actions: [
            IconButton(
              onPressed: s.busy ? null : cubit.refresh,
              tooltip: context.tr('Refresh', 'تحديث'),
              icon: const Icon(Icons.refresh),
            ),
          ],
        ),
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 12, 24, 32),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (s.busy) const LinearProgressIndicator(),
                if (s.errorCode != null)
                  BookingHint(context.failure(s.errorCode), warning: true),
                if (row == null)
                  Text(
                    context.tr(
                      'This request is no longer available.',
                      'هذا الطلب لم يعد متاحا.',
                    ),
                  )
                else ...[
                  _Badge(row.status),
                  const SizedBox(height: 16),
                  if (sent && pending)
                    Text(
                      context.tr('Request sent', 'تم إرسال الطلب'),
                      style: Theme.of(context).textTheme.headlineMedium,
                    ),
                  ListingSummary(_listing(row)),
                  const SizedBox(height: 20),
                  Text(
                    context.dates(row.draft),
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    context.tr('Planned activity', 'النشاط المخطط'),
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  Text(row.draft.activity),
                  const SizedBox(height: 18),
                  PriceBreakdown(
                    days: rentalDays(
                      parseIsoDate(row.draft.startDay)!,
                      parseIsoDate(row.draft.endDay)!,
                    ),
                    rate: row.draft.dailyDzd,
                    fee: row.feeDzd,
                    total: row.totalDzd,
                  ),
                  const SizedBox(height: 16),
                  if (!s.stale &&
                      !host &&
                      row.status == BookingStatus.accepted &&
                      row.arrival != null)
                    BookingHint(row.arrival!),
                  if (pending)
                    BookingHint(
                      row.expiresAt.isAfter(DateTime.now().toUtc())
                          ? context.tr(
                              'Dates are reserved only after acceptance. Requests expire within 24 hours.',
                              'يتم الحجز بعد القبول فقط. تنتهي صلاحية الطلب خلال 24 ساعة.',
                            )
                          : context.tr(
                              'Refresh to check expiry.',
                              'حدّث للتحقق من انتهاء الصلاحية.',
                            ),
                    ),
                  if (s.stale)
                    TextButton(
                      onPressed: s.busy ? null : cubit.refresh,
                      child: Text(AppLocalizations.of(context)!.requestsRetry),
                    ),
                  if (canAct) ...[
                    const SizedBox(height: 16),
                    if (host) ...[
                      FilledButton(
                        onPressed: () =>
                            _confirm(context, HostDecision.accepted),
                        child: Text(_action(context, HostDecision.accepted)),
                      ),
                      const SizedBox(height: 10),
                      OutlinedButton(
                        onPressed: () =>
                            _confirm(context, HostDecision.declined),
                        child: Text(_action(context, HostDecision.declined)),
                      ),
                    ] else
                      OutlinedButton(
                        onPressed: () => _confirm(context, null),
                        child: Text(_action(context, null)),
                      ),
                  ],
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
