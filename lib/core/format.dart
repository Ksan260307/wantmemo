import 'package:intl/intl.dart';

final NumberFormat _yen = NumberFormat('#,##0');
final DateFormat _date = DateFormat('yyyy/MM/dd');
final DateFormat _shortDate = DateFormat('MM/dd');
final DateFormat _dateTime = DateFormat('yyyy/MM/dd HH:mm');

String formatYen(int value) => '¥${_yen.format(value)}';

String formatDate(DateTime value) => _date.format(value);

String formatShortDate(DateTime value) => _shortDate.format(value);

String formatDateTime(DateTime value) => _dateTime.format(value);

/// 冷却期間の時間数を「7日」「24時間」のような表記に落とす。
String formatCoolingHours(int hours) {
  if (hours % 24 == 0) return '${hours ~/ 24}日';
  return '$hours時間';
}
