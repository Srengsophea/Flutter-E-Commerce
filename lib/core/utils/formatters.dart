import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../theme/app_theme.dart';

class Formatters {
  Formatters._();

  static const double usdToKhrRate = 4100.0;

  static final NumberFormat _usdFormat = NumberFormat.currency(
    locale: 'en_US',
    symbol: '\$',
    decimalDigits: 2,
  );

  static final NumberFormat _usdCompact = NumberFormat.currency(
    locale: 'en_US',
    symbol: '\$',
    decimalDigits: 0,
  );

  static final NumberFormat _khrFormat = NumberFormat('#,##0', 'en_US');

  static double toDouble(dynamic value) {
    if (value == null) return 0.0;
    if (value is num) return value.toDouble();
    if (value is String) {
      return double.tryParse(value.trim()) ?? 0.0;
    }
    return 0.0;
  }

  static int toInt(dynamic value, {int fallback = 0}) {
    if (value == null) return fallback;
    if (value is int) return value;
    if (value is num) return value.toInt();
    if (value is String) {
      return int.tryParse(value.trim()) ??
          double.tryParse(value.trim())?.toInt() ??
          fallback;
    }
    return fallback;
  }

  static String price(dynamic value) => _usdFormat.format(toDouble(value));

  static String priceWhole(dynamic value) {
    final amount = toDouble(value);
    if (amount == amount.roundToDouble()) {
      return _usdCompact.format(amount);
    }
    return _usdFormat.format(amount);
  }

  static String khrPrice(dynamic usdValue) {
    final khr = (toDouble(usdValue) * usdToKhrRate).round();
    return '${_khrFormat.format(khr)} ៛';
  }

  static String date(String? iso) {
    if (iso == null || iso.isEmpty) return '—';
    final dt = DateTime.tryParse(iso)?.toLocal();
    if (dt == null) return iso;
    return DateFormat('MMM d, y').format(dt);
  }

  static String dateTime(String? iso) {
    if (iso == null || iso.isEmpty) return '—';
    final dt = DateTime.tryParse(iso)?.toLocal();
    if (dt == null) return iso;
    return DateFormat('MMM d, y · h:mm a').format(dt);
  }

  static String statusLabel(String? raw) {
    if (raw == null || raw.isEmpty) return '';
    return raw
        .replaceAll('_', ' ')
        .split(' ')
        .map((w) => w.isEmpty ? '' : '${w[0].toUpperCase()}${w.substring(1)}')
        .join(' ');
  }

  static Color statusForeground(String? status) {
    switch (status?.toLowerCase()) {
      case 'delivered':
      case 'paid':
      case 'approved':
        return const Color(0xFF047857);
      case 'confirmed':
      case 'processing':
      case 'packed':
      case 'shipped':
      case 'out_for_delivery':
        return AppColors.brand600;
      case 'pending':
        return const Color(0xFFB45309);
      case 'cancelled':
      case 'failed':
      case 'refunded':
      case 'rejected':
        return const Color(0xFFB91C1C);
      default:
        return AppColors.inkSecondary;
    }
  }

  static Color statusBackground(String? status) {
    switch (status?.toLowerCase()) {
      case 'delivered':
      case 'paid':
      case 'approved':
        return AppColors.emeraldSoft;
      case 'confirmed':
      case 'processing':
      case 'packed':
      case 'shipped':
      case 'out_for_delivery':
        return AppColors.brand50;
      case 'pending':
        return AppColors.amberSoft;
      case 'cancelled':
      case 'failed':
      case 'refunded':
      case 'rejected':
        return AppColors.dangerSoft;
      default:
        return AppColors.surfaceMuted;
    }
  }

  static int parseCapacityToGb(String? raw) {
    if (raw == null || raw.isEmpty) return 0;
    final match = RegExp(
      r'(\d+(?:\.\d+)?)\s*(TB|GB)',
      caseSensitive: false,
    ).firstMatch(raw);
    if (match == null) return 0;
    final val = double.tryParse(match.group(1) ?? '') ?? 0;
    final unit = (match.group(2) ?? '').toUpperCase();
    return unit == 'TB' ? (val * 1024).round() : val.round();
  }

  static Color? parseHexColor(String? hex) {
    if (hex == null || hex.trim().isEmpty) return null;
    var cleaned = hex.trim().replaceFirst('#', '');
    if (cleaned.length == 3) {
      cleaned = cleaned.split('').map((c) => '$c$c').join();
    }
    if (cleaned.length == 6) {
      cleaned = 'FF$cleaned';
    }
    final value = int.tryParse(cleaned, radix: 16);
    if (value == null) return null;
    return Color(value);
  }
}
