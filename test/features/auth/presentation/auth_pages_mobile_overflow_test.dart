import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:homey/core/theme/app_theme.dart';
import 'package:homey/core/utils/important_dates_util.dart';
import 'package:homey/features/auth/domain/entities/family_entity.dart';
import 'package:homey/features/auth/domain/repositories/family_repository.dart';
import 'package:homey/features/auth/presentation/cubit/family_cubit.dart';
import 'package:homey/features/auth/presentation/cubit/family_state.dart';
import 'package:homey/features/auth/presentation/cubit/role_selection_cubit.dart';
import 'package:homey/features/auth/presentation/pages/login_page.dart';
import 'package:homey/features/auth/presentation/pages/settings_page.dart';
import 'package:intl/date_symbol_data_local.dart';

class _StubFamilyRepository implements FamilyRepository {
  @override
  Future<UserProfileEntity?> getMyProfile() async => null;
  @override
  Future<FamilyEntity?> getFamilyById(String familyId) async => null;
  @override
  Future<FamilyEntity?> findFamilyByInviteCode(String inviteCode) async => null;
  @override
  Future<UserProfileEntity> joinFamily({
    required String familyId,
    required String role,
    String? fullName,
    String? userId,
  }) =>
      throw UnimplementedError();
  @override
  Future<FamilyEntity> createFamily({
    required String familyName,
    required String pin,
    String? fullName,
    String? role,
    String? userId,
  }) =>
      throw UnimplementedError();
  @override
  Future<void> updateFamilyPin({
    required String familyId,
    required String newPin,
  }) async {}
  @override
  Future<void> updateFamilyDates({
    required String familyId,
    DateTime? weddingDate,
    DateTime? husbandBirthday,
    DateTime? wifeBirthday,
    bool updateWeddingDate = false,
    bool updateHusbandBirthday = false,
    bool updateWifeBirthday = false,
  }) async {}
  @override
  Future<List<UserProfileEntity>> getFamilyMembers(String familyId) async =>
      const [];
  @override
  Future<void> updateRole({
    required String userId,
    required String role,
  }) async {}
  @override
  Future<void> updateProfile({
    required String userId,
    String? fullName,
    String? role,
    String? avatarUrl,
    DateTime? birthDate,
  }) async {}
  @override
  Future<String> uploadAvatar({
    required String userId,
    required List<int> imageBytes,
    required String fileName,
  }) async =>
      '';
}

class _SeededFamilyCubit extends FamilyCubit {
  _SeededFamilyCubit(FamilyState initialState)
      : super(familyRepository: _StubFamilyRepository()) {
    emit(initialState);
  }
}

void main() {
  setUpAll(() async {
    await initializeDateFormatting('id_ID', null);
  });

  group('ImportantDatesUtil', () {
    test('menghitung durasi pernikahan dalam tahun & bulan serta umur pasangan', () {
      final ref = DateTime(2026, 12, 31);
      expect(
        ImportantDatesUtil.formatMarriageDuration(DateTime(2023, 7, 15), now: ref),
        '3 thn 5 bln',
      );
      expect(
        ImportantDatesUtil.formatMarriageDuration(DateTime(2026, 5, 1), now: ref),
        '7 bulan',
      );
      expect(
        ImportantDatesUtil.formatMarriageDuration(DateTime(2024, 12, 31), now: ref),
        '2 tahun',
      );
      expect(
        ImportantDatesUtil.formatAge(DateTime(1995, 8, 12), now: ref),
        '31 tahun',
      );
      expect(
        ImportantDatesUtil.formatAge(DateTime(1997, 12, 31), now: ref),
        '29 tahun',
      );
    });
  });

  for (final width in [320.0, 360.0]) {
    testWidgets('SettingsPage (Tanggal Penting + Salin Kode & Salin PIN) bebas overflow di ${width.toInt()}px', (tester) async {
      final family = FamilyEntity(
        id: 'fam-1',
        name: 'Keluarga Gamila',
        inviteCode: 'HOMEY-8492',
        pin: '123456',
        createdAt: DateTime(2026, 12, 1),
        weddingDate: DateTime(2023, 7, 15),
        husbandBirthday: DateTime(1995, 8, 12),
        wifeBirthday: DateTime(1997, 4, 20),
      );
      final profile = const UserProfileEntity(
        id: 'user-1',
        familyId: 'fam-1',
        fullName: 'Bariman',
        role: 'suami',
      );
      final wife = const UserProfileEntity(
        id: 'user-2',
        familyId: 'fam-1',
        fullName: 'Andhita',
        role: 'istri',
      );

      final cubit = _SeededFamilyCubit(
        FamilyLoaded(
          profile: profile,
          family: family,
          members: [profile, wife],
        ),
      );

      tester.view.physicalSize = Size(width, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: BlocProvider<FamilyCubit>.value(
            value: cubit,
            child: const SettingsPage(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Salin Kode'), findsOneWidget);
      expect(find.text('Salin PIN'), findsOneWidget);
      expect(
        find.text(ImportantDatesUtil.formatMarriageDuration(family.weddingDate!)),
        findsOneWidget,
      );
      expect(
        find.text(ImportantDatesUtil.formatAge(family.husbandBirthday!)!),
        findsOneWidget,
      );
      expect(
        find.text(ImportantDatesUtil.formatAge(family.wifeBirthday!)!),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);

      await cubit.close();
    });

    testWidgets('LoginPage tab Gabung Pasangan & tombol Hubungkan bebas overflow di ${width.toInt()}px', (tester) async {
      final familyCubit = _SeededFamilyCubit(const FamilyInitial());
      final roleCubit = RoleSelectionCubit();

      tester.view.physicalSize = Size(width, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: MultiBlocProvider(
            providers: [
              BlocProvider<FamilyCubit>.value(value: familyCubit),
              BlocProvider<RoleSelectionCubit>.value(value: roleCubit),
            ],
            child: const LoginPage(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Gabung Pasangan'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Gabung Pasangan'));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Hubungkan & Masuk'));
      await tester.pumpAndSettle();
      expect(find.text('Hubungkan & Masuk'), findsOneWidget);
      expect(tester.takeException(), isNull);

      await familyCubit.close();
      await roleCubit.close();
    });
  }
}
