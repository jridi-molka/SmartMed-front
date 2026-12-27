import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

String hhmm(String t) => t.substring(0, 5);

TimeOfDay parseTime(String t) {
  final p = t.split(':');
  return TimeOfDay(hour: int.parse(p[0]), minute: int.parse(p[1]));
}

String apiDate(DateTime day) => DateFormat('yyyy-MM-dd').format(day);

List<DateTime> statsPeriod(DateTime end, int days) => List.generate(
  days,
  (i) => DateTime(end.year, end.month, end.day - days + 1 + i),
);
