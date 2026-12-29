// P-3.2 – Oturum durumu
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../services/auth_service.dart';

/// Firebase Authentication oturum durumu: oturum açıkken kullanıcı, kapalıyken
/// null. Kullanıcıya bağlı bütün provider'lar bunu izler; oturum kapandığında
/// hepsi yeniden kurulur ve önceki kullanıcının verisi bellekte kalmaz.
// BR-AUTH-06
final authStateProvider = StreamProvider<User?>(
  (ref) => ref.watch(authServiceProvider).authStateChanges(),
);
