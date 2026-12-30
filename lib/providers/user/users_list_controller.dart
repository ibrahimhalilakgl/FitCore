// P-4.2 – Kullanıcı yönetimi: sayfalı liste ve yönetici işlemleri
import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/errors/failure_mapper.dart';
import '../../models/app_user.dart';
import '../../models/enums.dart';
import '../../repositories/user_repository.dart';
import 'user_providers.dart';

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
class UserAdminController extends AsyncNotifier<void> {
  @override
  FutureOr<void> build() {}

  Future<bool> changeRole(AppUser target, UserRole newRole) {
    return _run(
      (actor) => ref
          .read(userRepositoryProvider)
          .changeRole(actor: actor, target: target, newRole: newRole),
    );
  }

  Future<bool> setActive(AppUser target, {required bool isActive}) {
    return _run(
      (actor) => ref
          .read(userRepositoryProvider)
          .setActive(actor: actor, target: target, isActive: isActive),
    );
  }

  Future<bool> _run(Future<void> Function(AppUser actor) action) async {
    final actor = ref.read(currentUserProvider).value;
    if (actor == null) return false;
    state = const AsyncLoading();
    try {
      await action(actor);
      if (ref.mounted) {
        state = const AsyncData(null);
        // Liste canlı değildir; işlemden sonra yeniden yüklenir.
        await ref.read(usersListProvider.notifier).refresh();
      }
      return true;
    } catch (error, stackTrace) {
      if (ref.mounted) state = AsyncError(mapFailure(error), stackTrace);
      return false;
    }
  }
}
