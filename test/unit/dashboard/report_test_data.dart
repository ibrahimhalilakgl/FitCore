// P-13.1 – Rapor ve ana sayfa testlerinin ortak verisi
import 'package:yenifit/models/appointment.dart';
import 'package:yenifit/models/enums.dart';
import 'package:yenifit/models/gym_visit.dart';
import 'package:yenifit/models/membership.dart';
import 'package:yenifit/models/payment.dart';

Payment payment(
  DateTime paidAt,
  double amount, {
  PaymentMethod method = PaymentMethod.cash,
  PaymentStatus status = PaymentStatus.completed,
  String gymId = 'g1',
  String id = '',
}) => Payment(
  id: id,
  gymId: gymId,
  memberId: 'u1',
  memberName: 'Ali Kaya',
  type: PaymentType.membership,
  amount: amount,
  method: method,
  paidAt: paidAt,
  status: status,
  createdBy: 'sahip1',
);

Membership membership(
  String memberId, {
  String packageName = 'Aylık',
  double price = 1500,
  DateTime? start,
  DateTime? end,
  MembershipStatus status = MembershipStatus.active,
  DateTime? createdAt,
  String gymId = 'g1',
  String id = '',
}) => Membership(
  id: id,
  gymId: gymId,
  memberId: memberId,
  memberName: 'Üye $memberId',
  packageId: 'p-$packageName',
  packageName: packageName,
  durationDays: 30,
  price: price,
  startDate: start ?? DateTime(2027, 1, 1),
  endDate: end ?? DateTime(2027, 1, 31, 23, 59, 59, 999),
  status: status,
  frozenDaysUsed: 0,
  createdBy: 'sahip1',
  createdAt: createdAt,
);

GymVisit visit(DateTime checkInAt, {String memberId = 'u1'}) => GymVisit(
  id: '',
  gymId: 'g1',
  memberId: memberId,
  memberName: 'Üye',
  membershipId: 'm1',
  checkInAt: checkInAt,
  method: VisitMethod.qr,
  autoClosed: false,
  createdBy: 'sahip1',
);

Appointment appointment(
  String trainerId,
  String trainerName,
  AppointmentStatus status, {
  DateTime? startAt,
  String memberId = 'u1',
  String id = '',
}) {
  final start = startAt ?? DateTime(2027, 1, 10, 10);
  return Appointment(
    id: id,
    gymId: 'g1',
    trainerId: trainerId,
    trainerName: trainerName,
    memberId: memberId,
    memberName: 'Ali Kaya',
    membershipId: 'm1',
    startAt: start,
    endAt: start.add(const Duration(hours: 1)),
    slotKey: 'k',
    status: status,
  );
}
