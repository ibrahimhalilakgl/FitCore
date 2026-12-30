// P-6.3 – Üyelik testlerinin ortak verisi
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:yenifit/core/constants/permissions.dart';
import 'package:yenifit/models/app_user.dart';
import 'package:yenifit/models/enums.dart';

const AppUser owner = AppUser(
  id: 'sahip1',
  email: 'sahip@ornek.com',
  fullName: 'Salon Sahibi',
  fullNameLower: 'salon sahibi',
  role: UserRole.gymOwner,
  gymId: 'g1',
  isActive: true,
);

/// Salon yöneticisinin rolünü, kaydını ve salonunu yazar.
Future<void> seedGym(
  FirebaseFirestore firestore, {
  int freezeMaxDays = 30,
}) async {
  await firestore.collection('roles').doc('gym_owner').set({
    'name': 'Salon Yöneticisi',
    'description': 'Salon',
    'permissions': Permissions.gym,
    'isSystem': false,
    'sortOrder': 2,
  });
  await firestore.collection('users').doc(owner.id).set(owner.toMap());
  await firestore.collection('gyms').doc('g1').set({
    'name': 'Güç Spor',
    'nameLower': 'güç spor',
    'ownerId': owner.id,
    'city': 'Gaziantep',
    'themeColor': '#F4511E',
    'status': 'active',
    'settings': {
      'capacity': 100,
      'freezeMaxDays': freezeMaxDays,
      'appointmentCancelHours': 12,
      'sessionDurationMinutes': 60,
    },
  });
}

Future<void> seedMember(
  FirebaseFirestore firestore,
  String id,
  String name, {
  String gymId = 'g1',
  String role = 'member',
}) {
  return firestore.collection('users').doc(id).set({
    'email': '$id@ornek.com',
    'fullName': name,
    'fullNameLower': name.toLowerCase(),
    'role': role,
    'gymId': gymId,
    'isActive': true,
  });
}

/// Bir üyelik kaydı yazar ve kimliğini döndürür.
Future<String> seedMembership(
  FirebaseFirestore firestore, {
  required String memberId,
  required DateTime start,
  required DateTime end,
  String status = 'active',
  String gymId = 'g1',
  String memberName = 'Üye',
  String packageName = 'Aylık',
  DateTime? freezeStart,
  int frozenDaysUsed = 0,
  DateTime? lastReminderAt,
  String? id,
}) async {
  final doc = firestore.collection('memberships').doc(id);
  await doc.set({
    'gymId': gymId,
    'memberId': memberId,
    'memberName': memberName,
    'packageId': 'p1',
    'packageName': packageName,
    'durationDays': 30,
    'price': 1500,
    'startDate': Timestamp.fromDate(start),
    'endDate': Timestamp.fromDate(end),
    'status': status,
    'freezeStartDate': ?(freezeStart == null
        ? null
        : Timestamp.fromDate(freezeStart)),
    'frozenDaysUsed': frozenDaysUsed,
    'lastReminderAt': ?(lastReminderAt == null
        ? null
        : Timestamp.fromDate(lastReminderAt)),
    'createdBy': owner.id,
  });
  return doc.id;
}
