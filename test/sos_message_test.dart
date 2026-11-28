import 'package:flutter_test/flutter_test.dart';
import 'package:mlinzi_sos/services/alert_text.dart';
import 'package:mlinzi_sos/services/phone_format.dart';

void main() {
  test('Kenyan numbers become +254 and drop the trunk zero', () {
    expect(toE164(DialCountry.kenya, '0712 345 678'), '+254712345678');
    expect(toE164(DialCountry.kenya, '+254712345678'), '+254712345678');
    expect(toE164(DialCountry.kenya, '254712345678'), '+254712345678');
    expect(toE164(DialCountry.kenya, '+2540712345678'), '+254712345678');
    expect(toE164(DialCountry.kenya, '12345'), isNull);
    final parts = readPhone('+254712345678');
    expect(parts.country.iso, 'KE');
    expect(parts.national, '712345678');
  });

  test('a contact number is 8 to 15 digits', () {
    expect(validPhone('+243 970 000 000'), isTrue);
    expect(validPhone('0970000000'), isTrue);
    expect(validPhone('12345'), isFalse);
    expect(validPhone('abc12345678'), isFalse);
    expect(validPhone('1234567890123456'), isFalse);
  });

  test('the SOS text includes a map link when GPS is known', () {
    final text = sosMessage(
      name: 'Amina',
      distress: 'J’ai besoin d’aide',
      at: DateTime(2026, 11, 8, 19, 5),
      latitude: -1.67,
      longitude: 29.22,
      french: true,
    );
    expect(text, contains('Amina'));
    expect(text, contains('maps.google.com/?q=-1.67000,29.22000'));
    expect(text, contains('19:05'));
    // One plain GSM-7 SMS: no Unicode, at most 160 characters.
    expect(text, gsm7(text));
    expect(text.length, lessThanOrEqualTo(160));
    expect(smsParts(text), 1);
  });

  test('the SOS text says the location is unavailable without GPS', () {
    final text = sosMessage(
      name: 'Amina',
      distress: 'Help',
      at: DateTime(2026, 11, 8, 19, 5),
      french: false,
    );
    expect(text, contains('location unknown'));
    expect(text.contains('maps.google'), isFalse);
  });

  test('a missed arrival names the destination and the last map link', () {
    final text = overdueMessage(
      name: 'Amina',
      destination: 'Himbi',
      expectedArrival: DateTime(2026, 11, 8, 20),
      at: DateTime(2026, 11, 8, 20, 12),
      latitude: -1.68,
      longitude: 29.23,
    );
    expect(text, contains('Himbi'));
    expect(text, contains('maps.google.com/?q=-1.68000,29.23000'));
    expect(text, contains('20:00'));
  });

  test('accents and the accuracy sign never force Unicode', () {
    final text = sosMessage(
      name: 'Élodie Ngoy',
      distress: 'J’ai besoin d’aide – vite',
      at: DateTime(2026, 11, 8, 19, 5),
      latitude: -1.6712345,
      longitude: 29.2287654,
      accuracy: 12,
      french: true,
    );
    expect(text, contains('+/-12m'));
    expect(text.contains('±'), isFalse);
    expect(text, gsm7(text));
    expect(smsParts(text), 1);
  });
}
