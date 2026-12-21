import '../models/client_model.dart';

class ClientValidationException implements Exception {
  const ClientValidationException(this.message);
  final String message;

  @override
  String toString() => message;
}

class ClientService {
  static const int minClientNameLength = 2;
  static const int maxClientNameLength = 50;
  static const int minCompanyNameLength = 2;
  static const int maxCompanyNameLength = 80;
  static const double maxHourlyRate = 100000.0;

  static String? validateClientName(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) return 'Client name is required.';
    if (trimmed.length < minClientNameLength) {
      return 'Client name must be at least $minClientNameLength characters.';
    }
    if (trimmed.length > maxClientNameLength) {
      return 'Client name must be at most $maxClientNameLength characters.';
    }
    return null;
  }

  static String? validateCompanyName(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) return 'Company name is required.';
    if (trimmed.length < minCompanyNameLength) {
      return 'Company name must be at least $minCompanyNameLength characters.';
    }
    if (trimmed.length > maxCompanyNameLength) {
      return 'Company name must be at most $maxCompanyNameLength characters.';
    }
    return null;
  }

  static String? validateEmail(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) return 'Email address is required.';
    final regex = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
    if (!regex.hasMatch(trimmed)) return 'Enter a valid email address.';
    return null;
  }

  static String? validatePhone(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) return 'Phone number is required.';
    if (!RegExp(r'^[+\d\s().-]+$').hasMatch(trimmed)) {
      return 'Phone number contains invalid characters.';
    }
    final digitsOnly = trimmed.replaceAll(RegExp(r'\D'), '');
    if (digitsOnly.length < 7 || digitsOnly.length > 15) {
      return 'Phone number must contain 7 to 15 digits.';
    }
    return null;
  }

  static String? validateHourlyRate(String? value) {
    final trimmed = value?.trim().replaceAll(',', '') ?? '';
    if (trimmed.isEmpty) return 'Hourly rate is required.';
    final rate = double.tryParse(trimmed);
    if (rate == null || rate.isNaN || rate.isInfinite) {
      return 'Enter a valid numeric hourly rate.';
    }
    if (rate <= 0) return 'Hourly rate must be greater than zero.';
    if (rate > maxHourlyRate) {
      return 'Hourly rate cannot exceed ${maxHourlyRate.toStringAsFixed(0)}.';
    }
    return null;
  }

  static String? validateCategory(ClientCategory? value) {
    if (value == null) return 'Category selection is required.';
    return null;
  }

  static String normalizeEmail(String email) => email.trim().toLowerCase();

  static String normalizePhone(String phone) {
    final trimmed = phone.trim();
    final hasPlus = trimmed.startsWith('+');
    final digits = trimmed.replaceAll(RegExp(r'\D'), '');
    return hasPlus ? '+$digits' : digits;
  }

  static void validateClientModel(ClientModel client) {
    final errors = [
      validateClientName(client.clientName),
      validateCompanyName(client.companyName),
      validateEmail(client.email),
      validatePhone(client.phone),
      if (client.hourlyRate <= 0 || client.hourlyRate > maxHourlyRate)
        'Hourly rate must be between 0.01 and ${maxHourlyRate.toStringAsFixed(0)}.',
    ].whereType<String>().toList();

    if (errors.isNotEmpty) {
      throw ClientValidationException(errors.first);
    }
  }

  static void checkForDuplicates({
    required List<ClientModel> existingClients,
    required String email,
    required String phone,
    String? excludeClientId,
  }) {
    final normEmail = normalizeEmail(email);
    final normPhone = normalizePhone(phone);

    for (final existing in existingClients) {
      if (excludeClientId != null && existing.id == excludeClientId) continue;
      if (normalizeEmail(existing.email) == normEmail) {
        throw const ClientValidationException(
          'A client with this email address already exists.',
        );
      }
      if (normalizePhone(existing.phone) == normPhone) {
        throw const ClientValidationException(
          'A client with this phone number already exists.',
        );
      }
    }
  }
}

