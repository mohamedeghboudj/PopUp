import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../shared/marketplace.dart';
import 'request_rules.dart';

const _paper = Color(0xFFFAFAF7);
const _ink = Color(0xFF172D28);
const _muted = Color(0xFF5C6D66);
const _teal = Color(0xFF106B56);
const _softTeal = Color(0xFFE7F1EB);
const _line = Color(0xFFDCE3DC);
const _outline = Color(0xFF7A8982);

/// Compose route for selecting rental dates, describing the activity,
/// reviewing the itemised DZD quote, and submitting a request.
class RequestFormPage extends StatefulWidget {
  const RequestFormPage({required this.listing, this.now, super.key});

  final Listing listing;
  final DateTime Function()? now;

  @override
  State<RequestFormPage> createState() => _RequestFormPageState();
}

class _RequestFormPageState extends State<RequestFormPage> {
  final _formKey = GlobalKey<FormState>();
  final _activityController = TextEditingController();
  DateTimeRange? _selectedRange;
  AutovalidateMode _autovalidateMode = AutovalidateMode.disabled;
  bool _submitting = false;
  String? _submitError;

  DateTime get _today => toLocalDate((widget.now ?? DateTime.now)());

  bool get _isEquipment => widget.listing.id == 'projector';

  @override
  void dispose() {
    _activityController.dispose();
    super.dispose();
  }

  Future<void> _pickDates(FormFieldState<DateTimeRange> field) async {
    final firstDate = _today;
    final lastDate = DateTime(
      firstDate.year + 1,
      firstDate.month,
      firstDate.day,
    );
    final picked = await showDateRangePicker(
      context: context,
      firstDate: firstDate,
      lastDate: lastDate,
      currentDate: firstDate,
      initialDateRange: validInitialDateRange(
        _selectedRange,
        firstDate: firstDate,
        lastDate: lastDate,
      ),
    );
    if (!mounted || picked == null) return;
    final normalized = DateTimeRange(
      start: toLocalDate(picked.start),
      end: toLocalDate(picked.end),
    );
    setState(() => _selectedRange = normalized);
    field.didChange(normalized);
  }

  Future<void> _submit() async {
    if (_submitting) return;
    final form = _formKey.currentState;
    if (form == null) return;
    if (!form.validate()) {
      if (_autovalidateMode != AutovalidateMode.onUserInteraction) {
        setState(() => _autovalidateMode = AutovalidateMode.onUserInteraction);
      }
      return;
    }
    final range = _selectedRange;
    if (range == null) return;
    final cubit = context.read<MarketplaceCubit>();
    if (cubit.state.requests.any((r) => r.listing.id == widget.listing.id)) {
      setState(() {
        _submitError = _failureMessage(RentalFailure.duplicate);
      });
      return;
    }

    setState(() {
      _submitting = true;
      _submitError = null;
    });

    final result = await cubit.request(
      widget.listing,
      start: toLocalDate(range.start),
      end: toLocalDate(range.end),
      activity: _activityController.text.trim(),
    );
    if (!mounted) return;
    if (result.succeeded) {
      Navigator.of(context).pop();
    } else {
      setState(() {
        _submitting = false;
        _submitError = _failureMessage(result.failure!);
      });
    }
  }

  String _failureMessage(RentalFailure failure) => switch (failure) {
    RentalFailure.duplicate =>
      'A request for this listing is already recorded.',
    RentalFailure.invalid => 'Check your rental dates and activity details.',
    RentalFailure.conflict => 'This request can no longer be updated.',
    RentalFailure.storage =>
      'Could not save your request locally. Please try again.',
  };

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

