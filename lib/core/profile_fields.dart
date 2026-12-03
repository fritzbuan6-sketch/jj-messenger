import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

/// Shared helpers for the profile fields (register, edit profile, view profile).
const List<String> kGenders = ['Male', 'Female', 'Other', 'Prefer not to say'];

/// Provinces of the Philippines (Metro Manila included).
const List<String> kProvinces = [
  'Abra', 'Agusan del Norte', 'Agusan del Sur', 'Aklan', 'Albay', 'Antique',
  'Apayao', 'Aurora', 'Basilan', 'Bataan', 'Batanes', 'Batangas', 'Benguet',
  'Biliran', 'Bohol', 'Bukidnon', 'Bulacan', 'Cagayan', 'Camarines Norte',
  'Camarines Sur', 'Camiguin', 'Capiz', 'Catanduanes', 'Cavite', 'Cebu',
  'Cotabato', 'Davao de Oro', 'Davao del Norte', 'Davao del Sur',
  'Davao Occidental', 'Davao Oriental', 'Dinagat Islands', 'Eastern Samar',
  'Guimaras', 'Ifugao', 'Ilocos Norte', 'Ilocos Sur', 'Iloilo', 'Isabela',
  'Kalinga', 'La Union', 'Laguna', 'Lanao del Norte', 'Lanao del Sur', 'Leyte',
  'Maguindanao del Norte', 'Maguindanao del Sur', 'Marinduque', 'Masbate',
  'Metro Manila', 'Misamis Occidental', 'Misamis Oriental',
  'Mountain Province', 'Negros Occidental', 'Negros Oriental',
  'Northern Samar', 'Nueva Ecija', 'Nueva Vizcaya', 'Occidental Mindoro',
  'Oriental Mindoro', 'Palawan', 'Pampanga', 'Pangasinan', 'Quezon', 'Quirino',
  'Rizal', 'Romblon', 'Samar', 'Sarangani', 'Siquijor', 'Sorsogon',
  'South Cotabato', 'Southern Leyte', 'Sultan Kudarat', 'Sulu',
  'Surigao del Norte', 'Surigao del Sur', 'Tarlac', 'Tawi-Tawi', 'Zambales',
  'Zamboanga del Norte', 'Zamboanga del Sur', 'Zamboanga Sibugay',
];

String? validateUsername(String? v, {bool required = true}) {
  final n = (v ?? '').trim().toLowerCase().replaceAll('@', '');
  if (n.isEmpty) return required ? 'Choose a username' : null;
  if (!RegExp(r'^[a-z0-9._]{3,20}$').hasMatch(n)) {
    return '3-20 letters, numbers, . or _';
  }
  return null;
}

String? validatePhone(String? v) {
  final n = (v ?? '').replaceAll(RegExp(r'[\s\-]'), '');
  if (n.isEmpty) return null; // optional
  return RegExp(r'^\+?\d{7,15}$').hasMatch(n) ? null : 'Enter a valid phone number';
}

DateTime? parseBirthday(String iso) => DateTime.tryParse(iso);

String birthdayLabel(String iso) {
  final d = parseBirthday(iso);
  return d == null ? '' : DateFormat('MMMM d, y').format(d);
}

int? ageFromBirthday(String iso) {
  final d = parseBirthday(iso);
  if (d == null) return null;
  final now = DateTime.now();
  var age = now.year - d.year;
  if (now.month < d.month || (now.month == d.month && now.day < d.day)) age--;
  return age;
}

/// Opens the date picker. Returns yyyy-MM-dd, or null if cancelled.
Future<String?> pickBirthday(BuildContext context, String current) async {
  final now = DateTime.now();
  final picked = await showDatePicker(
    context: context,
    initialDate: parseBirthday(current) ?? DateTime(now.year - 18, 1, 1),
    firstDate: DateTime(1920),
    lastDate: now,
    helpText: 'Select your birthday',
  );
  return picked == null ? null : DateFormat('yyyy-MM-dd').format(picked);
}
