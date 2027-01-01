// P-10.3 – Takviye planı: listeleme ve düzenleme
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/supplement_plan.dart';
import '../../repositories/supplement_plan_repository.dart';
import '../user/actor_mixin.dart';

/// Antrenörün gördüğü: öğrencinin planları (etkin üstte, sonra arşivlenenler).
final memberPlansProvider = StreamProvider.autoDispose
    .family<List<SupplementPlan>, String>(
      (ref, memberId) => ref
          .watch(supplementPlanRepositoryProvider)
          .watchMemberPlans(memberId),
    );

/// Tek bir plan; canlı dinlenir.
final supplementPlanProvider = StreamProvider.autoDispose
    .family<SupplementPlan?, String>(
      (ref, planId) =>
          ref.watch(supplementPlanRepositoryProvider).watchPlan(planId),
    );

final supplementPlanControllerProvider =
    AsyncNotifierProvider<SupplementPlanController, void>(
      SupplementPlanController.new,
    );

class SupplementPlanController extends AsyncNotifier<void> with ActorActions {
  @override
  FutureOr<void> build() {
    keepActorAlive();
  }

  SupplementPlanRepository get _repository =>
      ref.read(supplementPlanRepositoryProvider);

  /// Planı oluşturur; başarılıysa planın kimliğini döndürür.
  Future<String?> create({
    required String memberId,
    required String memberName,
    required String title,
    required List<SupplementPlanItem> items,
    required DateTime startDate,
    DateTime? endDate,
    String? generalNote,
  }) async {
    String? id;
    final ok = await runAsActor((actor) async {
      id = await _repository.createPlan(
        actor: actor,
        memberId: memberId,
        memberName: memberName,
        title: title,
        items: items,
        startDate: startDate,
        endDate: endDate,
        generalNote: generalNote,
      );
    });
    return ok ? id : null;
  }

  /// Etkin planı ve kalemlerini günceller.
  Future<bool> saveChanges({
    required String planId,
    required String title,
    required List<SupplementPlanItem> items,
    required DateTime startDate,
    DateTime? endDate,
    String? generalNote,
  }) {
    return runAsActor(
      (_) => _repository.updatePlan(
        planId: planId,
        title: title,
        items: items,
        startDate: startDate,
        endDate: endDate,
        generalNote: generalNote,
      ),
    );
  }

  Future<bool> archive(String planId) =>
      runAsActor((_) => _repository.archive(planId));
}
