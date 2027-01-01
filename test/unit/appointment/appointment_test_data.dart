// P-8.2 – Antrenör ve randevu testlerinin ortak verisi
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:yenifit/core/constants/permissions.dart';
import 'package:yenifit/models/app_user.dart';
import 'package:yenifit/models/enums.dart';

import '../membership/membership_test_data.dart';

export '../membership/membership_test_data.dart';

/// Antrenör rolünün varsayılan yetkileri (`assets/seed/roles.json` ile aynı).
/// `Permissions.trainer` yalnızca antrenör bölümündeki sekiz yetki kodunu
/// içerir; rolün varsayılan kümesi değildir.
const List<String> trainerRolePermissions = [
  Permissions.userReadGym,
  Permissions.catalogManageGym,
  ...Permissions.trainer,
];

const AppUser trainer = AppUser(
  id: 't1',
  email: 't1@ornek.com',
  fullName: 'Deniz Antrenör',
  fullNameLower: 'deniz antrenör',
  role: UserRole.trainer,
  gymId: 'g1',
  isActive: true,
);

const AppUser memberAli = AppUser(
  id: 'u1',
  email: 'u1@ornek.com',
  fullName: 'Ali Kaya',
  fullNameLower: 'ali kaya',
  role: UserRole.member,
  gymId: 'g1',
  isActive: true,
);

/// Salonu, antrenör ve üye rollerini, bir antrenörü ve profilini yazar.
Future<void> seedTrainerGym(
  FirebaseFirestore firestore, {
  bool isAcceptingClients = true,
  int sessionMinutes = 60,
  int cancelHours = 12,
}) async {
  await seedGym(firestore);
  await firestore.collection('gyms').doc('g1').update({
    'settings.sessionDurationMinutes': sessionMinutes,
    'settings.appointmentCancelHours': cancelHours,
  });
  await firestore.collection('roles').doc('trainer').set({
    'name': 'Antrenör',
    'description': 'Antrenör',
    // Antrenörün varsayılan yetkileri (docs/06, Bölüm 4.2): antrenör
    // bölümündeki sekiz yetkiye ek olarak user.read_gym ve catalog.manage_gym.
    'permissions': trainerRolePermissions,
    'isSystem': false,
    'sortOrder': 3,
  });
  await firestore.collection('roles').doc('member').set({
    'name': 'Üye',
    'description': 'Üye',
    'permissions': Permissions.member,
    'isSystem': false,
    'sortOrder': 4,
  });
  await firestore.collection('users').doc(trainer.id).set(trainer.toMap());
  await firestore.collection('users').doc(memberAli.id).set(memberAli.toMap());
  await seedTrainerProfile(
    firestore,
    trainer.id,
    trainer.fullName,
    isAcceptingClients: isAcceptingClients,
  );
}

Future<void> seedTrainerProfile(
  FirebaseFirestore firestore,
  String id,
  String name, {
  bool isAcceptingClients = true,
  bool isActive = true,
  List<String> specialties = const ['strength'],
  String gymId = 'g1',
  String? bio,
}) {
  return firestore.collection('trainer_profiles').doc(id).set({
    'gymId': gymId,
    'userId': id,
    'fullName': name,
    'fullNameLower': name.toLowerCase(),
    'bio': ?bio,
    'specialties': specialties,
    'experienceYears': 4,
    'isAcceptingClients': isAcceptingClients,
    'isActive': isActive,
  });
}

/// Bir müsaitlik aralığı yazar ve kimliğini döndürür.
Future<String> seedAvailability(
  FirebaseFirestore firestore, {
  required int weekday,
  required String start,
  required String end,
  String trainerId = 't1',
  String gymId = 'g1',
  bool isActive = true,
  String? id,
}) async {
  final doc = firestore.collection('trainer_availability').doc(id);
  await doc.set({
    'gymId': gymId,
    'trainerId': trainerId,
    'weekday': weekday,
    'startTime': start,
    'endTime': end,
    'isActive': isActive,
  });
  return doc.id;
}

// P-8.5
/// Bir randevu ve (istenirse) saatinin kilit kaydını yazar; randevunun
/// kimliğini döndürür.
Future<String> seedAppointment(
  FirebaseFirestore firestore, {
  required DateTime start,
  String status = 'pending',
  String memberId = 'u1',
  String memberName = 'Ali Kaya',
  String trainerId = 't1',
  String trainerName = 'Deniz Antrenör',
  String gymId = 'g1',
  String? memberNote,
  bool withLock = true,
  String? id,
}) async {
  final utc = start.toUtc();
  String two(int value) => value.toString().padLeft(2, '0');
  final slotKey =
      '${utc.year}${two(utc.month)}${two(utc.day)}${two(utc.hour)}'
      '${two(utc.minute)}';
  final doc = firestore.collection('appointments').doc(id);
  await doc.set({
    'gymId': gymId,
    'trainerId': trainerId,
    'trainerName': trainerName,
    'memberId': memberId,
    'memberName': memberName,
    'membershipId': 'm1',
    'startAt': Timestamp.fromDate(start),
    'endAt': Timestamp.fromDate(start.add(const Duration(hours: 1))),
    'slotKey': slotKey,
    'status': status,
    'memberNote': ?memberNote,
  });
  if (withLock) {
    await firestore
        .collection('appointment_slots')
        .doc('${trainerId}_$slotKey')
        .set({
          'gymId': gymId,
          'trainerId': trainerId,
          'memberId': memberId,
          'appointmentId': doc.id,
          'slotKey': slotKey,
          'startAt': Timestamp.fromDate(start),
        });
  }
  return doc.id;
}

// P-8.7
/// Antrenör–öğrenci ilişkisi yazar; kimliği `{trainerId}_{memberId}`'dir.
Future<void> seedClientLink(
  FirebaseFirestore firestore, {
  required String memberId,
  required String memberName,
  String trainerId = 't1',
  String status = 'active',
  String gymId = 'g1',
  DateTime? startedAt,
}) {
  return firestore
      .collection('trainer_clients')
      .doc('${trainerId}_$memberId')
      .set({
        'gymId': gymId,
        'trainerId': trainerId,
        'trainerName': 'Deniz Antrenör',
        'memberId': memberId,
        'memberName': memberName,
        'status': status,
        'source': 'appointment',
        'startedAt': Timestamp.fromDate(startedAt ?? DateTime(2027, 1, 5)),
        'createdBy': trainerId,
      });
}
