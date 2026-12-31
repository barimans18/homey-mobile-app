import 'package:flutter_test/flutter_test.dart';
import 'package:homey/core/services/session_storage_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('SessionStorageService.clearSession memastikan isLoggedIn kembali false setelah logout', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final storage = SessionStorageService(prefs: prefs);

    await storage.saveSession(
      userId: 'user-1',
      role: 'suami',
      fullName: 'Bariman',
      familyId: 'fam-gamila',
      familyName: 'Keluarga Gamila',
      familyPin: '123456',
    );
    expect(storage.isLoggedIn(), isTrue);
    expect(storage.getFamilyId(), 'fam-gamila');

    await storage.clearSession();
    expect(storage.isLoggedIn(), isFalse);
    expect(storage.getUserId(), isNull);
    expect(storage.getFamilyId(), isNull);
    expect(storage.getFamilyPin(), isNull);
  });
}
