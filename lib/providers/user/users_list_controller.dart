// P-4.2 – P-4.4 – Kullanıcı yönetimi: sayfalı liste ve yönetici işlemleri
import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/app_user.dart';
import '../../models/enums.dart';
import '../../repositories/trainer_profile_repository.dart';
import '../../repositories/user_repository.dart';
import 'actor_mixin.dart';

/// Kullanıcı listesinin ekrandaki durumu.
class UsersListState {
  const UsersListState({
    required this.users,
    required this.hasMore,
    this.search = '',
    this.role,
    this.cursor,
    this.isLoadingMore = false,
  });

  final List<AppUser> users;
  final bool hasMore;
  final String search;

  /// Rol süzgeci; null ise tüm roller.
  final UserRole? role;
  final DocumentSnapshot<Map<String, dynamic>>? cursor;
  final bool isLoadingMore;
}

final usersListProvider =
    AsyncNotifierProvider<UsersListController, UsersListState>(
      UsersListController.new,
    );

class UsersListController extends AsyncNotifier<UsersListState> {
  @override
  Future<UsersListState> build() => _load(search: '', role: null);

  Future<UsersListState> _load({required String search, UserRole? role}) async {
    final page = await ref
        .read(userRepositoryProvider)
        .fetchUsers(search: search, role: role);
    return UsersListState(
      users: page.users,
      hasMore: page.hasMore,
      cursor: page.cursor,
      search: search,
      role: role,
    );
  }

  Future<void> _reload({required String search, UserRole? role}) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() => _load(search: search, role: role));
  }

  Future<void> setSearch(String search) =>
      _reload(search: search, role: state.value?.role);

  Future<void> setRole(UserRole? role) =>
      _reload(search: state.value?.search ?? '', role: role);

  Future<void> refresh() =>
      _reload(search: state.value?.search ?? '', role: state.value?.role);

  /// Listenin sonuna yaklaşıldığında sonraki sayfayı ekler.
  Future<void> loadMore() async {
    final current = state.value;
    if (current == null || !current.hasMore || current.isLoadingMore) return;
    state = AsyncData(_copy(current, isLoadingMore: true));
    try {
      final page = await ref
          .read(userRepositoryProvider)
          .fetchUsers(
            search: current.search,
            role: current.role,
            startAfter: current.cursor,
          );
      state = AsyncData(
        UsersListState(
          users: [...current.users, ...page.users],
          hasMore: page.hasMore,
          cursor: page.cursor,
          search: current.search,
          role: current.role,
        ),
      );
    } catch (error) {
      // Sonraki sayfa gelmezse eldeki liste ekranda kalır.
      state = AsyncData(_copy(current, isLoadingMore: false));
    }
  }

  UsersListState _copy(UsersListState s, {required bool isLoadingMore}) =>
      UsersListState(
        users: s.users,
        hasMore: s.hasMore,
        cursor: s.cursor,
        search: s.search,
        role: s.role,
        isLoadingMore: isLoadingMore,
      );
}

final userAdminControllerProvider =
    AsyncNotifierProvider<UserAdminController, void>(UserAdminController.new);

/// Platform yöneticisinin bir kullanıcı üzerindeki işlemleri.
class UserAdminController extends AsyncNotifier<void> with ActorActions {
  @override
  FutureOr<void> build() {
    keepActorAlive();
  }

  Future<bool> changeRole(AppUser target, UserRole newRole) {
    return _runAndRefresh((actor) {
      // P-4.4: antrenörün üyeye çevrilmesi antrenörlükten çıkarmadır; yaklaşan
      // randevu denetimi yapılır, profil ve öğrenci ilişkileri de kapatılır.
      // BR-USR-05
      if (target.role == UserRole.trainer && newRole == UserRole.member) {
        return ref
            .read(trainerProfileRepositoryProvider)
            .removeTrainer(
              actor: actor,
              trainer: target,
              byPlatformAdmin: true,
            );
      }
      return ref
          .read(userRepositoryProvider)
          .changeRole(actor: actor, target: target, newRole: newRole);
    });
  }

  Future<bool> setActive(AppUser target, {required bool isActive}) {
    return _runAndRefresh(
      (actor) => ref
          .read(userRepositoryProvider)
          .setActive(actor: actor, target: target, isActive: isActive),
    );
  }

  /// Liste canlı değildir; başarılı işlemden sonra yeniden yüklenir.
  Future<bool> _runAndRefresh(
    Future<void> Function(AppUser actor) action,
  ) async {
    final ok = await runAsActor(action);
    if (ok && ref.mounted) {
      await ref.read(usersListProvider.notifier).refresh();
    }
    return ok;
  }
}
