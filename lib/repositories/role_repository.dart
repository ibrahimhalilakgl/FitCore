// P-3.1 – `roles` koleksiyonunun veri erişimi
import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/constants/collections.dart';
import '../core/errors/failure_mapper.dart';
import '../models/role.dart';
import '../services/firebase_providers.dart';

final roleRepositoryProvider = Provider<RoleRepository>(
  (ref) => RoleRepository(ref.watch(firestoreProvider)),
);

class RoleRepository {
  RoleRepository(this._firestore, {AssetBundle? assets})
    : _assets = assets ?? rootBundle;

  /// Dört rolün varsayılan yetkilerini içeren dosya (docs/06, Bölüm 4.2).
  static const String seedAsset = 'assets/seed/roles.json';

  final FirebaseFirestore _firestore;
  final AssetBundle _assets;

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
