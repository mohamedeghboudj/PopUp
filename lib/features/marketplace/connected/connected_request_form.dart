import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:http/http.dart' as http;

import '../../../core/config/demo_config.dart';
import '../../../core/connected/rental_api.dart';
import '../../../shared/marketplace.dart';
import '../../explore/data/http_catalog_repository.dart';
import '../../requests/request_rules.dart';
import 'booking_copy.dart';
import 'booking_cubit.dart';
import 'booking_inbox.dart';
import 'booking_widgets.dart';

class ConnectedRequestForm extends StatefulWidget {
  const ConnectedRequestForm({required this.listing, super.key});
  final Listing listing;
  @override
  State<ConnectedRequestForm> createState() => _FormState();
}

class _FormState extends State<ConnectedRequestForm> {
  final _form = GlobalKey<FormState>();
  final _activity = TextEditingController();
  late Listing _listing = widget.listing;
  DateTimeRange? _dates;
  BookingDraft? _retry;
  bool _checking = false;
  String? _warning;
  @override
  void dispose() {
    _activity.dispose();
    super.dispose();
  }

  DateTime get _first {
    final now = DateTime.now().toUtc().add(const Duration(hours: 1));
    return DateTime(now.year, now.month, now.day + (now.hour >= 9 ? 1 : 0));
  }

  Future<void> _pick(FormFieldState<DateTimeRange> field) async {
    final first = _first;
    final last = DateTime(first.year + 1, first.month, first.day);
    final dates = await showDateRangePicker(
      context: context,
      useRootNavigator: false,
      firstDate: first,
      lastDate: last,
      initialDateRange: validInitialDateRange(
        _dates,
        firstDate: first,
        lastDate: last,
      ),
    );
    if (!mounted || dates == null) return;
    field.didChange(dates);
    setState(() {
      _dates = dates;
      _warning = null;
    });
    field.validate();
  }

  Future<void> _reprice() async {
    setState(() => _checking = true);
    final client = http.Client();
    try {
      final rows = await HttpCatalogRepository(
        client,
        Uri.parse(catalogApiBaseUrl),
      ).fetch();
      if (!mounted) return;
      _listing = rows.firstWhere((row) => row.id == _listing.id);
      _warning = 'price_changed';
    } catch (_) {
      _warning = 'refresh_price';
    } finally {
      client.close();
      if (mounted) setState(() => _checking = false);
    }
  }

  Future<void> _send() async {
    final cubit = context.read<BookingCubit>();
    if (cubit.state.busy || _checking) return;
    if (_warning == 'refresh_price') {
      await _reprice();
      return;
    }
    if (_retry == null && !_form.currentState!.validate()) return;
    final draft =
        _retry ??
        BookingDraft.create(
          listingId: _listing.id,
          startDay: formatIsoDate(_dates!.start),
          endDay: formatIsoDate(_dates!.end),
          activity: _activity.text,
          dailyDzd: _listing.dailyDzd,
        );
    await cubit.submit(draft);
    if (!mounted) return;
    final state = cubit.state;
    if (state.find(draft.id) != null) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(
          builder: (_) => BlocProvider.value(
            value: cubit,
            child: BookingDetails(id: draft.id, sent: true),
          ),
        ),
      );
      return;
    }
    setState(() {
      _retry = state.pending.where((d) => d.id == draft.id).firstOrNull;
      _warning = state.errorCode;
    });
    if (state.errorCode == 'price_changed') await _reprice();
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<BookingCubit>().state;
    final locked = state.busy || _checking;
    final dates = _dates;
    final quote = dates == null
        ? null
        : quoteFor(_listing, dates.start, dates.end);
    return PopScope(
      canPop: !locked,
      child: Scaffold(
        appBar: AppBar(title: Text(context.tr('Your request', 'طلبك'))),
        body: SafeArea(
          child: Form(
            key: _form,
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(24, 12, 24, 30),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  ListingSummary(_listing),
                  const SizedBox(height: 18),
                  FormField<DateTimeRange>(
                    validator: (v) {
                      if (v == null ||
                          validateRentalDates(v.start, v.end, today: _first) !=
                              null ||
                          rentalDays(v.start, v.end) > 14) {
                        return context.tr(
                          'Choose 1 to 14 days starting before 09:00 in Algiers.',
                          'اختر من يوم إلى 14 يوما قبل التاسعة صباحا بتوقيت الجزائر.',
                        );
                      }
                      return null;
                    },
                    builder: (field) => Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: const Icon(Icons.calendar_today_outlined),
                          trailing: const Icon(Icons.chevron_right),
                          title: Text(
                            dates == null
                                ? context.tr('Choose dates', 'اختر التواريخ')
                                : formatDateRange(dates.start, dates.end),
                          ),
                          onTap: locked || _retry != null
                              ? null
                              : () => _pick(field),
                        ),
                        if (field.hasError)
                          Text(
                            field.errorText!,
                            style: TextStyle(
                              color: Theme.of(context).colorScheme.error,
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _activity,
                    readOnly: locked || _retry != null,
                    maxLength: 280,
                    minLines: 2,
                    maxLines: 5,
                    decoration: InputDecoration(
                      labelText: context.tr(
                        'Planned activity',
                        'النشاط المخطط',
                      ),
                      hintText: context.tr(
                        'What will you do?',
                        'ما الذي ستفعله؟',
                      ),
                      border: const OutlineInputBorder(),
                      errorMaxLines: 3,
                    ),
                    validator: (text) =>
                        validateActivity(text) != null ||
                            text!.trim().runes.length > 280
                        ? context.tr(
                            'Describe your activity in 1–280 characters.',
                            'صف نشاطك في 1 إلى 280 حرفا.',
                          )
                        : null,
                  ),
                  const SizedBox(height: 12),
                  if (quote != null)
                    PriceBreakdown(
                      days: quote.days,
                      rate: _listing.dailyDzd,
                      fee: quote.feeDzd,
                      total: quote.totalDzd,
                    ),
                  const SizedBox(height: 16),
                  Text(
                    context.tr(
                      'Requests expire after 24 hours or at 09:00 on the first day, whichever comes first. No payment is taken.',
                      'تنتهي صلاحية الطلب بعد 24 ساعة أو في التاسعة صباحا من اليوم الأول، أيهما أقرب. لا يتم الدفع.',
                    ),
                  ),
                  if (_warning != null) ...[
                    const SizedBox(height: 14),
                    BookingHint(context.failure(_warning), warning: true),
                  ],
                  if (_retry != null)
                    Text(
                      context.tr(
                        'Your draft is saved in My Requests. Retry sends the same request.',
                        'تم حفظ المسودة في طلباتي. أعد المحاولة بنفس الطلب.',
                      ),
                    ),
                  const SizedBox(height: 20),
                  FilledButton(
                    onPressed: locked ? null : _send,
                    child: Text(
                      locked
                          ? context.tr('Please wait…', 'انتظر…')
                          : _retry != null || _warning == 'refresh_price'
                          ? context.tr('Retry', 'إعادة المحاولة')
                          : _warning == 'price_changed'
                          ? context.tr(
                              'Confirm new total',
                              'تأكيد المجموع الجديد',
                            )
                          : context.tr('Send request', 'إرسال الطلب'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
