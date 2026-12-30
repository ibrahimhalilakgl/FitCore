// P-3.1, P-4.3 – `roles` koleksiyonunun veri erişimi
import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/constants/collections.dart';
import '../core/constants/permissions.dart';
import '../core/errors/app_failure.dart';
import '../core/errors/failure_mapper.dart';
import '../core/utils/user_rules.dart';
import '../models/app_user.dart';
import '../models/enums.dart';
import '../models/role.dart';
import '../services/firebase_providers.dart';
import 'audit_log_repository.dart';

final roleRepositoryProvider = Provider<RoleRepository>(
  (ref) => RoleRepository(
    ref.watch(firestoreProvider),
    auditLogs: ref.watch(auditLogRepositoryProvider),
  ),
);

class RoleRepository {
  RoleRepository(
    this._firestore, {
    AssetBundle? assets,
    AuditLogRepository? auditLogs,
  }) : _assets = assets ?? rootBundle,
       _auditLogs = auditLogs ?? AuditLogRepository(_firestore);

  /// Dört rolün varsayılan yetkilerini içeren dosya (docs/06, Bölüm 4.2).
  static const String seedAsset = 'assets/seed/roles.json';

  final FirebaseFirestore _firestore;
  final AssetBundle _assets;
  final AuditLogRepository _auditLogs;

  CollectionReference<Map<String, dynamic>> get _roles =>
      _firestore.collection(Collections.roles);

  /// Rol kaydını canlı dinler; kayıt yoksa null yayar. Yetkiler bu kayıttan
  /// okunduğu için yetki değişikliği arayüze anında yansır.
  Stream<Role?> watchRole(String roleCode) {
    return _roles
        .doc(roleCode)
        .snapshots()
        .map((snapshot) {
          final data = snapshot.data();
          return data == null ? null : Role.fromMap(snapshot.id, data);
        })
        .handleError((Object error) => throw mapFailure(error));
  }

  // P-4.3
  /// Dört rolü listeleme sırasıyla canlı dinler.
  Stream<List<Role>> watchRoles() {
    return _roles
        .orderBy('sortOrder')
        .snapshots()
        .map(
          (snapshot) => [
            for (final doc in snapshot.docs) Role.fromMap(doc.id, doc.data()),
          ],
        )
        .handleError((Object error) => throw mapFailure(error));
  }

  /// Bir rolün yetki listesini değiştirir. Değişiklik, eklenen ve kaldırılan
  /// yetkileri özetleyen işlem kaydıyla aynı toplu yazmadadır. Platform
  /// Yöneticisi rolü düzenlenemez ve platform yetkileri başka role
  /// verilemez; ikisini Security Rules da reddeder.
  // BR-USR-07, BR-USR-09, BR-USR-10
  Future<void> updatePermissions({
    required AppUser actor,
    required Role role,
    required List<String> permissions,
  }) async {
    if (role.id == UserRole.superAdmin.value) {
      throw const ValidationFailure(
        'Platform Yöneticisi rolünün yetkileri düzenlenemez.',
      );
    }
    if (permissions.any(Permissions.isPlatform)) {
      throw const ValidationFailure(
        'Platform yetkileri başka bir role verilemez.',
      );
    }
    // Liste, katalogdaki sırayla saklanır.
    final ordered = [
      for (final code in Permissions.all)
        if (permissions.contains(code)) code,
    ];
    try {
      final batch = _firestore.batch();
      batch.update(_roles.doc(role.id), {
        'permissions': ordered,
        'updatedBy': actor.id,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      _auditLogs.addToBatch(
        batch,
        actor: actor,
        action: AuditAction.rolePermissionsUpdated,
        targetType: Collections.roles,
        targetId: role.id,
        summary: permissionDiffSummary(role.name, role.permissions, ordered),
      );
      await batch.commit();
    } catch (error) {
      throw mapFailure(error);
    }
  }

  /// Rolün yetkilerini dosyadaki varsayılan listeye döndürür.
  Future<void> resetToDefault({
    required AppUser actor,
    required Role role,
  }) async {
    final defaults = await loadDefaultRoles();
    final target = defaults[role.id];
    if (target == null) throw const NotFoundFailure();
    await updatePermissions(
      actor: actor,
      role: role,
      permissions: target.permissions,
    );
  }

  /// `roles` koleksiyonunda en az bir kayıt var mı.
  Future<bool> rolesExist() async {
    try {
      final snapshot = await _roles.limit(1).get();
      return snapshot.docs.isNotEmpty;
    } catch (error) {
      throw mapFailure(error);
    }
  }

  /// Dosyadaki varsayılan rolleri okur: rol kodu → rol.
  Future<Map<String, Role>> loadDefaultRoles() async {
    final decoded =
        jsonDecode(await _assets.loadString(seedAsset)) as Map<String, dynamic>;
    return {
      for (final entry in decoded.entries)
        entry.key: Role.fromMap(entry.key, entry.value as Map<String, dynamic>),
    };
  }

  /// İlk kurulum: dört rolü tek toplu yazmayla yükler; biri yazılamazsa
  /// hiçbiri yazılmaz. Security Rules bunu yalnızca platform yöneticisine
  /// izin verir.
  Future<void> seedDefaultRoles() async {
    try {
      final roles = await loadDefaultRoles();
      final batch = _firestore.batch();
      for (final role in roles.values) {
        batch.set(_roles.doc(role.id), {
          ...role.toMap(),
          'createdAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }
      await batch.commit();
    } catch (error) {
      throw mapFailure(error);
    }
  }
}
