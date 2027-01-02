# Test Raporu

| | |
|---|---|
| **Doküman sürümü** | 1.0 |
| **Son güncelleme** | 2027-01-02 |
| **Dayandığı dokümanlar** | `prompts/14-testing.md`, `02`, `06` Bölüm 9, modül dokümanlarının "Test senaryoları" bölümleri, `prompts/prompt-log.md` |

Bu raporda "Geçti" yalnızca gerçekten çalıştırılıp geçen test için yazılır. Yapay zekâ aracının uygulama üzerinde elle denemediği her madde "Denenmedi" olarak bırakılmıştır.

## 1. Özet

| Denetim | Sonuç (2 Ocak 2027) |
|---|---|
| `flutter analyze` | 0 sorun |
| `flutter test` | 675 testin tamamı geçti (107 test dosyası) |
| Kural testleri (`cd firestore-tests && npm test`, Firestore emülatörü) | 98 testin tamamı geçti (6 dosya) |
| Kabul kriterleri | 202 kriter; 165 tanesi otomatik doğrulanıyor ve hepsinin testi var; 37 tanesi yalnızca elle ya da komutla doğrulanır |
| Kural testi kataloğu (`06`, Bölüm 9) | RT-01 – RT-25'in hepsinin testi var |
| İş kuralı işaretleri | 133 iş kuralından 126 tanesinin kodda `// BR-…` işareti var; kalan 7 tanesi yapılmayan ikinci öncelikli işlere aittir |
| Doküman ve kod tutarlılığı | Dokuz karşılaştırmanın sekizinde fark yok; birinde fark var ve öğrencinin kararını bekliyor (Bölüm 6) |
| Elle testler | Öğrenci 2 Ocak 2027'de başladı; ilk bulgu G-093'te düzeltildi (Bölüm 5). Liste Bölüm 8'dedir |
| Hata ayıklama derlemesi (`flutter build apk --debug`) | 1 Ocak 2027'de üretildi |
| Yayın derlemesi (`flutter build apk --release`) | 2 Ocak 2027'de üretildi (G-093 düzeltmesiyle yeniden derlendi): `build/app/outputs/flutter-apk/app-release.apk`, 76,5 MB |

Otomatik testlerin sınırı: Flutter testlerindeki sahte veritabanı Security Rules uygulamaz; bu yüzden uygulamanın her kümedeki gerçek yazma ve sorguları ayrıca emülatörde kurallara karşı denenir (`firestore-tests/tests/05-app-flows.test.js`). Emülatör bileşik dizin istemez; dizinlerin doğruluğu yalnızca gerçek Firebase projesinde görülür. Ekran testleri çizimin görüntüsünü denetlemez; grafikli ekranlar ayrıca görüntü üretilerek gözle incelendi (G-076, G-086, G-087).

## 2. Kabul kriterleri

### Küme 01 – Proje kurulumu

| Kriter | Doğrulama | Test dosyası | Durum |
|---|---|---|---|
| AC-1.1 | komut | — | Denenmedi |
| AC-1.2 | elle | — | Denenmedi |
| AC-1.3 | elle | — | Denenmedi |
| AC-1.4 | birim testi | `test/unit/core/constants_test.dart` | Geçti |
| AC-1.5 | elle | — | Denenmedi |
| AC-1.6 | birim testi | `test/unit/core/validators_test.dart` | Geçti |
| AC-1.7 | birim testi | `test/unit/core/validators_test.dart` | Geçti |
| AC-1.8 | birim testi | `test/unit/core/validators_test.dart` | Geçti |
| AC-1.9 | birim testi | `test/unit/core/validators_test.dart` | Geçti |
| AC-1.10 | birim testi | `test/unit/core/formatters_test.dart` | Geçti |
| AC-1.11 | birim testi | `test/unit/core/failure_mapper_test.dart` | Geçti |
| AC-1.12 | widget testi | `test/widget/common/async_value_view_test.dart` | Geçti |
| AC-1.13 | widget testi | `test/widget/common/permission_gate_test.dart` | Geçti |
| AC-1.14 | birim testi | `test/unit/core/app_theme_test.dart` | Geçti |
| AC-1.15 | elle | — | Denenmedi |
| AC-1.16 | birim testi | `test/unit/core/validators_test.dart` | Geçti |
| AC-1.17 | widget testi | `test/widget/common/empty_state_test.dart`<br>`test/widget/common/error_state_test.dart`<br>`test/widget/common/status_chip_test.dart` | Geçti |

### Küme 02 – Veri katmanı ve güvenlik kuralları

| Kriter | Doğrulama | Test dosyası | Durum |
|---|---|---|---|
| AC-2.1 | birim testi | `test/unit/models/membership_models_test.dart`<br>`test/unit/models/trainer_models_test.dart`<br>`test/unit/models/training_models_test.dart`<br>`test/unit/models/user_gym_models_test.dart` | Geçti |
| AC-2.2 | birim testi | `test/unit/models/membership_models_test.dart`<br>`test/unit/models/trainer_models_test.dart`<br>`test/unit/models/training_models_test.dart`<br>`test/unit/models/user_gym_models_test.dart` | Geçti |
| AC-2.3 | birim testi | `test/unit/models/membership_models_test.dart`<br>`test/unit/models/trainer_models_test.dart`<br>`test/unit/models/training_models_test.dart`<br>`test/unit/models/user_gym_models_test.dart` | Geçti |
| AC-2.4 | birim testi | `test/unit/models/enums_test.dart` | Geçti |
| AC-2.5 | birim testi | `test/unit/models/gym_settings_test.dart` | Geçti |
| AC-2.6 | birim testi | `test/unit/models/build_id_test.dart` | Geçti |
| AC-2.7 | birim testi | `test/repositories/batch_helpers_test.dart` | Geçti |
| AC-2.8 | kural testi | `firestore-tests/tests/04-training-notifications.test.js` | Geçti |
| AC-2.9 | kural testi | `firestore-tests/tests/01-users-roles-gyms.test.js`<br>`firestore-tests/tests/02-membership-visits.test.js` | Geçti |
| AC-2.10 | kural testi | `firestore-tests/tests/01-users-roles-gyms.test.js` | Geçti |
| AC-2.11 | birim testi | `test/unit/seed/seed_data_test.dart` | Geçti |
| AC-2.12 | elle | — | Denenmedi |
| AC-2.13 | elle | — | Denenmedi |
| AC-2.14 | elle | — | Denenmedi |

### Küme 03 – Kimlik doğrulama ve yönlendirme

| Kriter | Doğrulama | Test dosyası | Durum |
|---|---|---|---|
| AC-3.1 | birim testi, elle | `test/repositories/auth_repositories_test.dart`<br>`test/unit/auth/auth_controller_test.dart`<br>`test/widget/auth/auth_forms_test.dart` | Geçti (otomatik); elle denenmedi |
| AC-3.2 | elle | — | Denenmedi |
| AC-3.3 | widget testi | `test/widget/auth/auth_forms_test.dart` | Geçti |
| AC-3.4 | elle | — | Denenmedi |
| AC-3.5 | elle | — | Denenmedi |
| AC-3.6 | elle | — | Denenmedi |
| AC-3.7 | elle | — | Denenmedi |
| AC-3.8 | widget testi, elle | `test/widget/auth/app_session_test.dart` | Geçti (otomatik); elle denenmedi |
| AC-3.9 | birim testi | `test/unit/auth/route_guard_test.dart` | Geçti |
| AC-3.10 | birim testi | `test/unit/auth/permissions_provider_test.dart` | Geçti |
| AC-3.11 | birim testi | `test/repositories/auth_repositories_test.dart`<br>`test/unit/auth/auth_service_test.dart` | Geçti |
| AC-3.12 | birim testi, elle | `test/unit/auth/navigation_test.dart`<br>`test/widget/auth/app_session_test.dart` | Geçti (otomatik); elle denenmedi |
| AC-3.13 | birim testi | `test/unit/auth/routes_test.dart` | Geçti |
| AC-3.14 | widget testi, elle | `test/widget/auth/app_session_test.dart` | Geçti (otomatik); elle denenmedi |
| AC-3.15 | elle | — | Denenmedi |
| AC-3.16 | birim testi, widget testi | `test/unit/auth/theme_mode_test.dart`<br>`test/widget/auth/app_session_test.dart` | Geçti |
| AC-3.17 | birim testi, kural testi, elle | `firestore-tests/tests/05-app-flows.test.js`<br>`test/unit/auth/user_snapshot_filter_test.dart` | Geçti (otomatik); elle denenmedi |
| AC-3.18 | widget testi | `test/widget/auth/app_session_test.dart` | Geçti |

### Küme 04 – Kullanıcı ve rol yönetimi

| Kriter | Doğrulama | Test dosyası | Durum |
|---|---|---|---|
| AC-4.1 | elle | — | Denenmedi |
| AC-4.2 | widget testi | `test/widget/user/profile_form_test.dart` | Geçti |
| AC-4.3 | birim testi | `test/unit/user/user_rules_test.dart` | Geçti |
| AC-4.4 | elle | — | Denenmedi |
| AC-4.5 | widget testi | `test/widget/user/users_screen_test.dart` | Geçti |
| AC-4.6 | elle | — | Denenmedi |
| AC-4.7 | birim testi | `test/unit/user/role_permissions_test.dart` | Geçti |
| AC-4.8 | elle | — | Denenmedi |
| AC-4.9 | widget testi | `test/widget/user/roles_screen_test.dart` | Geçti |
| AC-4.10 | birim testi | `test/unit/user/role_permissions_test.dart` | Geçti |
| AC-4.11 | birim testi | `test/repositories/trainer_profile_repository_test.dart` | Geçti |
| AC-4.12 | birim testi | `test/repositories/trainer_profile_repository_test.dart` | Geçti |
| AC-4.13 | birim testi | `test/repositories/trainer_profile_repository_test.dart` | Geçti |
| AC-4.14 | birim testi | `test/repositories/user_admin_repository_test.dart` | Geçti |
| AC-4.15 | kural testi | `firestore-tests/tests/01-users-roles-gyms.test.js` | Geçti |

### Küme 05 – Salon yönetimi

| Kriter | Doğrulama | Test dosyası | Durum |
|---|---|---|---|
| AC-5.1 | elle | — | Denenmedi |
| AC-5.2 | widget testi | `test/widget/gym/gym_application_form_test.dart` | Geçti |
| AC-5.3 | birim testi | `test/unit/gym/gym_application_repository_test.dart` | Geçti |
| AC-5.4 | birim testi | `test/unit/gym/gym_review_repository_test.dart` | Geçti |
| AC-5.5 | elle | — | Denenmedi |
| AC-5.6 | widget testi, elle | `test/unit/gym/gym_review_repository_test.dart`<br>`test/widget/gym/gym_applications_screen_test.dart` | Geçti (otomatik); elle denenmedi |
| AC-5.7 | birim testi | `test/unit/gym/gym_review_repository_test.dart` | Geçti |
| AC-5.8 | birim testi | `test/unit/gym/gym_settings_rules_test.dart` | Geçti |
| AC-5.9 | widget testi | `test/unit/gym/gym_settings_rules_test.dart`<br>`test/widget/gym/gym_settings_screen_test.dart` | Geçti |
| AC-5.10 | widget testi, elle | `test/widget/gym/gym_settings_screen_test.dart` | Geçti (otomatik); elle denenmedi |
| AC-5.11 | elle | — | Denenmedi |
| AC-5.12 | widget testi | `test/widget/gym/gym_detail_screen_test.dart` | Geçti |
| AC-5.13 | birim testi | `test/unit/gym/gym_list_test.dart`<br>`test/unit/gym/gyms_admin_test.dart` | Geçti |
| AC-5.14 | kural testi | `firestore-tests/tests/05-app-flows.test.js` | Geçti |

### Küme 06 – Üyelik ve ödeme

