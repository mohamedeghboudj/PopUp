import 'package:flutter/material.dart';

import '../../../core/connected/rental_api.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../requests/request_rules.dart';

extension BookingCopy on BuildContext {
  String tr(String en, String ar) =>
      Localizations.localeOf(this).languageCode == 'ar' ? ar : en;
  String money(int amount) =>
      '${MaterialLocalizations.of(this).formatDecimal(amount)} ${tr("DZD", "دج")}';
  String dates(BookingDraft draft) {
    final start = parseIsoDate(draft.startDay)!;
    final end = parseIsoDate(draft.endDay)!;
    final l = AppLocalizations.of(this)!;
    return l.requestSummary(
      start == end ? l.requestDate(start) : l.requestDates(start, end),
      l.requestDuration(rentalDays(start, end)),
    );
  }

  String status(BookingStatus value) {
    final l = AppLocalizations.of(this)!;
    return switch (value) {
      BookingStatus.accepted => l.statusAccepted,
      BookingStatus.pending => l.statusPending,
      BookingStatus.declined => l.statusDeclined,
      BookingStatus.cancelled => tr('Cancelled', 'ملغى'),
      BookingStatus.expired => tr('Expired', 'منتهي الصلاحية'),
    };
  }

  String failure(String? code) => switch (code) {
    'price_changed' => tr(
      'The price changed. Review the updated total before sending again.',
      'تغيّر السعر. راجع المجموع الجديد قبل إعادة الإرسال.',
    ),
    'dates_unavailable' => tr(
      'These dates are taken. Choose another range.',
      'هذه التواريخ محجوزة. اختر فترة أخرى.',
    ),
    'invalid' => tr(
      'Check your dates and activity. Rentals start at 09:00 in Algiers.',
      'تحقق من التواريخ والنشاط. يبدأ الإيجار الساعة 09:00 بتوقيت الجزائر.',
    ),
    'expired' => tr(
      'This request expired. Choose new dates.',
      'انتهت صلاحية الطلب. اختر تواريخ جديدة.',
    ),
    'unauthorized' || 'forbidden' => tr(
      'Access denied. Sign out and check your account.',
      'تعذر الوصول. سجّل الخروج وتحقق من حسابك.',
    ),
    'cache' => tr(
      'Local history could not be updated. Refresh when connected.',
      'تعذر تحديث السجل المحلي. حدّث عند الاتصال.',
    ),
    'storage' => tr(
      'Could not save your draft. Nothing was sent. Check device storage.',
      'تعذر حفظ المسودة. لم تُرسل. تحقق من مساحة التخزين.',
    ),
    'conflict' || 'id_conflict' => tr(
      'This request has changed. Check its latest status.',
      'تغيّر هذا الطلب. تحقق من حالته الأخيرة.',
    ),
    _ => tr(
      'Could not confirm the latest status. Check your connection and retry.',
      'تعذر تأكيد آخر حالة. تحقق من الاتصال وحاول مجددا.',
    ),
  };
}

bool rentalStarted(BookingDraft draft) => !DateTime.now().toUtc().isBefore(
  DateTime.parse('${draft.startDay}T08:00:00Z'),
);
