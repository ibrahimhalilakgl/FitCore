// P-13.6, P-14.1 – Salon raporlarının verileri
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/appointment.dart';
import '../../models/gym_visit.dart';
import '../../models/membership.dart';
import '../../models/payment.dart';
import '../../repositories/appointment_repository.dart';
import '../../repositories/gym_visit_repository.dart';
import '../../repositories/membership_repository.dart';
import '../../repositories/payment_repository.dart';
import '../user/user_providers.dart';
import 'report_calculations.dart';

// Raporlar yalnızca ödeme, üyelik, giriş ve randevu kayıtlarını okur; üyelerin
// ölçüm, program ve takviye verisi raporlarda kullanılmaz.
// BR-DSH-08
//
// Dört veri kaynağı birbirinden bağımsız okunur: biri okunamazsa yalnızca ona
// bağlı raporlar hata gösterir. Her sorgu salonu ve tarih aralığını içerir;
// ekran açıldığında ve aralık değiştiğinde bir kez çalışır (BR-DSH-06,
// BR-DSH-07).

Future<String?> _gymId(Ref ref) =>
    ref.watch(currentUserProvider.selectAsync((user) => user?.gymId));

/// Aralıktaki ödemeler (gelir raporları).
final reportPaymentsProvider = FutureProvider.autoDispose
    .family<List<Payment>, ReportRange>((ref, range) async {
      final gymId = await _gymId(ref);
      if (gymId == null) return const [];
      return ref
          .watch(paymentRepositoryProvider)
          .fetchGymPayments(
            gymId: gymId,
            from: range.start,
            to: ReportCalculations.endExclusive(range),
          );
    });

/// Aralıkta verilen üyelikler (yeni üyelik ve pakete göre satış raporları).
final reportMembershipsProvider = FutureProvider.autoDispose
    .family<List<Membership>, ReportRange>((ref, range) async {
      final gymId = await _gymId(ref);
      if (gymId == null) return const [];
      return ref
          .watch(membershipRepositoryProvider)
          .fetchCreatedBetween(
            gymId: gymId,
            from: range.start,
            to: ReportCalculations.endExclusive(range),
          );
    });

/// Aralıktaki giriş kayıtları (giriş raporu).
final reportVisitsProvider = FutureProvider.autoDispose
    .family<List<GymVisit>, ReportRange>((ref, range) async {
      final gymId = await _gymId(ref);
      if (gymId == null) return const [];
      return ref
          .watch(gymVisitRepositoryProvider)
          .fetchVisitsBetween(
            gymId: gymId,
            from: range.start,
            to: ReportCalculations.endExclusive(range),
          );
    });

/// Aralıkta başlayan randevular (antrenör başına randevu raporu).
final reportAppointmentsProvider = FutureProvider.autoDispose
    .family<List<Appointment>, ReportRange>((ref, range) async {
      final gymId = await _gymId(ref);
      if (gymId == null) return const [];
      return ref
          .watch(appointmentRepositoryProvider)
          .fetchGymAppointmentsBetween(
            gymId: gymId,
            from: range.start,
            to: ReportCalculations.endExclusive(range),
          );
    });