| Kriter | Doğrulama | Test dosyası | Durum |
|---|---|---|---|
| AC-6.1 | birim testi | `test/unit/membership/membership_utils_test.dart` | Geçti |
| AC-6.2 | birim testi | `test/unit/membership/membership_utils_test.dart` | Geçti |
| AC-6.3 | birim testi | `test/unit/membership/membership_utils_test.dart`<br>`test/widget/membership/membership_screen_test.dart` | Geçti |
| AC-6.4 | birim testi | `test/unit/membership/membership_actions_test.dart`<br>`test/unit/membership/membership_utils_test.dart` | Geçti |
| AC-6.5 | birim testi | `test/unit/membership/membership_utils_test.dart` | Geçti |
| AC-6.6 | birim testi | `test/unit/membership/membership_grant_test.dart`<br>`test/unit/membership/membership_utils_test.dart` | Geçti |
| AC-6.7 | birim testi | `test/unit/membership/membership_grant_test.dart`<br>`test/unit/membership/membership_package_repository_test.dart`<br>`test/widget/membership/membership_form_test.dart`<br>`test/widget/membership/packages_screen_test.dart` | Geçti |
| AC-6.8 | birim testi | `test/unit/membership/membership_grant_test.dart` | Geçti |
| AC-6.9 | widget testi | `test/widget/membership/membership_form_test.dart` | Geçti |
| AC-6.10 | birim testi, elle | `test/unit/membership/membership_grant_test.dart` | Geçti (otomatik); elle denenmedi |
| AC-6.11 | birim testi | `test/unit/membership/membership_actions_test.dart`<br>`test/widget/membership/member_detail_screen_test.dart` | Geçti |
| AC-6.12 | widget testi, elle | `test/unit/membership/membership_actions_test.dart`<br>`test/widget/membership/member_detail_screen_test.dart` | Geçti (otomatik); elle denenmedi |
| AC-6.13 | birim testi, widget testi, elle | `test/unit/membership/payment_repository_test.dart`<br>`test/widget/membership/member_payments_test.dart` | Geçti (otomatik); elle denenmedi |
| AC-6.14 | birim testi | `test/unit/membership/membership_repository_test.dart`<br>`test/widget/membership/members_screen_test.dart` | Geçti |
| AC-6.15 | birim testi | `test/unit/membership/membership_actions_test.dart`<br>`test/widget/membership/member_detail_screen_test.dart` | Geçti |
| AC-6.16 | birim testi | `test/unit/membership/member_rows_test.dart`<br>`test/widget/membership/members_screen_test.dart` | Geçti |
| AC-6.17 | widget testi, elle | `test/widget/membership/membership_screen_test.dart` | Geçti (otomatik); elle denenmedi |
| AC-6.18 | kural testi | `firestore-tests/tests/02-membership-visits.test.js`<br>`firestore-tests/tests/05-app-flows.test.js` | Geçti |

### Küme 07 – Giriş-çıkış

| Kriter | Doğrulama | Test dosyası | Durum |
|---|---|---|---|
| AC-7.1 | birim testi | `test/unit/visit/visit_utils_test.dart` | Geçti |
| AC-7.2 | birim testi | `test/unit/visit/visit_utils_test.dart` | Geçti |
| AC-7.3 | birim testi, widget testi | `test/unit/visit/visit_utils_test.dart`<br>`test/widget/visit/check_in_screen_test.dart` | Geçti |
| AC-7.4 | birim testi, widget testi | `test/unit/visit/visit_utils_test.dart`<br>`test/widget/visit/check_in_screen_test.dart` | Geçti |
| AC-7.5 | birim testi, widget testi | `test/unit/visit/visit_utils_test.dart`<br>`test/widget/visit/check_in_screen_test.dart` | Geçti |
| AC-7.6 | birim testi, widget testi | `test/unit/visit/visit_utils_test.dart`<br>`test/widget/visit/check_in_screen_test.dart` | Geçti |
| AC-7.7 | birim testi | `test/unit/visit/gym_visit_repository_test.dart`<br>`test/widget/visit/member_recent_visits_test.dart` | Geçti |
| AC-7.8 | widget testi, elle | `test/widget/visit/check_in_screen_test.dart` | Geçti (otomatik); elle denenmedi |
| AC-7.9 | birim testi, widget testi | `test/unit/visit/scan_debouncer_test.dart`<br>`test/widget/visit/check_in_screen_test.dart` | Geçti |
| AC-7.10 | widget testi, elle | `test/widget/visit/check_in_screen_test.dart` | Geçti (otomatik); elle denenmedi |
| AC-7.11 | elle | — | Denenmedi |
| AC-7.12 | widget testi (açıklama ve bağlantı), elle (gerçek izin penceresi) | — | Denenmedi |
| AC-7.13 | kural testi | `firestore-tests/tests/02-membership-visits.test.js`<br>`firestore-tests/tests/05-app-flows.test.js` | Geçti |
| AC-7.14 | widget testi | `test/widget/visit/qr_screen_test.dart` | Geçti |

### Küme 08 – Antrenör ve randevu

| Kriter | Doğrulama | Test dosyası | Durum |
|---|---|---|---|
| AC-8.1 | birim testi | `test/unit/appointment/slot_utils_test.dart` | Geçti |
| AC-8.2 | birim testi | `test/unit/appointment/slot_utils_test.dart`<br>`test/unit/appointment/trainer_browse_test.dart` | Geçti |
| AC-8.3 | birim testi | `test/unit/appointment/slot_utils_test.dart` | Geçti |
| AC-8.4 | birim testi | `test/unit/appointment/availability_test.dart`<br>`test/unit/appointment/slot_utils_test.dart`<br>`test/widget/appointment/availability_screen_test.dart` | Geçti |
| AC-8.5 | birim testi | `test/unit/appointment/slot_utils_test.dart` | Geçti |
| AC-8.6 | birim testi | `test/unit/appointment/slot_utils_test.dart` | Geçti |
| AC-8.7 | birim testi | `test/unit/appointment/appointment_request_test.dart`<br>`test/widget/appointment/booking_test.dart` | Geçti |
| AC-8.8 | birim testi | `test/unit/appointment/appointment_request_test.dart`<br>`test/widget/appointment/booking_test.dart` | Geçti |
| AC-8.9 | elle | — | Denenmedi |
| AC-8.10 | birim testi | `test/unit/appointment/trainer_actions_test.dart`<br>`test/widget/appointment/trainer_appointments_screen_test.dart` | Geçti |
| AC-8.11 | birim testi | `test/unit/appointment/member_cancel_test.dart`<br>`test/unit/appointment/trainer_actions_test.dart`<br>`test/widget/appointment/member_appointments_screen_test.dart`<br>`test/widget/appointment/trainer_appointments_screen_test.dart` | Geçti |
| AC-8.12 | widget testi, elle | `test/widget/appointment/trainer_browse_test.dart` | Geçti (otomatik); elle denenmedi |
| AC-8.13 | birim testi, widget testi, elle | `test/unit/appointment/member_cancel_test.dart`<br>`test/widget/appointment/member_appointments_screen_test.dart` | Geçti (otomatik); elle denenmedi |
| AC-8.14 | birim testi, widget testi, elle | `test/unit/appointment/trainer_actions_test.dart`<br>`test/widget/appointment/trainer_appointments_screen_test.dart` | Geçti (otomatik); elle denenmedi |
| AC-8.15 | birim testi, widget testi, elle | `test/unit/appointment/trainer_client_repository_test.dart`<br>`test/widget/appointment/clients_test.dart` | Geçti (otomatik); elle denenmedi |
| AC-8.16 | kural testi | `firestore-tests/tests/03-trainers-appointments.test.js`<br>`firestore-tests/tests/05-app-flows.test.js` | Geçti |
| AC-8.17 | birim testi, widget testi | `test/unit/appointment/availability_test.dart`<br>`test/widget/appointment/availability_screen_test.dart` | Geçti |
| AC-8.18 | birim testi, widget testi | `test/unit/appointment/trainer_browse_test.dart`<br>`test/widget/appointment/trainer_browse_test.dart` | Geçti |

### Küme 09 – Antrenman

| Kriter | Doğrulama | Test dosyası | Durum |
|---|---|---|---|
| AC-9.1 | birim testi | `test/unit/workout/program_rules_test.dart` | Geçti |
| AC-9.2 | birim testi | `test/unit/workout/program_rules_test.dart` | Geçti |
| AC-9.3 | birim testi | `test/unit/workout/catalog_test.dart` | Geçti |
| AC-9.4 | birim testi | `test/unit/workout/workout_program_repository_test.dart` | Geçti |
| AC-9.5 | birim testi | `test/unit/workout/workout_program_repository_test.dart` | Geçti |
| AC-9.6 | elle | — | Denenmedi |
| AC-9.7 | elle | — | Denenmedi |
| AC-9.8 | widget testi | `test/widget/workout/catalog_screen_test.dart` | Geçti |
| AC-9.9 | widget testi, elle | `test/widget/workout/member_program_screen_test.dart` | Geçti (otomatik); elle denenmedi |
| AC-9.10 | widget testi | `test/widget/workout/program_editor_test.dart` | Geçti |
| AC-9.11 | widget testi, elle | `test/widget/workout/member_program_screen_test.dart` | Geçti (otomatik); elle denenmedi |
| AC-9.12 | birim testi | `test/unit/workout/catalog_test.dart`<br>`test/widget/workout/catalog_screen_test.dart` | Geçti |
| AC-9.13 | kural testi | `firestore-tests/tests/04-training-notifications.test.js`<br>`firestore-tests/tests/05-app-flows.test.js` | Geçti |
| AC-9.14 | widget testi | `test/widget/workout/program_editor_test.dart` | Geçti |

### Küme 10 – Takviye

| Kriter | Doğrulama | Test dosyası | Durum |
|---|---|---|---|
| AC-10.1 | birim testi | `test/unit/supplement/supplement_plan_test.dart` | Geçti |
| AC-10.2 | birim testi | `test/unit/supplement/supplement_plan_test.dart` | Geçti |
| AC-10.3 | birim testi | `test/unit/supplement/supplement_plan_test.dart` | Geçti |
| AC-10.4 | birim testi | `test/unit/supplement/supplement_plan_test.dart` | Geçti |
| AC-10.5 | widget testi | `test/widget/supplement/supplement_plan_editor_test.dart` | Geçti |
| AC-10.6 | elle | — | Denenmedi |
| AC-10.7 | widget testi, elle | `test/widget/supplement/member_supplement_plan_test.dart` | Geçti (otomatik); elle denenmedi |
| AC-10.8 | widget testi, elle | `test/widget/supplement/member_supplement_plan_test.dart` | Geçti (otomatik); elle denenmedi |
| AC-10.9 | widget testi | `test/widget/supplement/member_supplement_plan_test.dart`<br>`test/widget/supplement/supplement_plan_editor_test.dart` | Geçti |
| AC-10.10 | widget testi, elle | `test/widget/supplement/member_supplement_plan_test.dart` | Geçti (otomatik); elle denenmedi |
| AC-10.11 | kural testi | `firestore-tests/tests/04-training-notifications.test.js`<br>`firestore-tests/tests/05-app-flows.test.js` | Geçti |

### Küme 11 – Vücut ölçümü

