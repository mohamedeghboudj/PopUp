import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../shared/marketplace.dart';
import 'request_rules.dart';

/// Compose route for selecting rental dates, describing the activity,
/// reviewing the itemised DZD quote, and submitting a request.
class RequestFormPage extends StatefulWidget {
  const RequestFormPage({required this.listing, super.key});

  final Listing listing;

  @override
  State<RequestFormPage> createState() => _RequestFormPageState();
}

class _RequestFormPageState extends State<RequestFormPage> {
  final _formKey = GlobalKey<FormState>();
  final _activityController = TextEditingController();
  DateTimeRange? _selectedRange;
  bool _submitting = false;

  DateTime get _today => toLocalDate(DateTime.now());

  @override
  void dispose() {
    _activityController.dispose();
    super.dispose();
  }

  Future<void> _pickDates(FormFieldState<DateTimeRange> field) async {
    final today = _today;
    final picked = await showDateRangePicker(
      context: context,
      firstDate: today,
      lastDate: DateTime(today.year + 1, today.month, today.day),
      initialDateRange: _selectedRange,
    );
    if (!mounted || picked == null) return;
    final normalized = DateTimeRange(
      start: toLocalDate(picked.start),
      end: toLocalDate(picked.end),
    );
    setState(() => _selectedRange = normalized);
    field.didChange(normalized);
  }

  void _submit() {
    if (_submitting) return;
    final form = _formKey.currentState;
    if (form == null || !form.validate()) return;
    final range = _selectedRange;
    if (range == null) return;
    final cubit = context.read<MarketplaceCubit>();
    if (cubit.state.any((r) => r.listing.id == widget.listing.id)) return;

    _submitting = true;
    cubit.request(
      widget.listing,
      start: toLocalDate(range.start),
      end: toLocalDate(range.end),
      activity: _activityController.text.trim(),
    );
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final range = _selectedRange;
    final validRange =
        range != null &&
        validateRentalDates(range.start, range.end, today: _today) == null;
    final quote = validRange
        ? quoteFor(widget.listing, range.start, range.end)
        : null;

    return Scaffold(
      appBar: AppBar(title: const Text('Request dates')),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            padding: const EdgeInsetsDirectional.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Card(
                  child: Padding(
                    padding: const EdgeInsetsDirectional.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.listing.name,
                          style: theme.textTheme.titleLarge,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${widget.listing.commune} · '
                          '${formatDzd(widget.listing.dailyDzd)} / day',
                          style: theme.textTheme.bodyLarge?.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                Text('Rental dates', style: theme.textTheme.titleMedium),
                const SizedBox(height: 8),
                FormField<DateTimeRange>(
                  initialValue: _selectedRange,
                  validator: (value) => validateRentalDates(
                    value?.start,
                    value?.end,
                    today: _today,
                  ),
                  builder: (field) => Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      InkWell(
                        key: const ValueKey('request-dates'),
                        onTap: () => _pickDates(field),
                        borderRadius: BorderRadius.circular(12),
                        child: InputDecorator(
                          decoration: InputDecoration(
                            border: const OutlineInputBorder(),
                            errorText: field.errorText,
                            prefixIcon: const Icon(Icons.calendar_today),
                            suffixIcon: const Icon(
                              Icons.edit_calendar_outlined,
                            ),
                          ),
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(minHeight: 24),
                            child: Align(
                              alignment: AlignmentDirectional.centerStart,
                              child: Text(
                                range == null
                                    ? 'Select start and end dates'
                                    : '${formatDateRange(range.start, range.end)}'
                                          ' (${rentalDays(range.start, range.end)} '
                                          '${rentalDays(range.start, range.end) == 1 ? 'day' : 'days'})',
                                style: theme.textTheme.bodyLarge?.copyWith(
                                  color: range == null
                                      ? colors.onSurfaceVariant
                                      : colors.onSurface,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                TextFormField(
                  key: const ValueKey('request-activity'),
                  controller: _activityController,
                  validator: validateActivity,
                  minLines: 3,
                  maxLines: 5,
                  style: theme.textTheme.bodyLarge,
                  decoration: const InputDecoration(
                    labelText: 'Planned activity',
                    hintText: 'Describe your planned activity (e.g. weekend candle pop-up)',
                    border: OutlineInputBorder(),
                    alignLabelWithHint: true,
                  ),
                ),
                const SizedBox(height: 20),
                Card(
                  child: Padding(
                    padding: const EdgeInsetsDirectional.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Quote summary',
                          style: theme.textTheme.titleMedium,
                        ),
                        const SizedBox(height: 12),
                        _QuoteRow(
                          label: 'Daily rate',
                          value: formatDzd(widget.listing.dailyDzd),
                        ),
                        if (quote != null) ...[
                          const SizedBox(height: 8),
                          _QuoteRow(
                            label: 'Rental days',
                            value:
                                '${quote.days} ${quote.days == 1 ? 'day' : 'days'}',
                          ),
                          const SizedBox(height: 8),
                          _QuoteRow(
                            label: 'Subtotal',
                            value: formatDzd(quote.subtotalDzd),
                          ),
                          const SizedBox(height: 8),
                          _QuoteRow(
                            label: 'Illustrative demo fee (10%)',
                            value: formatDzd(quote.feeDzd),
                          ),
                          const Divider(height: 24),
                          _QuoteRow(
                            label: 'Total',
                            value: formatDzd(quote.totalDzd),
                            emphasize: true,
                          ),
                        ] else ...[
                          const SizedBox(height: 8),
                          Text(
                            'Select dates to calculate your itemised DZD quote.',
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: colors.onSurfaceVariant,
                            ),
                          ),
                        ],
                        const SizedBox(height: 12),
                        Text(
                          'The host must accept before dates are reserved. '
                          'This demo collects no payment.',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                FilledButton(
                  key: const ValueKey('request-submit'),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(52),
                  ),
                  onPressed: _submit,
                  child: const Text('Send request'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _QuoteRow extends StatelessWidget {
  const _QuoteRow({
    required this.label,
    required this.value,
    this.emphasize = false,
  });

  final String label;
  final String value;
  final bool emphasize;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final style = emphasize
        ? theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600)
        : theme.textTheme.bodyLarge;
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Flexible(child: Text(label, style: style)),
        const SizedBox(width: 12),
        Text(value, style: style),
      ],
    );
  }
}
