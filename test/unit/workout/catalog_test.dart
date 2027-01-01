// P-9.1 – Katalog kuralları, süzgeçler ve egzersiz repository'si
// (AC-9.3, AC-9.12)
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yenifit/core/constants/permissions.dart';
import 'package:yenifit/core/errors/app_failure.dart';
import 'package:yenifit/core/utils/workout_utils.dart';
import 'package:yenifit/models/app_user.dart';
import 'package:yenifit/models/enums.dart';
import 'package:yenifit/models/exercise.dart';
import 'package:yenifit/repositories/exercise_repository.dart';

import '../appointment/appointment_test_data.dart';

Exercise exercise(
  String name, {
  String gymId = 'global',
  MuscleGroup muscleGroup = MuscleGroup.chest,
  bool isActive = true,
  String id = '',
}) => Exercise(
  id: id,
  gymId: gymId,
  name: name,
  nameLower: name.toLowerCase(),
  muscleGroup: muscleGroup,
  equipment: Equipment.barbell,
  difficulty: Difficulty.intermediate,
  isActive: isActive,
  createdBy: 'admin',
);

/// Test için örnek katalog dosyası yerine geçen varlık paketi.
class _FakeBundle extends CachingAssetBundle {
  _FakeBundle(this.content);

  final String content;

  @override
  Future<ByteData> load(String key) async => throw UnimplementedError();

  @override
  Future<String> loadString(String key, {bool cache = true}) async => content;
}