| Kriter | Doğrulama | Test dosyası | Durum |
|---|---|---|---|
| AC-11.1 | birim testi | `test/unit/measurement/measurement_test.dart` | Geçti |
| AC-11.2 | birim testi | `test/unit/measurement/measurement_test.dart` | Geçti |
| AC-11.3 | birim testi | `test/unit/measurement/measurement_test.dart` | Geçti |
| AC-11.4 | widget testi | `test/unit/measurement/measurement_test.dart`<br>`test/widget/measurement/measurement_form_test.dart` | Geçti |
| AC-11.5 | widget testi | `test/widget/measurement/measurement_form_test.dart` | Geçti |
| AC-11.6 | widget testi, elle | `test/widget/measurement/measurement_screens_test.dart`<br>`test/widget/measurement/measurement_view_test.dart` | Geçti (otomatik); elle denenmedi |
| AC-11.7 | widget testi, elle | `test/unit/measurement/measurement_test.dart`<br>`test/widget/measurement/measurement_view_test.dart` | Geçti (otomatik); elle denenmedi |
| AC-11.8 | widget testi | `test/widget/measurement/measurement_view_test.dart` | Geçti |
| AC-11.9 | widget testi, elle | `test/widget/measurement/measurement_screens_test.dart`<br>`test/widget/measurement/measurement_view_test.dart` | Geçti (otomatik); elle denenmedi |
| AC-11.10 | widget testi, kural testi, elle | `firestore-tests/tests/05-app-flows.test.js`<br>`test/widget/measurement/measurement_screens_test.dart` | Geçti (otomatik); elle denenmedi |
| AC-11.11 | kural testi | `firestore-tests/tests/04-training-notifications.test.js`<br>`firestore-tests/tests/05-app-flows.test.js` | Geçti |

### Küme 12 – Bildirim ve duyuru

| Kriter | Doğrulama | Test dosyası | Durum |
|---|---|---|---|
| AC-12.1 | birim testi | `test/unit/notification/notification_texts_test.dart` | Geçti |
| AC-12.2 | birim testi | `test/unit/notification/announcement_test.dart` | Geçti |
| AC-12.3 | birim testi | `test/unit/notification/announcement_test.dart`<br>`test/widget/notification/announcements_screen_test.dart` | Geçti |
| AC-12.4 | birim testi | `test/unit/notification/notification_repository_test.dart` | Geçti |
| AC-12.5 | widget testi, elle | `test/widget/notification/notifications_screen_test.dart` | Geçti (otomatik); elle denenmedi |
| AC-12.6 | widget testi, elle | `test/widget/notification/notifications_screen_test.dart` | Geçti (otomatik); elle denenmedi |
| AC-12.7 | widget testi, elle | `test/widget/notification/notifications_screen_test.dart` | Geçti (otomatik); elle denenmedi |
| AC-12.8 | widget testi, elle | `test/widget/notification/announcements_screen_test.dart` | Geçti (otomatik); elle denenmedi |
| AC-12.9 | kural testi, elle | `firestore-tests/tests/05-app-flows.test.js` | Geçti (otomatik); elle denenmedi |
| AC-12.10 | birim testi, kural testi, elle | `firestore-tests/tests/05-app-flows.test.js`<br>`test/unit/notification/notification_events_test.dart` | Geçti (otomatik); elle denenmedi |
| AC-12.11 | kural testi | `firestore-tests/tests/04-training-notifications.test.js`<br>`firestore-tests/tests/05-app-flows.test.js` | Geçti |

### Küme 13 – Ana sayfa ve raporlama

| Kriter | Doğrulama | Test dosyası | Durum |
|---|---|---|---|
| AC-13.1 | birim testi | `test/unit/dashboard/dashboard_queries_test.dart`<br>`test/unit/dashboard/report_calculations_test.dart` | Geçti |
| AC-13.2 | birim testi | `test/unit/dashboard/dashboard_queries_test.dart`<br>`test/unit/dashboard/report_calculations_test.dart` | Geçti |
| AC-13.3 | birim testi | `test/unit/dashboard/dashboard_queries_test.dart`<br>`test/unit/dashboard/report_calculations_test.dart` | Geçti |
| AC-13.4 | birim testi | `test/unit/dashboard/report_calculations_test.dart` | Geçti |
| AC-13.5 | birim testi | `test/unit/dashboard/report_calculations_test.dart` | Geçti |
| AC-13.6 | widget testi | `test/widget/dashboard/admin_home_test.dart`<br>`test/widget/dashboard/gym_home_test.dart`<br>`test/widget/dashboard/member_home_test.dart`<br>`test/widget/dashboard/reports_test.dart`<br>`test/widget/dashboard/trainer_home_test.dart` | Geçti |
| AC-13.7 | widget testi | `test/widget/dashboard/member_home_test.dart` | Geçti |
| AC-13.8 | elle | — | Denenmedi |
| AC-13.9 | widget testi, elle | `test/widget/dashboard/member_home_test.dart` | Geçti (otomatik); elle denenmedi |
| AC-13.10 | widget testi, elle | `test/widget/dashboard/gym_home_test.dart` | Geçti (otomatik); elle denenmedi |
| AC-13.11 | widget testi, elle | `test/widget/dashboard/gym_home_test.dart` | Geçti (otomatik); elle denenmedi |
| AC-13.12 | widget testi, elle | `test/widget/dashboard/reports_test.dart` | Geçti (otomatik); elle denenmedi |
| AC-13.13 | widget testi, elle | `test/widget/dashboard/admin_home_test.dart` | Geçti (otomatik); elle denenmedi |
| AC-13.14 | widget testi, elle | `test/widget/dashboard/trainer_home_test.dart` | Geçti (otomatik); elle denenmedi |
| AC-13.15 | widget testi, elle | `test/widget/dashboard/admin_home_test.dart`<br>`test/widget/dashboard/gym_home_test.dart`<br>`test/widget/dashboard/member_home_test.dart`<br>`test/widget/dashboard/reports_test.dart`<br>`test/widget/dashboard/trainer_home_test.dart` | Geçti (otomatik); elle denenmedi |
| AC-13.16 | birim testi, elle | `test/unit/dashboard/router_coverage_test.dart` | Geçti (otomatik); elle denenmedi |
| AC-13.17 | kural testi | `firestore-tests/tests/05-app-flows.test.js` | Geçti |

### Küme 14 – Test ve teslim

| Kriter | Doğrulama | Test dosyası | Durum |
|---|---|---|---|
| AC-14.1 | komut | — | Geçti (2 Ocak 2027: `flutter analyze` 0 sorun; `flutter test` 675 test; kural testleri 98 test) |
| AC-14.2 | elle | — | Geçti (denetim betiğiyle: 165 otomatik kriterin hepsinin testi var) |
| AC-14.3 | elle | — | Geçti (denetim betiğiyle: RT-01 – RT-25) |
| AC-14.4 | elle | — | Açık: bir fark öğrencinin kararını bekliyor (Bölüm 6) |
| AC-14.5 | elle | — | Geçti (denetim betiğiyle: 328 dosyanın hepsinde prompt numarası var) |
| AC-14.6 | elle | — | Denenmedi |
| AC-14.7 | elle, kural testi | `firestore-tests/tests/06-isolation.test.js` | Geçti (otomatik); elle denenmedi |
| AC-14.8 | elle | — | Geçti (bu doküman ve `traceability.md` yazıldı; `prompts/README.md` Bölüm 5 güncel) |
| AC-14.9 | elle | — | Denenmedi |
| AC-14.10 | elle | — | Kısmen: 2 Ocak 2027'de yayın APK'sı öğrencinin telefonuna (Android 14) kuruldu ve giriş ekranının açıldığı görüldü; G-093 düzeltmesini içeren yeni derleme üretildi, kurulumu ve denenmesi öğrencide |

## 3. Kural testleri (RT-01 – RT-25)

| Test | Dosya | Durum |
|---|---|---|
| RT-01 oturum açmamış istemci hiçbir koleksiyonu okuyamaz | `firestore-tests/tests/01-users-roles-gyms.test.js` | Geçti |
| RT-02 kayıt olurken users kaydına role: super_admin yazılamaz | `firestore-tests/tests/01-users-roles-gyms.test.js` | Geçti |
| RT-03 üye kendi role ya da isActive alanını güncelleyemez | `firestore-tests/tests/01-users-roles-gyms.test.js` | Geçti |
| RT-04 salon yöneticisi başka salondaki kullanıcıyı antrenör yapamaz | `firestore-tests/tests/01-users-roles-gyms.test.js` | Geçti |
| RT-05 salon yöneticisi üyesini gym_owner ya da super_admin yapamaz | `firestore-tests/tests/01-users-roles-gyms.test.js` | Geçti |
| RT-06 salon yöneticisi başka salonun üyelik, ödeme ve giriş kayıtlarını okuyamaz | `firestore-tests/tests/02-membership-visits.test.js` | Geçti |
| RT-07 üye başka üyenin üyeliğini okuyamaz ve kendine üyelik oluşturamaz | `firestore-tests/tests/02-membership-visits.test.js` | Geçti |
| RT-08 ödeme kaydı silinemez ve tutarı güncellenemez | `firestore-tests/tests/02-membership-visits.test.js` | Geçti |
| RT-09 süresi dolmuş, dondurulmuş ya da başka salona ait üyelikle giriş kaydı oluşturulamaz | `firestore-tests/tests/02-membership-visits.test.js` | Geçti |
| RT-10 üye başka bir üye adına randevu oluşturamaz | `firestore-tests/tests/03-trainers-appointments.test.js` | Geçti |
| RT-11 dolu bir antrenör saatine ikinci kilit kaydı oluşturulamaz | `firestore-tests/tests/03-trainers-appointments.test.js` | Geçti |
| RT-12 üye kendi randevusunu approved ya da completed yapamaz | `firestore-tests/tests/03-trainers-appointments.test.js` | Geçti |
| RT-13 antrenör başka antrenörün randevusunu güncelleyemez | `firestore-tests/tests/03-trainers-appointments.test.js` | Geçti |
| RT-14 üye iptal süresi geçtikten sonra randevusunu iptal edemez | `firestore-tests/tests/03-trainers-appointments.test.js` | Geçti |
| RT-15 antrenör ders saati gelmeden randevuyu completed yapamaz | `firestore-tests/tests/03-trainers-appointments.test.js` | Geçti |
| RT-16 antrenör öğrencisi olmayan üyenin ölçümünü, programını ve planını okuyamaz | `firestore-tests/tests/04-training-notifications.test.js` | Geçti |
| RT-16 öğrenci ilişkisi sonlanınca antrenörün erişimi de biter | `firestore-tests/tests/04-training-notifications.test.js` | Geçti |
| RT-17 salon yöneticisi bir üyenin ölçümünü, programını ve planını okuyamaz | `firestore-tests/tests/04-training-notifications.test.js` | Geçti |
| RT-18 tamamlanmamış randevuya ve aynı randevuya ikinci kez değerlendirme yazılamaz | `firestore-tests/tests/03-trainers-appointments.test.js` | Geçti |
| RT-19 antrenör ya da salon yöneticisi ortak kataloğa kayıt ekleyemez | `firestore-tests/tests/04-training-notifications.test.js` | Geçti |
| RT-20 kullanıcı başkasının bildirimini okuyamaz ve kendi bildiriminin metnini değiştiremez | `firestore-tests/tests/04-training-notifications.test.js` | Geçti |
| RT-21 işlem kaydı güncellenemez ve silinemez | `firestore-tests/tests/01-users-roles-gyms.test.js` | Geçti |
| RT-22 rol kaydı: yetkisiz güncelleme, super_admin rolü ve platform yetkisi ekleme reddedilir | `firestore-tests/tests/01-users-roles-gyms.test.js` | Geçti |
| RT-23 yetki rolden kaldırılınca o roldeki kullanıcı işlemi yapamaz | `firestore-tests/tests/01-users-roles-gyms.test.js` | Geçti |
| RT-24 pasifleştirilmiş kullanıcı kendi users kaydı dışında okuyamaz ve yazamaz | `firestore-tests/tests/01-users-roles-gyms.test.js` | Geçti |
| RT-25 kaydın gymId alanı başka bir salona çevrilemez | `firestore-tests/tests/02-membership-visits.test.js` | Geçti |

Bunlara ek olarak 72 olumlu ve yalıtım senaryosu vardır; adları rolle başlar ("Üye: …", "Antrenör: …", "Salon yöneticisi: …", "Platform yöneticisi: …").

## 4. İş kuralları ve test senaryoları

Modül dokümanlarındaki 133 iş kuralının 126 tanesi kodda `// BR-…` açıklamasıyla işaretlidir. İşareti olmayanlar:

