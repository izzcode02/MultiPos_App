String? validateRequired(String? value, {String message = 'This field is required'}) {
  if (value == null || value.trim().isEmpty) return message;
  return null;
}

String? validatePrice(String? value) {
  final parsed = double.tryParse(value?.trim() ?? '');
  if (parsed == null || parsed <= 0) return 'Enter a price greater than zero';
  return null;
}

String? validatePercent(String? value) {
  final parsed = double.tryParse(value?.trim() ?? '');
  if (parsed == null || parsed < 0 || parsed > 100) {
    return 'Enter a value between 0 and 100';
  }
  return null;
}

String? validateEmail(String? value) {
  final text = value?.trim() ?? '';
  if (text.isEmpty) return null;
  final pattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
  return pattern.hasMatch(text) ? null : 'Enter a valid email address';
}

String? validatePhone(String? value) {
  final text = value?.trim() ?? '';
  if (text.isEmpty) return null;
  final digits = text.replaceAll(RegExp(r'\D'), '');
  return digits.length >= 7 ? null : 'Enter a valid phone number';
}
