// P-2.6 – Firebase örneklerini sunan provider'lar
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Uygulamanın tamamı Firebase'e bu iki provider üzerinden ulaşır; hiçbir yer
/// `FirebaseAuth.instance` ya da `FirebaseFirestore.instance` yazmaz. Böylece
/// testlerde gerçek Firebase yerine sahte nesneler konabilir:
/// `firestoreProvider.overrideWithValue(FakeFirebaseFirestore())`.
final firebaseAuthProvider = Provider<FirebaseAuth>(
  (ref) => FirebaseAuth.instance,
);

final firestoreProvider = Provider<FirebaseFirestore>(
  (ref) => FirebaseFirestore.instance,
);