| Kural | Açıklama | Neden |
|---|---|---|
| BR-AUTH-08 | Şifre değiştirmeden önce kullanıcı mevcut şifresiyle yeniden doğrulanır. | Yapılmayan ikinci öncelikli işe aittir |
| BR-VIS-09 | Kapasite dolmuşken girişte (Ö2) uyarı gösterilir: "Salon kapasitesi dolu ({n}/{kapasite}). Yine de giriş yapılsın mı?" Giriş engellenmez. | Yapılmayan ikinci öncelikli işe aittir |
| BR-VIS-10 | S35 açıldığında (Ö2), girişinin üzerinden 12 saat geçmiş ve çıkışı yapılmamış kayıtlar kapatılır: `checkOutAt = checkInAt + 12 saat`, `autoClosed = true`; sayaç buna göre azaltılır. | Yapılmayan ikinci öncelikli işe aittir |
| BR-GYM-12 | Salondan ayrılma (Ö2): etkin ya da dondurulmuş üyeliği veya bekleyen ya da onaylı, gelecekteki randevusu olan üye ayrılamaz. Ayrılırken üyenin etkin antrenör ilişkileri aynı toplu yazmada sonlandırılır. | Yapılmayan ikinci öncelikli işe aittir |
| BR-MSR-07 | Fark özeti (Ö2): seçilen metrik için ilk ve son ölçüm arasındaki fark; azalma ve artış işaretiyle gösterilir. Renkle iyi ya da kötü yorumu yapılmaz. | Yapılmayan ikinci öncelikli işe aittir |
| BR-APT-14 | Değerlendirme (Ö2) yalnızca `completed` randevu için, o randevunun üyesi tarafından, bir kez yapılır. Kaydın kimliği randevu kimliğidir. Değerlendirme, antrenöre `review_received` bildirimi oluşturur. | Yapılmayan ikinci öncelikli işe aittir |
| BR-WRK-11 | Antrenman kaydı (Ö2) yalnızca etkin programın bir günü için oluşturulur. Üye kendi kaydını düzenleyebilir ve silebilir. | Yapılmayan ikinci öncelikli işe aittir |

"Birim testi" ya da "Widget testi" ile başlayan 26 test senaryosunun 25 tanesi bir kabul kriteri testiyle karşılanır. Karşılanmayan:

- TC-MSR-03 (measurement.md): Birim testi: fark özeti (BR-MSR-07) — ikinci öncelikli P-11.4'e aittir; yapılmadı.

## 5. Bulunan hatalar ve düzeltmeleri

Geliştirme sırasında bulunan hatalar, sapmalar ve düzeltmeleri prompt günlüğünden (`prompts/prompt-log.md`) alınmıştır; ayrıntı ilgili kayıttadır. Tabloda günlük kaydında sorun, kusur, sapma, fark ya da düzeltme gerekçesi satırı bulunan kayıtlar yer alır.

