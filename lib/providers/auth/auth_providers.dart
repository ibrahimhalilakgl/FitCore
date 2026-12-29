// P-3.2, P-3.6 – Oturum durumu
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

// P-3.6
/// Giriş ekranında "hesabınız devre dışı bırakılmış" uyarısı gösterilsin mi.
/// Pasif hesabın oturumu kapatılırken açılır; kullanıcı yeniden giriş
/// denediğinde kapanır. Oturum kapandıktan sonra kullanıcı kaydı artık
/// okunamadığı için neden burada saklanır.
// BR-AUTH-03
final inactiveNoticeProvider = NotifierProvider<InactiveNotice, bool>(
  InactiveNotice.new,
);

class InactiveNotice extends Notifier<bool> {
  @override
  bool build() => false;

  void show() => state = true;

  void clear() => state = false;
}
