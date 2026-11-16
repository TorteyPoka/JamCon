import 'package:flutter/material.dart';

String two(int n) => n.toString().padLeft(2, '0');

String formatDate(DateTime d) => '${d.year}-${two(d.month)}-${two(d.day)}';

const weekdayShort = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

void showSnack(BuildContext context, String message) {
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
}