| Kayıt | Konu | Bulunan sorun ve düzeltme |
|---|---|---|
| G-024 | Security Rules: yardımcılar, kullanıcı, rol ve salon (P-2.7) | (1) `users` profil güncellemesi ve `gym_applications` üzerindeki "kendi başvurusu" işlemleri ayrıca etkin hesap şartı arar; tablo bunu satırda yazmıyor ama Bölüm 2.6 pasif hesabın kendi `users` kaydını okumak dışında hiçbir şey yapamayacağını söylüyor. (2) `gym_applications` oluşturma ve yeniden gönderme isteğinde `applicantId` alanının istekte bulunan kullanıcıya eşit olması da aranır (tabloda yalnızca kayıt kimliği yazıyor). (3) Pasif kullanıcı kendi `users` kaydını okuyabilir; tablo "kendi kaydı" der, etkinlik şartı koymaz; kural da koymaz. Başka fark yok. |
| G-025 | Security Rules: üyelik, giriş, antrenör ve randevu (P-2.8) | (1) Üyenin randevu iptali `appointment.create` yetkisini arar; Bölüm 6.4 yalnızca "üye" der, yetki kataloğu ise bu yetkinin "kendi randevusunu iptal etme"yi kapsadığını söyler. (2) `trainer_clients` ve `appointments` kayıtlarını "kendi kaydı" olarak okumak ve `appointment_slots` ile `trainer_reviews` silmek için etkin hesap şartı aranır (Bölüm 2.6). (3) `trainer_profiles` (salon yöneticisi dalı) ve `trainer_availability` güncellemelerinde `gymId`, `userId` ve `trainerId` alanlarının değişmemesi aranır; tabloda yazmıyor, `docs/04` Bölüm 6'daki "salon, üye ve antrenör alanları sonradan değiştirilemez" kuralından geliyor. (4) Değerlendirme puanının tam sayı olması aranır (`docs/04` Bölüm 4.15). (5) Üyenin iptal süresi hem bekleyen hem onaylı randevuda uygulanır; Bölüm 6.4 "üyenin iptalinde" der ve ayrım yapmaz. Başka fark yok. |
| G-026 | Security Rules: antrenman, takviye, ölçüm, bildirim; dizinler (P-2.9) | (1) `notifications` okuma, güncelleme ve silme için etkin hesap şartı aranır (Bölüm 2.6). (2) `program_exercises` ve `workout_logs` güncellemesinde `gymId` ve `memberId` alanlarının, `body_measurements` güncellemesinde `memberId` yanında `recordedBy` alanının da değişmemesi aranır (`docs/04` Bölüm 6). (3) Bildirim gönderen kullanıcının bir salona bağlı olması aranır; salonsuz kullanıcı "aynı salonda" sayılmaz. Başka fark yok. |
| G-047 | Üyeler listesi (P-6.3) | İlk çalıştırmada iki ekran testi düştü. (1) Süzgeç çipleri yatay kaydırıldığı için test ekran dışındaki çipe dokunamıyordu; test, dokunmadan önce çipi görünür yapacak biçimde düzeltildi. (2) Toplu güncelleme testte tamamlanmıyordu. Araştırıldı: provider salon kaydını `Stream.first` ile okuyordu ve bu çağrı testin sahte saatinde bitmiyordu; teste gerçek zaman tanınınca tamamlandığı görüldü, yani uygulamada hata yoktu. Provider yine de, zaten açık olan salon akışını (`currentGymProvider`) kullanacak biçimde sadeleştirildi; böylece fazladan okuma da yapılmıyor. |
| G-048 | Üyelik verme ve yenileme (P-6.4) | Bir form testi ilk çalıştırmada düştü: test, ödeme yöntemi listesini yanlış türle arıyordu. Uygulama kodunda değişiklik gerekmedi; test düzeltildi. |
| G-052 | Uygulama akışlarının kural testleri (P-2.10, olumlu senaryolar) | Flutter testlerinde kullanılan sahte veritabanı (`fake_cloud_firestore`) Security Rules uygulamaz. Bu yüzden 373 Flutter testi geçse bile, uygulamanın gönderdiği bir kayıt gerçek Firebase'de kural tarafından reddedilebilirdi ve bu ancak elle denemede ortaya çıkardı. |
| G-053 | Kuralların ve dizinlerin yeniden yüklenmesi | 29 Aralık'taki yüklemeden sonra iki şey değişmişti: P-4.4'te platform yöneticisine `appointments` ve `trainer_clients` için verilen sınırlı erişim (kural değişikliği) ve iki yeni dizin (`appointments: gymId, trainerId, startAt`; `gyms: status, nameLower`). Yükleme yapılmadan şehir seçmeden salon listesi ve platform yöneticisinin antrenör çıkarması gerçek projede çalışmazdı. |
| G-055 | Giriş-çıkış deposu (P-7.2) | Kuralların girişi reddetmesi hâlinde mesajın çevrilmesi: çeviri işlevi (`checkInDenied`) test edildi, ama sahte veritabanı kural uygulamadığı için reddin kendisi Flutter testinde üretilemiyor. Reddin gerçekleştiği, emülatördeki RT-09 kural testiyle doğrulanır. |
| G-056 | QR kodum ve giriş geçmişi (P-7.3) | Bir test ilk çalıştırmada düştü: "Daha fazla göster" düğmesi test ekranının görünen alanının altında kaldığı için dokunuş ıskalıyordu; test, dokunmadan önce düğmeyi görünür yapacak biçimde düzeltildi. Ayrıca ilk yazdığım QR denetimi içeriği doğrulamıyordu (yalnızca bileşenin varlığına bakıyordu); kodun hangi içerikle çizildiğini doğrulayan denetimle değiştirildi. |
| G-061 | Randevu talebi ve çift randevu kilidi (P-8.4) | Bir ekran testi yerleşim hatasıyla düştü: S17'nin başlığında "Yeni öğrenci almıyor" etiketi adla aynı satırdaydı ve dar ekranda taşıyordu. Etiket adın altına alındı (uygulama kodu düzeltildi). |
| G-061 | Randevu talebi ve çift randevu kilidi (P-8.4) | İki üyenin aynı anda istemesi (AC-8.9) gerçek kurallar gerektirir; sahte veritabanı ikinci yazmayı reddetmez. Flutter testi, kilit varken ikinci talebin reddedildiğini doğrular; aynı andaki yarışı küme 02'deki RT kural testi (kilidin üzerine yazılamaması) ve öğrencinin iki cihazla yapacağı deneme doğrular. |
| G-069 | Program düzenleyici (P-9.3) | Küme 08'in bir testi düştü: öğrenci detayı artık Program sekmesiyle açıldığı için test "Randevular" sekmesine geçmeliydi ve sekme çubuğu yatay kaydırıldığı için önce sekmeyi görünür yapmalıydı. Test güncellendi; uygulama kodunda hata yoktu. |
| G-070 | Üyenin programı (P-9.4) | Bir ekran testi ilk çalıştırmada düştü: gün seçici yatay kaydırıldığı için test ikinci güne dokunamıyordu; test, dokunmadan önce çipi görünür yapacak biçimde düzeltildi. Ayrıca P-9.3'ün commit'inde yeniden deneme sırasında günlük kaydı iki kez eklenmişti; yinelenen kayıt ayrı bir commit'le kaldırıldı ve commit betiği aynı kaydı ikinci kez eklemeyecek biçimde düzeltildi. |
| G-073 | Takviye planı düzenleyici (P-10.3) | (1) Denetleyiciye yazılan `update` işlevi, Riverpod'un `AsyncNotifier` sınıfındaki aynı adlı işlevle çakıştı; derleme hatası verdi, işlev `saveChanges` olarak adlandırıldı. (2) Bir ekran testi iki kez düştü: "Whey Protein" metni hem plandaki kalemde hem seçicide, "Kreatin" metni hem kategori çipinde hem takviye satırında geçtiği için test hangi bileşene dokunacağını ayırt edemiyordu; test, katalog satırına türüyle dokunacak biçimde düzeltildi. Uygulama kodunda hata yoktu. |
| G-076 | Ortak ölçüm görünümü ve formu (P-11.2) | Testlerin tamamı ilk çalıştırmada geçtiği hâlde görüntü incelemesi iki kusur gösterdi: (1) dar ekranda dikey eksende tek bir değer yazıyordu (grafik paketinin kendi seçtiği aralık fazla genişti); aralık `axisStep` ile hesaplanır oldu, eksende yaklaşık dört yuvarlak değer yazıyor. (2) Son nokta grafiğin sağ kenarına yapışıyordu; sağda ve üstte boşluk bırakıldı. Bu iki kusuru ekran testleri yakalayamazdı; çünkü testler çizimin görüntüsünü değil, verilen değerleri denetler. (3) Dikey eksen aralığının (`axisStep`) birim testini ekleyen yama betiği yarıda kesildi ve bu fark edilmeden commit atıldı: `b52f667` commit'inde işlev vardı, testi yoktu. Test hemen ardından ayrı bir commit'le eklendi (`test(measurement): dikey eksen aralığı testi (P-11.2)`); geçmiş yeniden yazılmadı. |
| G-077 | Ölçüm ekranları (P-11.3) | Yazdığım iki ekran testi ilk çalıştırmada düştü: S26'nın ilişki sonlandığında "Bu üye artık öğrenciniz değil." gösterdiğini varsaymıştım; ekran (P-8.7'de yazılmıştı) hem hiç ilişki olmayan hem ilişkisi sonlanmış üye için "Bu üye öğrenciniz değil" gösteriyordu. Bu metin dokümanda tanımlı değildi; P-11.3 ise sonlanan ilişki için "Bu üye artık öğrenciniz değil." istiyor. Önce doküman güncellendi, sonra ekran iki durumu ayırt edecek biçimde değiştirildi. |
| G-078 | Bildirim metin şablonları (P-12.1) | (1) İki doküman çelişiyordu: `modules/notification.md` BR-NTF-02 şablonların `app_strings.dart` içinde durduğunu, `docs/03` Bölüm 3 ve P-12.1 ise `notification_texts.dart` içinde durduğunu söylüyordu. Mimari doküman ve prompt aynı dosyayı gösterdiği için modül dokümanı düzeltildi. (2) Koruma testi ilk hâlinde bütün `lib/` klasörünü tarıyordu ve `enums.dart` içindeki "Randevu iptal edildi" etiketine takıldı; bu bir bildirim başlığı değil, bildirim türünün adıdır. Tarama bildirim oluşturan katmanlarla sınırlandı. |
| G-079 | Bildirimler ekranı ve zil rozeti (P-12.2) | Sayfalama testi ilk çalıştırmada düştü: liste yalnızca ekrana sığan satırları çizdiği için 20 yerine 13 satır bulundu. Uygulamada kusur yoktu; testte ekran yükseltildi. |
| G-080 | Duyurular (P-12.3) | Bir ekran testi ilk çalıştırmada düştü: iğne simgesini erişilebilirlik etiketiyle arıyordu, test ortamında anlam ağacı kapalı olduğu için bulamadı. Test simgeyi doğrudan arayıp etiketini denetleyecek biçimde düzeltildi; uygulama kodunda değişiklik gerekmedi. |
| G-081 | Bildirim olayları denetimi (P-12.4) | "Kullanıcı antrenör yapıldı" olayı birim testinde doğru çalışıyordu ama gerçek kurallarda hiç çalışmayacaktı: `assignTrainer`, üyenin antrenör profilini kimliğiyle okuyordu. Daha önce antrenörlük yapmamış üyenin profil kaydı yoktur; okuma kuralı kaydın salonuna baktığı için var olmayan kaydı kimliğiyle okumak reddedilir. Yani bir üyeyi ilk kez antrenör yapmak "yetki yok" hatası verecek, bildirim de oluşmayacaktı. Kusur küme 04'te (P-4.4) yazılmıştı; o kümenin akışı emülatörde denenmediği için fark edilmemişti. Önce emülatörde kanıtlandı (kimlikle okuma reddedildi), sonra profil `gymId` ve `userId` içeren sorguyla aranacak biçimde düzeltildi; atama, çıkarma ve yeniden atama toplu yazmaları emülatörde kabul edildi. Aynı türden okuma var mı diye bütün repository'ler tarandı: kimlikle okunan diğer kayıtlar ya her zaman vardır (listeden seçilen kayıt, salon) ya da kuralı yalnızca kullanıcının kimliğine bakar (`gym_applications/{uid}`, kendi `users` kaydı). `removeTrainer` içindeki aynı okuma da sorguya çevrildi. |
| G-083 | Üye ana sayfası (P-13.2) | İki test ilk çalıştırmada düştü: kalan gün metnini yanlış tahmin etmiştim. Kalan gün tam güne yukarı yuvarlanır (BR-MBR-08); 20 gün sonraki günün sonunda biten üyelik "21 gün kaldı" yazar. Uygulama doğruydu; testin beklentisi düzeltildi. |
| G-084 | Antrenör ana sayfası (P-13.3) | Test dosyasında bir yerel değişken, dosyanın üstündeki aynı adlı değişkeni gölgeledi ve derleme hatası verdi; değişken yeniden adlandırıldı. |
| G-087 | Salon raporları (P-13.6) | Ekran testlerinin tamamı ilk çalıştırmada geçtiği hâlde görüntü incelemesi iki kusur gösterdi: (1) sayım grafiklerinde dikey eksen yarım adımlarla bölündüğü için eksende "1, 1, 0" yazıyordu; sayım grafiklerinde adım en az 1 oldu. (2) Çubuk grafiklerde tarih etiketleri çubuklarının altında değil, içeri kaymış duruyordu (etiket geniş bir kutuya konup grafiğin içine sığdırılıyordu); etiket artık çubuğunun tam altında, grafiğin sağında yarım etiket kadar yer ayrılıyor. Ayrıca eksen aralığı kuralı iyileştirildi: aralık, ekseni dörde en yakın sayıda parçaya bölen yuvarlak adım olarak seçiliyor (önceki kural çoğu zaman yalnızca iki çizgi veriyordu); ölçüm grafiği aynı işlevi kullandığı için o da yeniden görüntülenip kontrol edildi (düzeltme notu: bu kontrol `52acab9` commit'i atıldıktan hemen sonra yapıldı; kayıt yazılırken henüz yapılmamıştı. Sonuç: ölçüm grafiği değişiklikten etkilenmedi, 82–88 kg ve 72,4–72,8 kg aralıklarında ekseni doğru çiziyor). Geçici görüntü testindeki çift antrenör adı uygulamanın değil, test verisinin hatasıydı. |
| G-088 | Otomatik testlerin tamamlanması (P-14.1) | BR-APT-15 puan ortalamasının toplama sorgusuyla hesaplanmasını ister; P-13.1'de kayıtlar indirilip ortalama uygulamada alınıyordu. Toplama sorgusuna (ortalama ve sayım) çevrildi; birim testi ve emülatör testi geçti. Kısmen uygulanmış kurallar: BR-SUP-09 ve BR-APT-17'nin menü öğelerini gizleyen kısmı ile BR-GYM-13'ün menü ve üye ana sayfası kartı kısmı uygulanmıştır; S26'daki Takviye sekmesinin, S28'in ve katalogdaki takviye sekmesinin gizlenmesi uygulanmamıştır. Modül kapatma arayüzü ikinci öncelikli olduğu (P-5.6) ve yazılmadığı için bu durum uygulama içinden oluşturulamaz; yalnızca salon kaydı Firebase konsolundan değiştirilirse görülür. Test raporunda açık sorun olarak yer alacak. |
| G-089 | Doküman ve kod tutarlılık denetimi (P-14.2) | Betik ilk çalıştırmada 26 fark bildirdi; 13'ü yanlış alarmdı: iç içe alanları (`workingHours`, `settings.modules`, plan kalemleri) üst düzey alan saydı ve `docs/03`'te "kaldırılır" diye anılan `cupertino_icons` ile SDK paketlerini eksik paket saydı. Her biri dokümandan okunarak doğrulandı ve betik düzeltildi. |
| G-089 | Doküman ve kod tutarlılık denetimi (P-14.2) | (9) Dosya başlıkları ↔ "Çıktılar": 327 kod dosyasının hepsinin ilk satırında prompt numarası var (AC-14.5 sağlanıyor). Ancak 74 dosyanın başlığında adı geçen bir kümenin "Çıktılar" bölümü o dosyayı saymıyor (toplam 89 dosya–küme çifti; 01, 02, 03, 04, 05, 06, 07, 08, 09, 10, 12, 13 ve 14 numaralı kümelerde). Çoğu iki türdendir: sonraki bir kümenin değiştirdiği ortak dosyalar (`app_router.dart`, `app_constants.dart`, `date_utils.dart`, repository'ler gibi) ve "Çıktılar"da klasörüyle değil genel ifadeyle anılan test ve yardımcı dosyaları. Ayrıntılı liste test raporunda yer alacak. |
| G-091 | Test raporu ve izlenebilirlik (P-14.4) | İzlenebilirlik tablosu gözden geçirilirken görüldü: FR-APT-04 (`docs/02`, birinci öncelik) "üye antrenörün profilini, puan ortalamasını ve yorumlarını görür" der; `docs/prompts/08` ise S16 ve S17'deki puan ortalaması ve yorumları ikinci öncelikli P-8.8'e bırakır ve P-8.8 uygulanmamıştır. Gereksinim kısmen karşılanıyor; tabloda "Kısmen" olarak işaretlendi ve açık sorunlara yazıldı. İki doküman çeliştiği için düzeltme yapılmadı; öğrencinin kararı bekleniyor. |
| G-092 | Teslim paketi (P-14.5) | Bu kaydın commit'inde (`bea52fc`) üretilen test raporuna yanlış bir satır girdi: tutarlılık denetimi "`route_names.dart` ↔ `docs/05` Bölüm 8: 1 fark" diyordu. Fark gerçek değildi: `docs/05`'te S43 satırının öncelik hücresine eklenen "yapılmadı" notu, denetim betiğinin o satırı tanımasını engellemişti. Betik düzeltildi, rapor yeniden üretildi ve düzeltme ayrı bir commit'le gönderildi; rota karşılaştırmasında fark yoktur (43 ekran). |
| G-093 | Elle testte bulunan hata: yeni kayıtta "kurulum tamamlanmadı" ekranı (P-14.3) | Hata gerçekti ve küme 03'ün kodundaydı. Kayıt sırasında uygulama `users` kaydını yazar; Firestore bu yazmayı sunucuya ulaşmadan önce yerel olarak bildirir. Uygulama o anda kullanıcıyı "hazır" sayıp rol kaydını (`roles/member`) dinlemeye başlıyordu. Security Rules ise her istekte kullanıcının sunucudaki kaydına bakar; kayıt henüz sunucuda olmadığı için okuma reddediliyordu. Kurulum kapısı bu okuma hatasını "rol kaydı yok" sanıyor ve kurulum mesajını gösteriyordu; reddedilen dinleme yeniden denenmediği için ekran öyle kalıyordu. Uygulama kapatılıp açılınca (kayıt artık sunucuda olduğu için) sorun görünmüyordu. Sahte veritabanı kural uygulamadığı ve gecikme üretmediği için hiçbir otomatik test bunu yakalamamıştı; 30 Aralık'taki ilk denemede de roller henüz yüklü olmadığından aynı ekran "doğru" görünmüştü. |
| G-093 | Elle testte bulunan hata: yeni kayıtta "kurulum tamamlanmadı" ekranı (P-14.3) | (1) Tarayıcı eklentisi bağlı olmadığı için Firebase konsoluna bakılamadı; neden, kod ve kurallar okunarak ve emülatörde denenerek bulundu. (2) Bu düzeltme sırasında kendi yaptığım bir bozukluk fark edildi: P-13.1 ve P-14.1'de dört dosyanın ilk satırına prompt numarası eklerken aralık gösterimi ("P-4.1 – P-4.3" gibi) yanlış yerden bölünmüştü (`user_repository.dart`, `membership_repository.dart`, `appointment_repository.dart`, `gym_repository.dart`). Başlıklar düzeltildi. |

## 6. Doküman ve kod tutarlılık denetimi (P-14.2)

| Karşılaştırma | Sonuç |
|---|---|
| collections.dart ↔ docs/04 Bölüm 3 (kod 24, doküman 24) | Fark yok |
| Modellerin alanları ↔ docs/04 Bölüm 4 (24 koleksiyon karşılaştırıldı) | Fark yok |
| Enum değerleri ↔ docs/04 Bölüm 5 (doküman 24 satır, kod 24 enum, birebir eşleşen 24) | Fark yok |
| permissions.dart ve roles.json ↔ docs/06 Bölüm 4 (yetki: kod 37, doküman 37; roller: super_admin 37, gym_owner 12, trainer 10, member 11) | Fark yok |
| firestore.rules ↔ docs/06 Bölüm 6.2 – 6.4 (kural bloğu 24, koleksiyon 24). Not: kuralların anlamı metin karşılaştırmasıyla değil RT-01 – RT-25 ve olumlu senaryolarla (97 kural testi) doğrulanır. | Fark yok |
| route_names.dart ↔ docs/05 Bölüm 8 (kod 43 ekran, doküman 43) | Fark yok |
| firestore.indexes.json ↔ docs/04 Bölüm 7 (dosya 34, doküman 34) | Fark yok |
| pubspec.yaml paketleri ↔ docs/03 Bölüm 9 (pubspec 15, doküman 15) | Fark yok |
| Dosyaların ilk satırındaki prompt numarası ↔ "Çıktılar" (328 dosya; başlığı olan 328, olmayan 0) | 13 fark (aşağıda) |

Fark: aşağıdaki dosyaların ilk satırında adı geçen kümenin "Çıktılar" bölümü o dosyayı saymıyor. Prompt gereği düzeltilmedi; öğrencinin kararı bekleniyor. Öneri: dosya başlıkları doğrudur; kümelerin "Çıktılar" bölümüne bu dosyalar eklenmelidir.

- küme 01 Çıktılar'ında geçmeyen 1 dosya: `test/widget/test_app.dart`
- küme 02 Çıktılar'ında geçmeyen 3 dosya: `lib/core/utils/formatters.dart`, `test/repositories/batch_helpers_test.dart`, `test/unit/seed/seed_data_test.dart`
- küme 03 Çıktılar'ında geçmeyen 16 dosya: `lib/app.dart`, `lib/core/constants/app_constants.dart`, `lib/core/constants/app_strings.dart`, `lib/core/utils/formatters.dart`, `lib/main.dart`, `lib/screens/admin/admin_shell.dart`, `lib/screens/common/role_menu_screen.dart`, `lib/screens/common/role_navigation.dart`, `lib/screens/common/role_shell.dart`, `lib/screens/gym/gym_shell.dart`, `lib/screens/member/member_shell.dart`, `lib/screens/trainer/trainer_shell.dart`, `lib/services/preferences_provider.dart`, `lib/widgets/permission_gate.dart`, `test/repositories/auth_repositories_test.dart`, `test/widget/common/permission_gate_test.dart`
- küme 04 Çıktılar'ında geçmeyen 8 dosya: `lib/core/router/app_router.dart`, `lib/core/utils/user_rules.dart`, `lib/providers/gym/gym_lookup_provider.dart`, `lib/widgets/app_feedback.dart`, `test/repositories/trainer_profile_repository_test.dart`, `test/repositories/user_admin_repository_test.dart`, `firestore-tests/tests/03-trainers-appointments.test.js`, firestore.rules
- küme 05 Çıktılar'ında geçmeyen 6 dosya: `lib/core/constants/app_constants.dart`, `lib/core/router/app_router.dart`, `lib/core/utils/gym_rules.dart`, `lib/models/gym.dart`, `lib/screens/member/member_shell.dart`, `test/flutter_test_config.dart`
- küme 06 Çıktılar'ında geçmeyen 3 dosya: `lib/repositories/user_repository.dart`, `lib/screens/gym/member_payments_section.dart`, `lib/screens/member/gym_detail_screen.dart`
- küme 07 Çıktılar'ında geçmeyen 7 dosya: `lib/repositories/membership_repository.dart`, `lib/repositories/user_repository.dart`, `lib/screens/gym/qr_scanner_view.dart`, `lib/screens/gym/visit_tile.dart`, `test/widget/visit/check_in_screen_test.dart`, `test/widget/visit/member_recent_visits_test.dart`, `test/widget/visit/qr_screen_test.dart`
- küme 08 Çıktılar'ında geçmeyen 9 dosya: `lib/core/utils/date_utils.dart`, `lib/screens/common/appointment_tile.dart`, `lib/screens/common/trainer_profile_section.dart`, `test/widget/appointment/availability_screen_test.dart`, `test/widget/appointment/booking_test.dart`, `test/widget/appointment/clients_test.dart`, `test/widget/appointment/member_appointments_screen_test.dart`, `test/widget/appointment/trainer_appointments_screen_test.dart`, `test/widget/appointment/trainer_browse_test.dart`
- küme 09 Çıktılar'ında geçmeyen 4 dosya: `lib/core/constants/app_constants.dart`, `lib/core/utils/workout_utils.dart`, `lib/screens/common/catalog_exercises_tab.dart`, `lib/screens/trainer/client_programs_tab.dart`
- küme 10 Çıktılar'ında geçmeyen 9 dosya: `lib/core/utils/date_utils.dart`, `lib/core/utils/supplement_utils.dart`, `lib/providers/workout/catalog_providers.dart`, `lib/repositories/exercise_repository.dart`, `lib/screens/common/catalog_exercises_tab.dart`, `lib/screens/common/catalog_list.dart`, `lib/screens/common/catalog_supplements_tab.dart`, `lib/screens/trainer/client_supplement_plans_tab.dart`, `lib/screens/trainer/program_editor_screen.dart`
- küme 12 Çıktılar'ında geçmeyen 2 dosya: `lib/repositories/trainer_profile_repository.dart`, `test/repositories/batch_helpers_test.dart`
- küme 13 Çıktılar'ında geçmeyen 13 dosya: `lib/core/router/route_names.dart`, `lib/core/utils/date_utils.dart`, `lib/core/utils/measurement_utils.dart`, `lib/repositories/appointment_repository.dart`, `lib/repositories/gym_application_repository.dart`, `lib/repositories/gym_repository.dart`, `lib/repositories/gym_visit_repository.dart`, `lib/repositories/membership_repository.dart`, `lib/repositories/payment_repository.dart`, `lib/repositories/trainer_client_repository.dart`, `lib/repositories/user_repository.dart`, `lib/widgets/async_value_view.dart`, `test/unit/measurement/measurement_test.dart`
- küme 14 Çıktılar'ında geçmeyen 12 dosya: `lib/core/router/route_names.dart`, `lib/providers/dashboard/gym_home_providers.dart`, `lib/providers/dashboard/report_providers.dart`, `lib/repositories/appointment_repository.dart`, `lib/repositories/trainer_review_repository.dart`, `lib/repositories/user_repository.dart`, `lib/screens/auth/setup_screen.dart`, `lib/screens/common/role_navigation.dart`, `lib/screens/member/member_home_screen.dart`, `test/unit/auth/user_snapshot_filter_test.dart`, `test/widget/auth/app_session_test.dart`, `firestore-tests/tests/06-isolation.test.js`

## 7. Bilinen açık sorunlar ve kapsam dışı bırakılanlar

### 7.1 Bilinen açık sorunlar

| No | Sorun | Etkisi |
|---|---|---|
| 1 | `memberships` için eklenen `gymId, createdAt` dizini (G-082) 2 Ocak 2027'de öğrencinin onayıyla gerçek Firebase projesine yüklendi; dizinin hazır ("Etkin") olduğu doğrulanmadı | Dizin hazır olana kadar rapor ekranında "Yeni üyelik" özeti ile "Yeni üyelikler" ve "Pakete göre satış" raporları hata gösterebilir; diğer raporlar çalışır |
| 2 | Elle testlerin hiçbiri yapay zekâ aracı tarafından denenmedi (Bölüm 8) | Gerçek cihazda kamera ile QR okutma, iki cihazla aynı saate randevu ve uçtan uca akışlar öğrencinin denemesini bekliyor |
| 3 | BR-SUP-09 ve BR-APT-17 kısmen uygulandı: kapatılan modülün menü öğeleri ve üye ana sayfası kartı gizlenir; S26'daki Takviye sekmesi, S28 ve katalogdaki takviye sekmesi gizlenmez | Modül kapatma arayüzü ikinci öncelikli olduğu (P-5.6) ve yazılmadığı için uygulama içinden oluşmaz; yalnızca salon kaydı Firebase konsolundan değiştirilirse görülür |
| 4 | BR-APT-13: üyenin antrenör ilişkisini kendisinin sonlandırması için ekran tanımlı değil | İlişkiyi antrenör ya da salon yöneticisi sonlandırabilir; üye sonlandıramaz |
| 5 | Antrenör ana sayfasındaki "Puanım" kartı her zaman "Henüz değerlendirme yok" gösterir | Değerlendirme yazma ikinci önceliklidir (P-8.8); kayıt oluşursa kart ortalamayı hesaplar (testle doğrulandı) |
| 6 | "Bugünün antrenmanı" programın ilk gününü gösterir | Antrenman kaydı ikinci önceliklidir (P-9.5); son kaydedilen gün bilinmez |
| 7 | "Çıktılar" listelerindeki eksikler (Bölüm 6) | Yalnızca doküman; öğrencinin kararını bekliyor |
| 10 | FR-APT-04 birinci öncelikli olduğu hâlde kısmen karşılanıyor: üye antrenörün profilini görür; puan ortalaması ve yorumlar gösterilmez | Dokümanlar arasında tutarsızlık: `02` gereksinimi birinci öncelikli sayar, `prompts/08` puan ve yorum gösterimini ikinci öncelikli P-8.8'e bırakır. S16 ve S17'de puan alanı yoktur. Öğrencinin kararı gerekir: P-8.8'in bu bölümü uygulanabilir ya da gereksinim ikiye ayrılabilir |
| 8 | Firebase projesinde dosyada olmayan eski bir dizin duruyor (`appointment_slots: trainerId, startAt`) | Zararsız; silmek için `firebase deploy --only firestore:indexes --force` gerekir, istenmediği için yapılmadı |
| 9 | Yayın APK'sı üretildi ama sanal cihazda ya da telefonda açılıp denenmedi | AC-14.10 öğrencinin APK'yı kurup açmasını bekler |

### 7.2 Kapsam dışı bırakılanlar (ikinci öncelik)

Uygulanmayan ikinci öncelikli promptlar:

| Prompt | Konu | Dosya |
|---|---|---|
| P-3.7 | Şifre değiştirme | `prompts/03-authentication.md` |
| P-4.5 | İşlem kayıtları | `prompts/04-user-role-management.md` |
| P-5.6 | Modüller, salondan ayrılma ve askı bandı | `prompts/05-gym-management.md` |
| P-7.5 | Kapasite uyarısı ve açık kayıtların kapatılması | `prompts/07-check-in.md` |
| P-8.8 | Değerlendirme, salonun randevu görünümü, modül anahtarı | `prompts/08-trainer-appointment.md` |
| P-9.5 | Antrenman kaydı ve geçmiş | `prompts/09-workout.md` |
| P-10.5 | Modül anahtarına göre gizleme | `prompts/10-supplement.md` |
| P-11.4 | Fark özeti | `prompts/11-measurement.md` |
| P-12.5 | Bildirimden ekrana geçiş ve sistem duyurusu | `prompts/12-notification.md` |

Karşılanmayan ikinci öncelikli gereksinimler (`02`, Bölüm 3). İkinci öncelikli on beş gereksinimden biri, FR-GYM-14 (askıdaki salon), uygulanmıştır: salon listesinden çıkarma ve kurallar önceki kümelerde, askı bandı küme 13'te yazıldı. Diğer on dördü uygulanmamıştır:

| Gereksinim | Açıklama | Ekran |
|---|---|---|
| FR-AUTH-08 | Kullanıcı mevcut şifresini doğrulayarak şifresini değiştirir. | S07 |
| FR-USR-09 | Platform yöneticisi işlem kayıtlarını listeler ve işlem türüne göre filtreler. | S43 |
| FR-GYM-09 | Salon yöneticisi PT randevu ve takviye modüllerini açıp kapatır. Kapalı modül salonun kullanıcılarının menüsünde görünmez. | S30 |
| FR-GYM-13 | Üye salonundan ayrılır. Etkin üyeliği ya da yaklaşan randevusu varsa ayrılamaz. | S05 |
| FR-VIS-09 | Salon kapasitesi dolduğunda giriş sırasında uyarı gösterilir; giriş engellenmez. | S35 |
| FR-VIS-10 | Çıkışı yapılmadan 12 saati geçen giriş kayıtları otomatik kapatılır. | S35 |
| FR-APT-14 | Üye tamamlanan randevu için antrenörü 1–5 arası puanlar ve yorum yazar. Her randevu için tek değerlendirme yapılabilir. | S18 |
| FR-APT-15 | Salon yöneticisi salonundaki randevuları görür ve iptal edebilir. | S36 |
| FR-WRK-07 | Üye bir günün antrenmanını tamamladı olarak kaydeder: süre, zorluk, not. | S19 |
| FR-WRK-08 | Antrenör öğrencisinin antrenman kayıtlarını görür. | S26 |
| FR-WRK-09 | Üye arşivlenmiş programlarını görür. | S19 |
| FR-MSR-06 | İlk ve son ölçüm arasındaki fark özet olarak gösterilir. | S21, S26 |
| FR-NTF-04 | Bildirime dokununca ilgili ekran açılır. | S06 |
| FR-NTF-07 | Platform yöneticisi tüm salonlara görünen sistem duyurusu yayınlar. | S08 |

Ekran kataloğundaki tek ikinci öncelikli ekran S43 "İşlem kayıtları"dır; yönlendiricide yer tutucu ekran gösterir (AC-13.16).

## 8. Elle test listesi

Bu bölüm öğrencinin uygulama üzerinde adım adım izleyeceği listedir. H-1 dışındaki hiçbir adım yapay zekâ aracı tarafından denenmedi; "Sonuç" sütunu öğrenci denedikçe doldurulur (Geçti, Kaldı ya da boş).

### 8.1 Test hesapları ve hazırlık

Hesaplar uygulamadan kayıt olunarak oluşturulur; şifreler hiçbir dosyaya yazılmaz.

| Kısaltma | Hesap | Rol | Salon |
|---|---|---|---|
| PY | Platform yöneticisi | `super_admin` | — |
| SY-A | Salon yöneticisi A | `gym_owner` | Salon A |
| SY-B | Salon yöneticisi B | `gym_owner` | Salon B |
| AN-A | Antrenör A | `trainer` | Salon A |
| A1, A2 | Üye A1, Üye A2 | `member` | Salon A |
| B1 | Üye B1 | `member` | Salon B |
| SZ | Salonsuz üye | `member` | — |

| No | Adım | Beklenen | Sonuç |
|---|---|---|---|
| H-1 | Yeni dizin ve kurallar yüklenir: `firebase deploy --only firestore --project yenifit-4b11b` | Yükleme hatasız biter; Firebase konsolunda `memberships` için `gymId, createdAt` dizini "Etkin" olur | Yükleme yapıldı (2 Ocak 2027, öğrencinin onayıyla); dizinin "Etkin" olduğu konsoldan bakılacak |
| H-2 | `flutter emulators --launch YeniFit_Pixel_8`, sonra `flutter run` | Uygulama giriş ekranıyla açılır | |
| H-3 | PY hesabını kayıt et; Firebase konsolunda `users/{uid}` kaydının `role` alanını `super_admin` yap | Uygulama "İlk kurulum" ekranını gösterir | |
| H-4 | PY: "Varsayılan rolleri yükle" | Yönetici ana sayfası açılır; `roles` koleksiyonunda dört kayıt oluşur | |
| H-5 | PY: Menü → Katalog → örnek kataloğu yükle | Egzersiz ve takviye sekmelerinde ortak kayıtlar listelenir | |

### 8.2 Altı akış (`docs/02`, Bölüm 5)

| No | Hesap | Adım | Beklenen | Sonuç |
|---|---|---|---|---|
| 5.1-1 | SY-A | Kayıt ol; Menü → Salon Başvurusu; formu doldurup gönder | Başvuru "Bekliyor" olarak görünür | |
| 5.1-2 | PY | Başvurular → başvuruyu onayla | Ana sayfada bekleyen başvuru sayısı azalır; Salonlar'da Salon A görünür | |
| 5.1-3 | SY-A | Uygulamaya dön | Zilde bildirim vardır; ana sayfa salon ana sayfasına dönüşür; "Üyelik verebilmek için önce paket tanımlayın." bandı görünür | |
| 5.1-4 | SY-A | Menü → Salon Ayarları: tema rengini, kapasiteyi ve çalışma saatlerini değiştir | Uygulamanın rengi seçilen renge döner | |
| 5.1-5 | SY-A | Menü → Paketler → paket ekle | Paket listelenir; ana sayfadaki bant kaybolur | |
| 5.1-6 | SY-B, PY | Aynı adımları Salon B için yinele | Salon B oluşur | |
| 5.2-1 | A1 | Kayıt ol; "Salon seç" → Salon A → katıl | Ana sayfada kartlar görünür; üyelik kartında "Etkin üyeliğiniz yok…" yazar | |
| 5.2-2 | SY-A | Ana sayfa | A1 "Üyelik bekleyenler" kartında görünür | |
| 5.2-3 | SY-A | A1'e dokun → üyelik ver; "Ödeme al" açık | Üyelik ve ödeme kaydedilir; "Etkin üye" ve "Bu ayın geliri" artar | |
| 5.2-4 | A1 | Uygulamaya dön | Zil rozeti 1 olur; bildirim okunmamış görünür; üyelik kartında paket ve kalan gün yazar | |
| 5.3-1 | A1 | QR Kodum | QR kod ve geçerli üyelik bilgisi görünür | |
| 5.3-2 | SY-A | Giriş-Çıkış → kodu okut (ya da elle giriş) | "Giriş kaydedildi"; "İçeride" ve "Bugünkü giriş" bir artar; A1'in ana sayfasında doluluk artar | |
| 5.3-3 | SY-A | Aynı kodu yeniden okut | Çıkış kaydedilir; "İçeride" bir azalır | |
| 5.4-1 | AN-A | Kayıt ol ve Salon A'ya katıl (henüz üye) | Üye ana sayfası görünür | |
| 5.4-2 | SY-A | Menü → Antrenörler → Antrenör ekle → AN-A | AN-A antrenör listesinde görünür | |
| 5.4-3 | AN-A | Uygulamaya dön | Bildirim gelir; ana sayfa antrenör ana sayfasına döner; müsaitlik bandı görünür | |
| 5.4-4 | AN-A | Menü → Profil ve Müsaitlik: uzmanlık ve haftalık saatleri tanımla | Müsaitlik bandı kaybolur | |
| 5.4-5 | A1 | Menü → Antrenörler → AN-A → boş bir saat seç → randevu iste | Randevu "Bekliyor" olarak Randevular'da görünür | |
| 5.4-6 | AN-A | Randevular → talebi onayla | A1 Öğrenciler'de görünür; A1'e bildirim gider; "Etkin öğrenciler" 1 olur | |
| 5.4-7 | AN-A | Randevunun saati geçtikten sonra "Tamamlandı" işaretle | Randevu tamamlandı olur; salon raporunda "Tamamlanan randevu" artar | |
| 5.4-8 | A1 | Antrenörü değerlendir | Kapsam dışı: ikinci öncelikli (P-8.8), yapılmadı | — |
| 5.5-1 | AN-A | Öğrenciler → A1 → Ölçümler → ölçüm ekle | Ölçüm "Siz" olarak kaydedilir; A1 onu "Antrenörünüz" olarak görür | |
| 5.5-2 | AN-A | Program → yeni program; her güne egzersiz ekle; yayınla | Program "Etkin" olur; A1'e bildirim gider | |
| 5.5-3 | AN-A | Takviye → yeni plan; kalem ekle; kaydet | Plan etkin olur; A1'e bildirim gider; hekim uyarısı görünür | |
| 5.5-4 | A1 | Program, Takviye Planım, Ölçümlerim | Program ve plan görünür; ana sayfada "Bugünün antrenmanı" dolar | |
| 5.5-5 | A1 | Antrenmanını kaydet | Kapsam dışı: ikinci öncelikli (P-9.5), yapılmadı | — |
| 5.5-6 | A1 | Ölçümlerim → ikinci bir ölçüm ekle | Grafik çizilir; metrik değişince grafik değişir | |
| 5.6-1 | PY | Menü → Roller ve Yetkiler → Antrenör → `client.manage_own` yetkisini kapat | Kayıt başarıyla güncellenir | |
| 5.6-2 | AN-A | Uygulamaya dön (yeniden giriş yapmadan) | "Öğrenciler" sekmesi ve "Etkin öğrenciler" kartı kaybolur | |
| 5.6-3 | PY | Yetkiyi yeniden aç | AN-A'da sekme ve kart geri gelir | |

Akış 5.6'nın üçüncü adımı (doğrudan istek Security Rules tarafından reddedilir) uygulamadan denenemez; kural testleriyle doğrulanır (Bölüm 3).

### 8.3 Salonlar arası yalıtım

| No | Hesap | Adım | Beklenen | Sonuç |
|---|---|---|---|---|
| Y-1 | SY-A | Üyeler | B1 listede yoktur | |
| Y-2 | SY-A | Raporlar ve ana sayfa | Salon B'nin geliri, üyeliği, girişi ve randevusu sayılara katılmaz | |
| Y-3 | SY-A, AN-A, A1 | Menü → Duyurular | Salon B'nin duyurusu görünmez | |
| Y-4 | SY-A, AN-A | Menü → Katalog | Salon B'nin eklediği salona özel egzersiz ve takviye görünmez | |
| Y-5 | A1 | Menü → Antrenörler | Salon B'nin antrenörü listede yoktur | |
| Y-6 | SY-B, B1 | Aynı ekranlar | Salon A'nın kayıtları görünmez | |
| Y-7 | SZ | Ana sayfa ve Menü | Salon seçme çağrısı görünür; alt menüde yalnızca Ana Sayfa ve Menü vardır | |

Aynı yalıtım Security Rules düzeyinde kural testleriyle doğrulandı (`firestore-tests/tests/06-isolation.test.js`, AC-14.7).

### 8.4 Durumlar ve görünüm

| No | Adım | Beklenen | Sonuç |
|---|---|---|---|
| D-1 | Veri gösteren bir ekrandayken uçak modunu aç ve ekranı yeniden aç | Hata durumu ve "Yeniden dene" görünür; uygulama çökmez | |
| D-2 | Uçak modunu kapat; "Yeniden dene" | Veri yüklenir | |
| D-3 | Yeni oluşturulmuş salonda Üyeler, Paketler, Antrenörler, Duyurular, Bildirimler | Her ekran kendi boş durum metnini gösterir | |
| D-4 | Telefonu yatay çevir; ana sayfaları ve rapor ekranını aç | Taşma çizgisi (sarı-siyah şerit) görünmez; geniş ekranda kartlar iki sütun olur | |
| D-5 | Menü → Ayarlar → koyu tema | Metinler ve durum etiketleri okunur | |
| D-6 | Sistem yazı boyutunu büyüt | Metinler taşmaz | |
| D-7 | Gerçek telefonda kamera ile QR okut | Kod okunur; giriş kaydedilir | |

### 8.5 "Elle" işaretli kabul kriterleri

75 kabul kriteri "elle" işaretlidir. Otomatik testi de olanların otomatik kısmı Bölüm 2'de "Geçti" olarak yer alır; aşağıdaki "Elle sonuç" sütunu öğrencinin uygulamada denemesini bekler.

| Kriter | Açıklama | Otomatik kısım | Elle sonuç |
|---|---|---|---|
| AC-1.2 | Uygulama emülatörde açılır, Firebase başlatılır ve açılış ekranı görünür. | — | |
| AC-1.3 | `lib/` klasör yapısı `docs/03` Bölüm 3 ile aynıdır. | — | |
| AC-1.5 | `pubspec.yaml` içinde `docs/03` Bölüm 9'daki liste dışında paket yoktur. | — | |
| AC-1.15 | Depoda servis hesabı anahtarı ya da şifre yoktur. | — | |
| AC-2.12 | `firestore.indexes.json`, `docs/04` Bölüm 7'deki dizinleri içerir. | — | |
| AC-2.13 | Kurallar ve dizinler Firebase projesine yüklendi. | — | |
| AC-2.14 | Asistanın raporunda, dokümandaki kural tablosu ile yazılan kurallar arasındaki her fark listelenmiştir. | — | |
| AC-3.1 | Geçerli bilgilerle kayıt olunca `users` kaydı `role: member`, `gymId: null`, `isActive: true` ile oluşur ve üye ana sayfası açılır (TC-AUTH-01). | Geçti | |
| AC-3.2 | Kayıtlı bir e-postayla kayıt "Bu e-posta adresiyle zaten bir hesap var." mesajını verir (TC-AUTH-02). | — | |
| AC-3.4 | Yanlış şifreyle giriş "E-posta ya da şifre hatalı." mesajını verir (TC-AUTH-05). | — | |
| AC-3.5 | Uygulama kapatılıp açılınca giriş istenmeden ana sayfa açılır (TC-AUTH-06). | — | |
| AC-3.6 | Çıkıştan sonra geri tuşuyla korumalı ekrana dönülemez (TC-AUTH-07). | — | |
| AC-3.7 | Şifre sıfırlama, kayıtlı ve kayıtsız e-postada aynı bilgi mesajını gösterir (TC-AUTH-08). | — | |
| AC-3.8 | Oturumu açık bir kullanıcı pasifleştirilince oturumu kapanır ve giriş ekranında neden görünür (TC-AUTH-09). | Geçti | |
| AC-3.12 | Dört rolün her biri `docs/05` Bölüm 3'teki alt menüyü görür (TC-AUTH-11); sekme ve menü öğeleri yetkiye, salona ve salonun açık modüllerine göre süzülür. | Geçti | |
| AC-3.14 | `roles` boşken platform yöneticisi rolleri yükleyebilir; diğer kullanıcılar kurulum mesajını görür (BR-AUTH-07). | Geçti | |
| AC-3.15 | İnternet kapalıyken giriş denemesi bağlantı hatası mesajı gösterir; uygulama çökmez (TC-AUTH-12). | — | |
| AC-3.17 | Yeni kayıtta `users` kaydı sunucuya ulaşmadan (yerel yazma beklerken) `watchUser` kullanıcıyı yaymaz; sunucu onayladığında yayar. Sunucuda kaydı olmayan oturumun rol kaydı okuması kurallarca reddedilir, kayıt yazılınca kabul edilir (BR-AUTH-09, TC-AUTH-15). | Geçti | |
| AC-4.1 | Profilde ad ve telefon değiştirilip kaydedilince kayıt güncellenir ve ad uygulamada yeni hâliyle görünür (TC-USR-01). | — | |
| AC-4.4 | Platform yöneticisi bir üyeyi platform yöneticisi yapınca kullanıcı yeniden giriş yapmadan yönetici ana sayfasını görür ve işlem kaydı oluşur (TC-USR-03). | — | |
| AC-4.6 | Pasifleştirilen kullanıcı uygulamadan atılır; etkinleştirilince yeniden girebilir (TC-USR-05). | — | |
| AC-4.8 | Antrenör rolünden bir yetki kapatılınca, o roldeki açık oturumun ilgili menü ve düğmesi yeniden giriş yapılmadan kaybolur (TC-USR-09). | — | |
| AC-5.1 | Salonsuz kullanıcı geçerli bilgilerle başvurunca kayıt `pending` olur ve S13 durum kartını gösterir (TC-GYM-01). | — | |
| AC-5.5 | Onaylanan kullanıcı yeniden giriş yapmadan salon yöneticisi ana sayfasına geçer (TC-GYM-04). | — | |
| AC-5.6 | Nedensiz ret engellenir; nedenle retten sonra başvuran nedeni görür (TC-GYM-05). | Geçti | |
| AC-5.10 | Salon yöneticisi tema rengini değiştirince kendi ekranı ve salonun üyesinin açık oturumu yeni renge döner (TC-GYM-07). | Geçti | |
| AC-5.11 | Üye salon arar, şehre göre süzer ve bir salona katılır; `gymId` atanır (TC-GYM-09). | — | |
| AC-6.10 | Etkin üyeliği olan üyeye çakışan tarihle üyelik verilemez: "Üyenin bu tarihlerde zaten bir üyeliği var." (TC-MBR-09). | Geçti | |
| AC-6.12 | Üyelik nedensiz iptal edilemez; nedenle iptalden sonra durum `cancelled` olur (TC-MBR-13). | Geçti | |
| AC-6.13 | İptal edilen ödeme silinmez, "İptal edildi" görünür (TC-MBR-14). | Geçti | |
| AC-6.17 | Üye S14'te yalnızca kendi üyeliğini, geçmişini ve ödemelerini görür (TC-MBR-18). | Geçti | |
| AC-7.8 | Giriş ve çıkıştan sonra `gyms.currentOccupancy`, açık kayıt sayısına eşittir. | Geçti | |
| AC-7.10 | Elle giriş ve çıkış QR ile aynı sonucu verir; kayıtta `method: manual` yazar (TC-VIS-10). | Geçti | |
| AC-7.11 | Doluluk, giriş ve çıkıştan sonra ekranlarda yenileme gerektirmeden değişir (TC-VIS-12). | — | |
| AC-8.9 | İki üye aynı saati iki ayrı oturumdan istediğinde yalnızca biri başarılı olur (TC-APT-08). | — | |
| AC-8.12 | Geçerli üyeliği olmayan üye S17'de saatler yerine bilgi bandını görür (TC-APT-09). | Geçti | |
| AC-8.13 | İptal süresi geçtikten sonra üyenin ekranında "İptal et" yerine "İptal süresi doldu" görünür (TC-APT-13). | Geçti | |
| AC-8.14 | Antrenör saati geçmiş randevuyu "Tamamlandı" ya da "Gelmedi" olarak işaretler; saati gelmemiş randevuda bu düğmeler görünmez (TC-APT-14). | Geçti | |
| AC-8.15 | İlişki sonlandırılınca üye S25'ten kalkar (TC-APT-16). | Geçti | |
| AC-9.6 | Platform yöneticisi örnek kataloğu yükleyince ortak egzersizler her salonda görünür (TC-WRK-03). | — | |
| AC-9.7 | Antrenörün eklediği salona özel egzersiz yalnızca o salonda görünür (TC-WRK-04). | — | |
| AC-9.9 | Taslak program üyeye görünmez; yayınlanınca üye bildirim alır ve S19'da görür (TC-WRK-06, TC-WRK-08). | Geçti | |
| AC-9.11 | Antrenör etkin programda bir satırı değiştirince üyenin ekranı yenileme gerektirmeden güncellenir (TC-WRK-10). | Geçti | |
| AC-10.6 | Antrenörün eklediği salona özel takviye yalnızca o salonda görünür (TC-SUP-03). | — | |
| AC-10.7 | Antrenör üç kalemli plan hazırlayınca üye bildirim alır ve S20'de kalemleri zamana göre gruplanmış görür (TC-SUP-04). | Geçti | |
| AC-10.8 | Antrenör etkin planda bir dozu değiştirince üyenin ekranı güncellenir (TC-SUP-07). | Geçti | |
| AC-10.10 | Uyarı metni olan takviye plandaysa üye S20'de o kalemin altında uyarıyı görür (TC-SUP-09). | Geçti | |
| AC-11.6 | Üye yalnızca kiloyla ölçüm ekler; kayıt geçmişte "Siz" olarak görünür (TC-MSR-04). | Geçti | |
| AC-11.7 | İkinci ölçümden sonra grafik çizilir; metrik değiştirilince grafik değişir (TC-MSR-05). | Geçti | |
| AC-11.9 | Antrenörün eklediği ölçümü üye "Antrenörünüz" olarak görür ve düzenleyemez (TC-MSR-07). | Geçti | |
| AC-11.10 | Öğrenci ilişkisi sonlanınca antrenör üyenin ölçümlerine erişemez; üye kayıtlarını görmeye devam eder (TC-MSR-10). | Geçti | |
| AC-12.5 | Üyeye üyelik verilince zil rozeti bir artar ve bildirim S06'da okunmamış görünür (TC-NTF-03). | Geçti | |
| AC-12.6 | Bildirime dokununca okundu olur ve rozet azalır; "Tümünü okundu yap" rozeti kaldırır (TC-NTF-04, TC-NTF-05). | Geçti | |
| AC-12.7 | Bildirim yana kaydırılarak silinir (TC-NTF-06). | Geçti | |
| AC-12.8 | Yalnızca üyelere yönelik sabitlenmiş duyuruyu üyeler en üstte görür, antrenörler görmez (TC-NTF-07). | Geçti | |
| AC-12.9 | Başka salonun üyesi bu salonun duyurusunu görmez (TC-NTF-09). | Geçti | |
| AC-12.10 | Olay denetimi: Ö2 olmayan her olay doğru alıcıda, doğru tür, başlık ve metinle bildirim oluşturur; sonuç raporda olay olay listelenmiştir (TC-NTF-11). | Geçti | |
| AC-13.8 | Dört rolün her biri kendi ana sayfasını görür (TC-DSH-05). | — | |
| AC-13.9 | Üyeye üyelik verilince üye ana sayfasındaki üyelik kartı yenileme gerektirmeden güncellenir (TC-DSH-07). | Geçti | |
| AC-13.10 | Bir üye giriş yapınca salon ana sayfasında "İçeride" ve "Bugünkü giriş", üye ana sayfasında doluluk artar (TC-DSH-08). | Geçti | |
| AC-13.11 | Ödeme kaydedilip iptal edilince "Bu ayın geliri" önce artar, sonra azalır (TC-DSH-09). | Geçti | |
| AC-13.12 | Rapor ekranında her ön ayar ve özel aralık, özet kartlarını, grafikleri ve tabloları değiştirir; verisiz aralıkta "Bu aralıkta kayıt yok" görünür (TC-DSH-10, TC-DSH-11). | Geçti | |
| AC-13.13 | Yönetici ana sayfasındaki sayılar Firestore'daki gerçek sayılarla aynıdır (TC-DSH-12). | Geçti | |
| AC-13.14 | Antrenör rolünden `client.manage_own` yetkisi kaldırılınca "Etkin öğrenciler" kartı görünmez (BR-DSH-02, TC-DSH-13). | Geçti | |
| AC-13.15 | Ana sayfalar 360 dp ve 840 dp genişlikte, dikey ve yatay konumda taşmaz (TC-DSH-14). | Geçti | |
| AC-13.16 | Yönlendiricide `PlaceholderScreen` kullanan Ö1 ekranı kalmamıştır; kalan Ö2 ekranları raporda listelenmiştir. | Geçti | |
| AC-14.2 | 01–13 numaralı kümelerde otomatik doğrulanacak her kabul kriterinin, adı kriter koduyla başlayan bir testi vardır. | — | |
| AC-14.3 | RT-01 – RT-25'in her birinin bir kural testi vardır. | — | |
| AC-14.4 | Tutarlılık denetimindeki farkların tamamı giderilmiş ya da gerekçesiyle belgelenmiştir. | — | |
| AC-14.5 | Her kod dosyasının ilk satırında üretildiği promptun numarası vardır. | — | |
| AC-14.6 | `docs/02` Bölüm 5'teki altı akış uçtan uca çalışır. | — | |
| AC-14.7 | Salonlar arası yalıtım doğrulanmıştır: bir salonun kullanıcısı diğer salonun hiçbir kaydını göremez. | Geçti | |
| AC-14.8 | `docs/test-report.md` ve `docs/traceability.md` yazılmıştır; `prompts/README.md` Bölüm 5 günceldir. | — | |
| AC-14.9 | Ödevin zorunlu kriterleri sağlanır: en az 15 koleksiyon, en az 15 ekran, online backend, kimlik doğrulama, backend'de yetkilendirme, çoklu rol, Android'de çalışan uygulama (`docs/01`, Bölüm 8). | — | |
| AC-14.10 | Yayın APK'sı üretilmiş ve emülatörde ya da telefonda açılmıştır. | — | |
