import '../../core/helpers.dart';

String? requiredText(String? v) =>
    v == null || v.trim().isEmpty ? 'Required' : null;
String? moneyCheck(String? v) =>
    parseMoney(v ?? '') == null ? 'Use an amount like 3000 or 3000.50' : null;
