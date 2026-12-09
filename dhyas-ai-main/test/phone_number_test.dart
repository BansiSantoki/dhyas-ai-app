import 'package:dhyas_ai/services/firebase_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('normalizes valid Indian phone inputs to ten digits', () {
    expect(normalizeIndianPhoneNumber('9876543210'), '9876543210');
    expect(normalizeIndianPhoneNumber('+91 9876543210'), '9876543210');
    expect(normalizeIndianPhoneNumber('918888427057'), '8888427057');
    expect(normalizeIndianPhoneNumber('0091 9876543210'), '9876543210');
  });
}