void main() {
  final trainerPermissions = trainerRolePermissions.toSet();
  final adminPermissions = Permissions.all.toSet();

  test('AC-9.3 antrenör ortak egzersizi düzenleyemez, kendi salonunun '
      'egzersizini düzenleyebilir, başka salonunkini düzenleyemez', () {
    final global = exercise('Squat');
    final own = exercise('Salon Hareketi', gymId: 'g1');
    final other = exercise('Öteki Salon', gymId: 'g2');

    expect(WorkoutUtils.canEdit(global, trainerPermissions, 'g1'), isFalse);
    expect(WorkoutUtils.canEdit(own, trainerPermissions, 'g1'), isTrue);
    expect(WorkoutUtils.canEdit(other, trainerPermissions, 'g1'), isFalse);
  });

  test('AC-9.3 ortak kaydı yalnızca catalog.manage_global düzenler; yetkisiz '
      'kullanıcı hiçbir kaydı düzenleyemez', () {
    final global = exercise('Squat');
    final own = exercise('Salon Hareketi', gymId: 'g1');

    // Platform yöneticisi bir salona bağlı değildir: ortak kaydı düzenler,
    // salona özel kaydı düzenleyemez.
    expect(WorkoutUtils.canEdit(global, adminPermissions, null), isTrue);
    expect(WorkoutUtils.canEdit(own, adminPermissions, null), isFalse);
    final memberPermissions = Permissions.member.toSet();
    expect(WorkoutUtils.canEdit(global, memberPermissions, 'g1'), isFalse);
    expect(WorkoutUtils.canEdit(own, memberPermissions, 'g1'), isFalse);
  });

  test('AC-9.3 yeni kayıt: salonu olan yetkili kendi salonuna, platform '
      'yöneticisi ortak kataloğa ekler', () {
    expect(
      CatalogRules.gymIdForNewRecord(
        permissions: trainerPermissions,
        userGymId: 'g1',
      ),
      'g1',
    );
    expect(
      CatalogRules.gymIdForNewRecord(
        permissions: adminPermissions,
        userGymId: null,
      ),
      'global',
    );
    expect(
      CatalogRules.gymIdForNewRecord(
        permissions: Permissions.member.toSet(),
        userGymId: 'g1',
      ),
      isNull,
    );
  });

  test('AC-9.12 arama ve kas grubu süzgeci yalnızca eşleşen egzersizleri '
      'gösterir', () {
    final all = [
      exercise('Squat', muscleGroup: MuscleGroup.legs),
      exercise('Bench Press'),
      exercise('Leg Press', muscleGroup: MuscleGroup.legs),
      exercise('Eski Hareket', muscleGroup: MuscleGroup.legs, isActive: false),
    ];
    List<String> names({
      String search = '',
      MuscleGroup? group,
      bool activeOnly = false,
    }) => [
      for (final item in WorkoutUtils.filterExercises(
        all,
        search: search,
        muscleGroup: group,
        activeOnly: activeOnly,
      ))
        item.name,
    ];

    // Ada göre sıralı
    expect(names(), ['Bench Press', 'Eski Hareket', 'Leg Press', 'Squat']);
    expect(names(search: 'PRESS'), ['Bench Press', 'Leg Press']);
    expect(names(group: MuscleGroup.legs), [
      'Eski Hareket',
      'Leg Press',
      'Squat',
    ]);
    expect(names(search: 'press', group: MuscleGroup.legs), ['Leg Press']);
    expect(names(group: MuscleGroup.back), isEmpty);
    // Program için seçerken pasif egzersiz çıkarılır.
    expect(names(group: MuscleGroup.legs, activeOnly: true), [
      'Leg Press',
      'Squat',
    ]);
  });

  test('AC-9.12 egzersiz formu doğrulayıcıları', () {
    expect(
      WorkoutValidators.exerciseName('A'),
      'Egzersiz adı 2 ile 60 karakter arasında olmalıdır.',
    );
    expect(WorkoutValidators.exerciseName('A' * 61), isNotNull);
    expect(WorkoutValidators.exerciseName('Squat'), isNull);
    expect(WorkoutValidators.videoUrl(''), isNull);
    expect(WorkoutValidators.videoUrl('https://ornek.com/video'), isNull);
    expect(
      WorkoutValidators.videoUrl('http://ornek.com/video'),
      'Geçerli bir bağlantı girin.',
    );
    expect(
      WorkoutValidators.videoUrl('ornek.com'),
      'Geçerli bir bağlantı girin.',
    );
    expect(
      WorkoutValidators.videoUrl('https://'),
      'Geçerli bir bağlantı girin.',
    );
    expect(
      WorkoutValidators.description('a' * 501),
      'En fazla 500 karakter girebilirsiniz.',
    );
    expect(WorkoutValidators.requiredChoice(null), 'Bu alan zorunludur.');
    expect(WorkoutValidators.requiredChoice(MuscleGroup.legs), isNull);
  });

  group('repository', () {
    late FakeFirebaseFirestore firestore;
    late ExerciseRepository repository;
    const admin = AppUser(
      id: 'admin1',
      email: 'admin@ornek.com',
      fullName: 'Platform Yöneticisi',
      fullNameLower: 'platform yöneticisi',
      role: UserRole.superAdmin,
      isActive: true,
    );

    setUp(() {
      firestore = FakeFirebaseFirestore();
      repository = ExerciseRepository(
        firestore,
        assets: _FakeBundle(
          '[{"gymId":"global","name":"Bench Press","nameLower":"bench press",'
          '"muscleGroup":"chest","equipment":"barbell","difficulty":"intermediate",'
          '"description":"Açıklama","isActive":true},'
          '{"gymId":"global","name":"Squat","nameLower":"squat","muscleGroup":"legs",'
          '"equipment":"barbell","difficulty":"intermediate","isActive":true}]',
        ),
      );
    });

    test('AC-9.12 katalogda ortak kayıtlar ve kullanıcının salonunun kayıtları '
        'birlikte, ada göre gelir; başka salonunkiler gelmez', () async {
      await repository.addExercise(actor: admin, exercise: exercise('Squat'));
      await repository.addExercise(
        actor: trainer,
        exercise: exercise('Atlas Hareketi', gymId: 'g1'),
      );
      await repository.addExercise(
        actor: trainer,
        exercise: exercise('Öteki Salon', gymId: 'g2'),
      );

      final forGym = await repository.watchCatalog(gymId: 'g1').first;
      final forAdmin = await repository.watchCatalog().first;

      expect(forGym.map((e) => e.name).toList(), ['Atlas Hareketi', 'Squat']);
      // Salonu olmayan kullanıcı yalnızca ortak kataloğu görür.
      expect(forAdmin.map((e) => e.name).toList(), ['Squat']);
      final saved = forGym.first;
      expect(saved.gymId, 'g1');
      expect(saved.nameLower, 'atlas hareketi');
      expect(saved.createdBy, 't1');
    });

    test(
      'AC-9.12 egzersiz düzenlenir ve pasifleştirilir; kataloğu değişmez',
      () async {
        await repository.addExercise(
          actor: trainer,
          exercise: const Exercise(
            id: '',
            gymId: 'g1',
            name: 'Atlas Hareketi',
            nameLower: '',
            muscleGroup: MuscleGroup.core,
            equipment: Equipment.other,
            difficulty: Difficulty.beginner,
            description: 'Eski açıklama',
            videoUrl: 'https://ornek.com/v',
            isActive: true,
            createdBy: '',
          ),
        );
        final saved = (await repository.watchCatalog(gymId: 'g1').first).single;

        await repository.updateExercise(
          Exercise(
            id: saved.id,
            // Güncellemede katalog değiştirilmek istense de yazılmaz.
            gymId: 'global',
            name: ' Yeni Ad ',
            nameLower: '',
            muscleGroup: MuscleGroup.legs,
            equipment: Equipment.machine,
            difficulty: Difficulty.advanced,
            description: '  ',
            isActive: false,
            createdBy: 'baskasi',
          ),
        );

        final data =
            (await firestore.collection('exercises').doc(saved.id).get())
                .data()!;
        expect(data['name'], 'Yeni Ad');
        expect(data['nameLower'], 'yeni ad');
        expect(data['muscleGroup'], 'legs');
        expect(data['equipment'], 'machine');
        expect(data['difficulty'], 'advanced');
        expect(data['isActive'], isFalse);
        expect(data.containsKey('description'), isFalse);
        expect(data.containsKey('videoUrl'), isFalse);
        expect(data['gymId'], 'g1');
        expect(data['createdBy'], 't1');
      },
    );

    test('AC-9.12 örnek katalog ortak kayıtlar olarak yüklenir; ikinci kez '
        'yüklenmez', () async {
      final count = await repository.seedSampleCatalog(actor: admin);

      expect(count, 2);
      final docs = (await firestore.collection('exercises').get()).docs;
      expect(docs, hasLength(2));
      for (final doc in docs) {
        expect(doc.data()['gymId'], 'global');
        expect(doc.data()['createdBy'], 'admin1');
        expect(doc.data()['isActive'], isTrue);
      }
      // Yüklenen kayıtlar her salonda görünür.
      expect(await repository.watchCatalog(gymId: 'g1').first, hasLength(2));
      expect(await repository.watchCatalog(gymId: 'g2').first, hasLength(2));

      await expectLater(
        repository.seedSampleCatalog(actor: admin),
        throwsA(
          isA<ValidationFailure>().having(
            (f) => f.message,
            'mesaj',
            'Ortak katalog zaten yüklü.',
          ),
        ),
      );
      expect(
        (await firestore.collection('exercises').get()).docs,
        hasLength(2),
      );
    });
  });
}
