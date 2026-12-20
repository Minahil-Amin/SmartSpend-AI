import 'package:intl/intl.dart';
import 'constants.dart';

final _money = NumberFormat('#,##0.##');
final _date = DateFormat('d MMM yyyy');

/// 1250.5 -> "Rs. 1,250.5"
String formatMoney(double value) =>
    '${AppConstants.currency} ${_money.format(value)}';

/// DateTime -> "20 Dec 2026"
String formatDate(DateTime date) => _date.format(date);