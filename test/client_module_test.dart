import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gigledger/models/client_model.dart';
import 'package:gigledger/services/client_service.dart';

void main() {
  group('ClientModel serialization', () {
    test('fromMap and toMap preserve all assignment fields', () {
      final created = DateTime(2026, 12, 1, 10, 30);
      final updated = DateTime(2026, 12, 5, 14, 0);
      final map = {
        'clientName': 'Alice Johnson',
        'companyName': 'Acme Digital LLC',
        'email': 'alice@acmedigital.com',
        'phone': '+1 555 234 5678',
        'hourlyRate': 95.5,
        'category': 'Agency',
        'isActive': true,
        'createdAt': Timestamp.fromDate(created),
        'updatedAt': Timestamp.fromDate(updated),
      };

      final client = ClientModel.fromMap('c_1', map);
      expect(client.id, 'c_1');
      expect(client.clientName, 'Alice Johnson');
      expect(client.companyName, 'Acme Digital LLC');
      expect(client.email, 'alice@acmedigital.com');
      expect(client.phone, '+1 555 234 5678');
      expect(client.hourlyRate, 95.5);
      expect(client.category, ClientCategory.agency);
      expect(client.isActive, isTrue);
      expect(client.createdAt, created);
      expect(client.updatedAt, updated);

      final out = client.toMap();
      expect(out['clientName'], 'Alice Johnson');
      expect(out['companyName'], 'Acme Digital LLC');
      expect(out['hourlyRate'], 95.5);
      expect(out['category'], 'Agency');
      expect(out['isActive'], isTrue);
    });
  });

  group('ClientService validations', () {
    test('clientName requires 2-50 characters', () {
      expect(ClientService.validateClientName(''), isNotNull);
      expect(ClientService.validateClientName('A'), isNotNull);
      expect(ClientService.validateClientName('A' * 51), isNotNull);
      expect(ClientService.validateClientName('Al'), isNull);
      expect(ClientService.validateClientName('Alice Johnson'), isNull);
    });

    test('companyName requires 2-80 characters', () {
      expect(ClientService.validateCompanyName(''), isNotNull);
      expect(ClientService.validateCompanyName('X'), isNotNull);
      expect(ClientService.validateCompanyName('X' * 81), isNotNull);
      expect(ClientService.validateCompanyName('Acme Studio'), isNull);
    });

    test('email validates format', () {
      expect(ClientService.validateEmail(''), isNotNull);
      expect(ClientService.validateEmail('not-an-email'), isNotNull);
      expect(ClientService.validateEmail('user@domain'), isNotNull);
      expect(ClientService.validateEmail('alice@acme.com'), isNull);
    });

    test('phone validates digits and characters', () {
      expect(ClientService.validatePhone(''), isNotNull);
      expect(ClientService.validatePhone('12345'), isNotNull);
      expect(ClientService.validatePhone('abc-123-4567'), isNotNull);
      expect(ClientService.validatePhone('1' * 16), isNotNull);
      expect(ClientService.validatePhone('+1 (555) 123-4567'), isNull);
    });

    test('hourlyRate validates numeric > 0 and <= 100000', () {
      expect(ClientService.validateHourlyRate(''), isNotNull);
      expect(ClientService.validateHourlyRate('abc'), isNotNull);
      expect(ClientService.validateHourlyRate('0'), isNotNull);
      expect(ClientService.validateHourlyRate('-25'), isNotNull);
      expect(ClientService.validateHourlyRate('100001'), isNotNull);
      expect(ClientService.validateHourlyRate('75.50'), isNull);
    });

    test('category is mandatory', () {
      expect(ClientService.validateCategory(null), isNotNull);
      expect(ClientService.validateCategory(ClientCategory.startup), isNull);
    });

    test('duplicate email and phone prevention respects excludeClientId', () {
      final existing = [
        const ClientModel(
          id: 'c1',
          clientName: 'Alice',
          companyName: 'Acme',
          email: 'Alice@Acme.com',
          phone: '+1 (555) 111-2222',
          hourlyRate: 80,
          category: ClientCategory.agency,
        ),
      ];

      expect(
        () => ClientService.checkForDuplicates(
          existingClients: existing,
          email: 'alice@acme.com',
          phone: '+1 555 999 0000',
        ),
        throwsA(isA<ClientValidationException>()),
      );

      expect(
        () => ClientService.checkForDuplicates(
          existingClients: existing,
          email: 'bob@other.com',
          phone: '+15551112222',
        ),
        throwsA(isA<ClientValidationException>()),
      );

      // Updating the same client c1 should NOT trigger duplicate error
      expect(
        () => ClientService.checkForDuplicates(
          existingClients: existing,
          email: 'alice@acme.com',
          phone: '+15551112222',
          excludeClientId: 'c1',
        ),
        returnsNormally,
      );
    });
  });
}

