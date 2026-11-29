import 'package:intl/intl.dart';

final _currencyFormat = NumberFormat.currency(locale: 'pt_BR', symbol: 'R\$');
final _dateFormat = DateFormat('dd/MM/yyyy');
final _timeFormat = DateFormat('HH:mm');

String formatCurrencyCents(int cents) => _currencyFormat.format(cents / 100);

String formatActivityDate(DateTime date) => _dateFormat.format(date);

String formatActivityTime(DateTime date) => _timeFormat.format(date);