    return PopScope(
      canPop: !_submitting,
      child: Scaffold(
        backgroundColor: _paper,
        appBar: AppBar(
          backgroundColor: _paper,
          surfaceTintColor: Colors.transparent,
          leadingWidth: 72,
          leading: Center(
            child: SizedBox(
              width: 48,
              height: 48,
              child: Material(
                color: Colors.white,
                shape: const CircleBorder(),
                child: IconButton(
                  icon: const Icon(Icons.arrow_back, color: _ink),
                  onPressed: _submitting
                      ? null
                      : () => Navigator.of(context).maybePop(),
                  tooltip: 'Back',
                ),
              ),
            ),
          ),
          title: Text(
            'Your request',
            style: theme.textTheme.titleLarge?.copyWith(
              color: _ink,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        body: SafeArea(
          child: Form(
            key: _formKey,
            autovalidateMode: _autovalidateMode,
            child: Column(
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsetsDirectional.fromSTEB(
                      24,
                      16,
                      24,
                      32,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Container(
                          padding: const EdgeInsetsDirectional.all(12),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: _line),
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              Container(
                                width: 72,
                                height: 72,
                                decoration: BoxDecoration(
                                  color: _softTeal,
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                child: Icon(
                                  _isEquipment
                                      ? Icons.videocam_outlined
                                      : Icons.storefront_outlined,
                                  size: 32,
                                  color: _teal,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      widget.listing.name,
                                      style: theme.textTheme.titleMedium
                                          ?.copyWith(
                                            color: _ink,
                                            fontWeight: FontWeight.w500,
                                          ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      '${widget.listing.commune}, Algiers',
                                      style: theme.textTheme.bodyMedium
                                          ?.copyWith(color: _muted),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      '${formatDzd(widget.listing.dailyDzd)} / day',
                                      style: theme.textTheme.bodyMedium
                                          ?.copyWith(
                                            color: _teal,
                                            fontWeight: FontWeight.w600,
                                          ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),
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
                                onTap: _submitting
                                    ? null
                                    : () => _pickDates(field),
                                borderRadius: BorderRadius.circular(12),
                                child: ConstrainedBox(
                                  constraints: const BoxConstraints(
                                    minHeight: 56,
                                  ),
                                  child: Padding(
                                    padding:
                                        const EdgeInsetsDirectional.symmetric(
                                          vertical: 8,
                                        ),
                                    child: Row(
                                      children: [
                                        const Icon(
                                          Icons.today,
                                          color: _ink,
                                          size: 24,
                                        ),
                                        const SizedBox(width: 12),
                                        Expanded(
                                          child: Text(
                                            range == null
                                                ? 'Choose rental dates'
                                                : '${formatDateRange(range.start, range.end)}'
                                                      ' / ${rentalDays(range.start, range.end)} '
                                                      '${rentalDays(range.start, range.end) == 1 ? 'day' : 'days'}',
                                            style: theme.textTheme.bodyLarge
                                                ?.copyWith(
                                                  color: range == null
                                                      ? _muted
                                                      : _ink,
                                                ),
                                          ),
                                        ),
                                        const Icon(
                                          Icons.chevron_right,
                                          color: _muted,
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                              if (field.hasError) ...[
                                const SizedBox(height: 4),
                                Text(
                                  field.errorText!,
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: colors.error,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'Your activity',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: _ink,
                          ),
                        ),
                        const SizedBox(height: 8),
                        TextFormField(
                          key: const ValueKey('request-activity'),
                          controller: _activityController,
                          enabled: !_submitting,
                          validator: validateActivity,
                          minLines: 2,
                          maxLines: 4,
                          style: theme.textTheme.bodyLarge?.copyWith(
                            color: _ink,
                          ),
                          decoration: InputDecoration(
                            hintText: _isEquipment
                                ? 'Product presentation'
                                : 'Handmade candle pop-up',
                            hintStyle: theme.textTheme.bodyLarge?.copyWith(
                              color: _muted,
                            ),
                            filled: true,
                            fillColor: Colors.white,
                            contentPadding: const EdgeInsetsDirectional.all(16),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: const BorderSide(color: _outline),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: const BorderSide(color: _outline),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: const BorderSide(
                                color: _teal,
                                width: 1.5,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        Container(
                          padding: const EdgeInsetsDirectional.all(16),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: _line),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (quote != null) ...[
                                _QuoteRow(
                                  label:
                                      '${quote.days} ${quote.days == 1 ? 'day' : 'days'} × '
                                      '${formatDzd(widget.listing.dailyDzd)}',
                                  value: formatDzd(quote.subtotalDzd),
                                ),
                                const SizedBox(height: 12),
                                _QuoteRow(
                                  label: 'Service fee (10%)',
                                  value: formatDzd(quote.feeDzd),
                                ),
                                const Padding(
                                  padding: EdgeInsetsDirectional.symmetric(
                                    vertical: 12,
                                  ),
                                  child: Divider(height: 1, color: _line),
                                ),
                                _QuoteRow(
                                  label: 'Estimated total',
                                  value: formatDzd(quote.totalDzd),
                                  emphasize: true,
                                ),
                              ] else ...[
                                _QuoteRow(
                                  label: 'Daily rate',
                                  value: formatDzd(widget.listing.dailyDzd),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  'Select dates to see your itemised DZD quote.',
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    color: _muted,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),
                        Container(
                          padding: const EdgeInsetsDirectional.all(16),
                          decoration: BoxDecoration(
                            color: _softTeal,
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Icon(
                                Icons.info_outline,
                                size: 20,
                                color: _teal,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  'Demo request. No payment is collected. '
                                  'The host must accept before dates are reserved.',
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    color: _ink,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsetsDirectional.fromSTEB(24, 16, 24, 16),
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    border: Border(top: BorderSide(color: _line)),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (_submitError != null) ...[
                        Text(
                          _submitError!,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: colors.error,
                          ),
                        ),
                        const SizedBox(height: 8),
                      ],
                      FilledButton(
                        key: const ValueKey('request-submit'),
                        style: FilledButton.styleFrom(
                          backgroundColor: _teal,
                          minimumSize: const Size.fromHeight(52),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        onPressed: _submitting ? null : _submit,
                        child: _submitting
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.5,
                                  color: Colors.white,
                                ),
                              )
                            : const Text(
                                'Send request',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                      ),
                    ],
                  ),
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
    final labelStyle = emphasize
        ? theme.textTheme.bodyLarge?.copyWith(
            color: _ink,
            fontWeight: FontWeight.w500,
          )
        : theme.textTheme.bodyMedium?.copyWith(color: _muted);
    final valueStyle = emphasize
        ? theme.textTheme.titleMedium?.copyWith(
            color: _teal,
            fontWeight: FontWeight.w600,
          )
        : theme.textTheme.bodyMedium?.copyWith(color: _ink);

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Flexible(child: Text(label, style: labelStyle)),
        const SizedBox(width: 12),
        Text(value, style: valueStyle),
      ],
    );
  }
}
