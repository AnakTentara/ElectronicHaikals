import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

abstract final class AppFormatters {
  static final NumberFormat _idr = NumberFormat.currency(
    locale: 'id_ID',
    symbol: 'Rp ',
    decimalDigits: 0,
  );

  static String rupiah(num amount) => _idr.format(amount);

  static int parseRupiah(String raw) {
    final digitsOnly = raw.replaceAll(RegExp(r'[^0-9]'), '');
    if (digitsOnly.isEmpty) return 0;
    return int.tryParse(digitsOnly) ?? 0;
  }

  static String relativeTimeLabel(String iso) {
    final dt = DateTime.tryParse(iso)?.toLocal();
    if (dt == null) return '';
    final diff = DateTime.now().difference(dt);
    if (diff.isNegative) {
      final abs = diff.abs();
      if (abs.inMinutes < 60) return '${abs.inMinutes}m lagi';
      if (abs.inHours < 24) return '${abs.inHours}j lagi';
      return '${abs.inDays}h lagi';
    }
    if (diff.inMinutes < 1) return 'Baru saja';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m lalu';
    if (diff.inHours < 24) return '${diff.inHours}j lalu';
    if (diff.inDays < 7) return '${diff.inDays}h lalu';
    return indonesianDate(dt);
  }

  static String compactNumber(int value) {
    if (value >= 1000000) {
      return '${(value / 1000000).toStringAsFixed(1)}M';
    }
    if (value >= 1000) {
      return '${(value / 1000).toStringAsFixed(1)}K';
    }
    return NumberFormat('#,##0', 'id_ID').format(value);
  }

  static String durationFromMs(int ms) {
    final totalMinutes = ms ~/ 60000;
    final hours = totalMinutes ~/ 60;
    final mins = totalMinutes % 60;
    if (hours > 0) return '${hours}j ${mins}m';
    if (mins > 0) return '${mins}m';
    final secs = (ms ~/ 1000) % 60;
    return '${secs}d';
  }

  static String durationFromSeconds(int seconds) {
    final hours = seconds ~/ 3600;
    final mins = (seconds % 3600) ~/ 60;
    final secs = seconds % 60;
    if (hours > 0) return '${hours}j ${mins}m';
    if (mins > 0) return '${mins}m ${secs}d';
    return '${secs}d';
  }

  static String greetingForHour(int hour) {
    if (hour >= 4 && hour < 11) return 'Selamat Pagi, Haikal!';
    if (hour >= 11 && hour < 15) return 'Selamat Siang, Haikal!';
    if (hour >= 15 && hour < 18) return 'Selamat Sore, Haikal!';
    return 'Selamat Malam, Haikal!';
  }

  static String indonesianDate(DateTime dt) {
    const days = ['Senin', 'Selasa', 'Rabu', 'Kamis', 'Jumat', 'Sabtu', 'Minggu'];
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun',
      'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des',
    ];
    return '${days[dt.weekday - 1]}, ${dt.day} ${months[dt.month - 1]} ${dt.year}';
  }

  static String formatThousands(int value) {
    return NumberFormat('#,##0', 'id_ID').format(value);
  }

  static String cleanHtml(String raw) {
    if (raw.isEmpty) return '';
    var text = raw
        .replaceAll(RegExp(r'<br\s*/?>', caseSensitive: false), ' ')
        .replaceAll(RegExp(r'</(p|div|li|h[1-6])>', caseSensitive: false), ' ')
        .replaceAll(RegExp(r'<[^>]*>'), '');

    const named = <String, String>{
      '&nbsp;': ' ',
      '&amp;': '&',
      '&lt;': '<',
      '&gt;': '>',
      '&quot;': '"',
      '&#39;': "'",
      '&apos;': "'",
      '&lsquo;': "'",
      '&rsquo;': "'",
      '&ldquo;': '"',
      '&rdquo;': '"',
      '&ndash;': '–',
      '&mdash;': '—',
      '&hellip;': '…',
    };
    named.forEach((k, v) {
      text = text.replaceAll(k, v);
    });

    text = text.replaceAllMapped(RegExp(r'&#(\d+);'), (m) {
      final code = int.tryParse(m.group(1) ?? '');
      return code != null && code > 0 ? String.fromCharCode(code) : '';
    });
    text = text.replaceAllMapped(RegExp(r'&#x([0-9a-fA-F]+);'), (m) {
      final code = int.tryParse(m.group(1) ?? '', radix: 16);
      return code != null && code > 0 ? String.fromCharCode(code) : '';
    });

    return text.replaceAll(RegExp(r'\s+'), ' ').trim();
  }
}

/// Formatter input angka Rupiah dengan pemisah ribuan titik otomatis (`50.000`).
class ThousandsSeparatorInputFormatter extends TextInputFormatter {
  const ThousandsSeparatorInputFormatter();

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final digits = newValue.text.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.isEmpty) {
      return const TextEditingValue(text: '');
    }
    final parsed = int.tryParse(digits);
    if (parsed == null) return oldValue;
    final formatted = NumberFormat('#,##0', 'id_ID').format(parsed);
    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }
}
