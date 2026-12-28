// P-2.10 – Kural testleri: exercises, supplements, workout_programs, program_exercises,
// workout_logs, supplement_plans, body_measurements, notifications, announcements
const { after, before, beforeEach, test } = require('node:test');
const { collection, deleteDoc, doc, getDoc, getDocs, query, serverTimestamp, setDoc, updateDoc, where } = require('firebase/firestore');
const h = require('../helpers/setup');

let env;
before(async () => { env = await h.createEnv(); });
after(async () => { await env.cleanup(); });
beforeEach(async () => { await h.seed(env); });

const exercise = (gymId, createdBy) => ({ gymId, name: 'Deadlift', nameLower: 'deadlift', muscleGroup: 'back', equipment: 'barbell', difficulty: 'advanced', isActive: true, createdBy, createdAt: serverTimestamp() });
const measurement = (memberId, recordedBy, role) => ({ memberId, measuredAt: serverTimestamp(), weightKg: 78.4, recordedBy, recordedByRole: role, createdAt: serverTimestamp() });
const program = (trainerId, memberId, overrides = {}) => ({ gymId: 'gymA', trainerId, trainerName: trainerId, memberId, memberName: memberId, title: 'Yeni program', goal: 'muscle_gain', daysPerWeek: 4, startDate: serverTimestamp(), status: 'draft', createdAt: serverTimestamp(), ...overrides });
const notification = (userId, createdBy, overrides = {}) => ({ userId, gymId: 'gymA', type: 'system', title: 'Başlık', body: 'Metin', isRead: false, createdBy, createdAt: serverTimestamp(), ...overrides });

test('RT-16 antrenör öğrencisi olmayan üyenin ölçümünü, programını ve planını okuyamaz', async () => {
  const db = h.as(env, 'trainerA'); // memberA2, trainerA'nın öğrencisi değil
  await h.assertFails(getDoc(doc(db, 'body_measurements', 'measA2')));
  await h.assertFails(getDoc(doc(db, 'workout_programs', 'progA2')));
  await h.assertFails(getDoc(doc(db, 'supplement_plans', 'planA2')));
  await h.assertFails(getDocs(query(collection(db, 'body_measurements'), where('memberId', '==', 'memberA2'))));
  await h.assertFails(setDoc(doc(db, 'workout_programs', 'yabanci'), program('trainerA', 'memberA2')));
  await h.assertFails(setDoc(doc(db, 'body_measurements', 'yabanci'), measurement('memberA2', 'trainerA', 'trainer')));
});

test('RT-16 öğrenci ilişkisi sonlanınca antrenörün erişimi de biter', async () => {
  const db = h.as(env, 'trainerA');
  await h.assertSucceeds(getDoc(doc(db, 'body_measurements', 'measA')));
  await h.assertSucceeds(updateDoc(doc(h.as(env, 'memberA'), 'trainer_clients', 'trainerA_memberA'), { status: 'ended', endedAt: serverTimestamp(), updatedAt: serverTimestamp() }));
  await h.assertFails(getDoc(doc(db, 'body_measurements', 'measA')));
  await h.assertFails(getDoc(doc(db, 'workout_programs', 'progA')));
  await h.assertFails(getDoc(doc(db, 'supplement_plans', 'planA')));
});

test('RT-17 salon yöneticisi bir üyenin ölçümünü, programını ve planını okuyamaz', async () => {
  const db = h.as(env, 'ownerA');
  await h.assertFails(getDoc(doc(db, 'body_measurements', 'measA')));
  await h.assertFails(getDocs(query(collection(db, 'body_measurements'), where('memberId', '==', 'memberA'))));
  await h.assertFails(getDoc(doc(db, 'workout_programs', 'progA')));
  await h.assertFails(getDoc(doc(db, 'supplement_plans', 'planA')));
  await h.assertFails(getDoc(doc(db, 'workout_logs', 'wlogA')));
});

test('Antrenör: öğrencisine program ve plan hazırlar, ölçüm ekler, kayıtlarını okur', async () => {
  const db = h.as(env, 'trainerA');
  await h.assertSucceeds(setDoc(doc(db, 'workout_programs', 'yeniProgram'), program('trainerA', 'memberA')));
  await h.assertSucceeds(updateDoc(doc(db, 'workout_programs', 'progDraft'), { status: 'active', updatedAt: serverTimestamp() }));
  await h.assertFails(updateDoc(doc(db, 'workout_programs', 'progA'), { memberId: 'memberA2' }));
  await h.assertSucceeds(setDoc(doc(db, 'program_exercises', 'yeniSatir'), { programId: 'progA', gymId: 'gymA', trainerId: 'trainerA', memberId: 'memberA', dayNumber: 1, dayTitle: 'Bacak', orderIndex: 1, exerciseId: 'exGlobal', exerciseName: 'Squat', muscleGroup: 'legs', sets: 4, reps: '8-12', restSeconds: 90, createdAt: serverTimestamp() }));
  await h.assertSucceeds(deleteDoc(doc(db, 'program_exercises', 'peA')));
  await h.assertSucceeds(setDoc(doc(db, 'supplement_plans', 'yeniPlan'), { gymId: 'gymA', trainerId: 'trainerA', trainerName: 'Antrenör A', memberId: 'memberA', memberName: 'Üye A', title: 'Yeni plan', items: [{ supplementId: 'supGlobal', supplementName: 'Kreatin', dosage: 'Günde 5 g', timing: 'morning' }], startDate: serverTimestamp(), status: 'active', createdAt: serverTimestamp() }));
  await h.assertSucceeds(setDoc(doc(db, 'body_measurements', 'antrenorOlcumu'), measurement('memberA', 'trainerA', 'trainer')));
  await h.assertSucceeds(getDocs(query(collection(db, 'body_measurements'), where('memberId', '==', 'memberA'))));
  await h.assertSucceeds(getDoc(doc(db, 'workout_logs', 'wlogA')));
  await h.assertFails(updateDoc(doc(db, 'workout_logs', 'wlogA'), { note: 'antrenör değiştiremez' }));
  // Antrenör yalnızca kendi girdiği ölçümü düzenler ve siler.
  await h.assertSucceeds(updateDoc(doc(db, 'body_measurements', 'measByTrainer'), { weightKg: 79, updatedAt: serverTimestamp() }));
  await h.assertFails(updateDoc(doc(db, 'body_measurements', 'measA'), { weightKg: 60 }));
  await h.assertFails(deleteDoc(doc(db, 'body_measurements', 'measA')));
});

test('Üye: kendi programını, planını ve ölçümlerini görür; taslak programı göremez; ölçüm ve antrenman kaydı ekler', async () => {
  const db = h.as(env, 'memberA');
  await h.assertSucceeds(getDoc(doc(db, 'workout_programs', 'progA')));
  await h.assertFails(getDoc(doc(db, 'workout_programs', 'progDraft')));
  await h.assertSucceeds(getDocs(query(collection(db, 'workout_programs'), where('memberId', '==', 'memberA'), where('status', '==', 'active'))));
  await h.assertSucceeds(getDocs(query(collection(db, 'program_exercises'), where('memberId', '==', 'memberA'), where('programId', '==', 'progA'))));
  await h.assertSucceeds(getDoc(doc(db, 'supplement_plans', 'planA')));
  await h.assertFails(getDoc(doc(db, 'supplement_plans', 'planA2')));
  await h.assertFails(updateDoc(doc(db, 'workout_programs', 'progA'), { title: 'üye değiştiremez' }));
  await h.assertFails(setDoc(doc(db, 'workout_programs', 'kendime'), program('trainerA', 'memberA')));

  await h.assertSucceeds(setDoc(doc(db, 'body_measurements', 'yeniOlcum'), measurement('memberA', 'memberA', 'member')));
  await h.assertFails(setDoc(doc(db, 'body_measurements', 'baskasiAdina'), measurement('memberA2', 'memberA', 'member')));
  await h.assertFails(setDoc(doc(db, 'body_measurements', 'sahteKaydeden'), measurement('memberA', 'trainerA', 'trainer')));
  await h.assertSucceeds(updateDoc(doc(db, 'body_measurements', 'measA'), { weightKg: 79.2, updatedAt: serverTimestamp() }));
  await h.assertFails(updateDoc(doc(db, 'body_measurements', 'measByTrainer'), { weightKg: 60 })); // antrenör girdi
  await h.assertFails(updateDoc(doc(db, 'body_measurements', 'measA'), { memberId: 'memberA2' }));
  await h.assertSucceeds(deleteDoc(doc(db, 'body_measurements', 'measA')));

  const log = { memberId: 'memberA', programId: 'progA', programTitle: 'Başlangıç', dayNumber: 1, dayTitle: 'Bacak', performedAt: serverTimestamp(), durationMinutes: 45, completedExerciseCount: 1, totalExerciseCount: 1, createdAt: serverTimestamp() };
  await h.assertSucceeds(setDoc(doc(db, 'workout_logs', 'yeniKayit'), log));
  await h.assertFails(setDoc(doc(db, 'workout_logs', 'baskasiAdina'), { ...log, memberId: 'memberA2' }));
  await h.assertSucceeds(updateDoc(doc(db, 'workout_logs', 'wlogA'), { note: 'İyi geçti', updatedAt: serverTimestamp() }));
  await h.assertSucceeds(deleteDoc(doc(db, 'workout_logs', 'wlogA')));
});

test('RT-19 antrenör ya da salon yöneticisi ortak kataloğa kayıt ekleyemez', async () => {
  for (const uid of ['trainerA', 'ownerA', 'memberA']) {
    const db = h.as(env, uid);
    await h.assertFails(setDoc(doc(db, 'exercises', 'ortak'), exercise('global', uid)));
    await h.assertFails(setDoc(doc(db, 'supplements', 'ortak'), { gymId: 'global', name: 'BCAA', nameLower: 'bcaa', category: 'amino_acid', defaultDosage: '5 g', isActive: true, createdBy: uid }));
    await h.assertFails(updateDoc(doc(db, 'exercises', 'exGlobal'), { name: 'Değişti' }));
  }
  await h.assertFails(setDoc(doc(h.as(env, 'ownerA'), 'exercises', 'baskaSalon'), exercise('gymB', 'ownerA')));
});

test('Katalog: platform yöneticisi ortak kaydı, salon yöneticisi ve antrenör salon kaydını yönetir; herkes kendi görebildiğini okur', async () => {
  await h.assertSucceeds(setDoc(doc(h.as(env, 'admin'), 'exercises', 'ortakYeni'), exercise('global', 'admin')));
  await h.assertSucceeds(updateDoc(doc(h.as(env, 'admin'), 'supplements', 'supGlobal'), { warnings: 'Bol su için.', updatedAt: serverTimestamp() }));
  await h.assertSucceeds(setDoc(doc(h.as(env, 'ownerA'), 'exercises', 'salonYeni'), exercise('gymA', 'ownerA')));
  await h.assertSucceeds(setDoc(doc(h.as(env, 'trainerA'), 'exercises', 'antrenorYeni'), exercise('gymA', 'trainerA')));
  await h.assertFails(setDoc(doc(h.as(env, 'memberA'), 'exercises', 'uyeYeni'), exercise('gymA', 'memberA')));

  const member = h.as(env, 'memberA');
  await h.assertSucceeds(getDoc(doc(member, 'exercises', 'exGlobal')));
  await h.assertSucceeds(getDoc(doc(member, 'exercises', 'exGymA')));
  await h.assertFails(getDoc(doc(member, 'exercises', 'exGymB')));
  await h.assertSucceeds(getDocs(query(collection(member, 'exercises'), where('gymId', 'in', ['global', 'gymA']))));
  await h.assertFails(deleteDoc(doc(h.as(env, 'admin'), 'exercises', 'exGlobal')));
});

test('RT-20 kullanıcı başkasının bildirimini okuyamaz ve kendi bildiriminin metnini değiştiremez', async () => {
  const db = h.as(env, 'memberA');
  await h.assertFails(getDoc(doc(db, 'notifications', 'notifA2')));
  await h.assertFails(getDocs(collection(db, 'notifications')));
  await h.assertFails(updateDoc(doc(db, 'notifications', 'notifA'), { body: 'Değişti' }));
  await h.assertFails(updateDoc(doc(db, 'notifications', 'notifA'), { isRead: true, title: 'Değişti' }));
  await h.assertFails(updateDoc(doc(db, 'notifications', 'notifA2'), { isRead: true }));
  await h.assertFails(deleteDoc(doc(db, 'notifications', 'notifA2')));
  await h.assertFails(getDoc(doc(h.as(env, 'ownerA'), 'notifications', 'notifA')));
});

test('Bildirim: alıcı okur, okundu işaretler ve siler; gönderen yalnızca kendi salonundakine yazar', async () => {
  const member = h.as(env, 'memberA');
  await h.assertSucceeds(getDocs(query(collection(member, 'notifications'), where('userId', '==', 'memberA'))));
  await h.assertSucceeds(updateDoc(doc(member, 'notifications', 'notifA'), { isRead: true }));
  await h.assertSucceeds(deleteDoc(doc(member, 'notifications', 'notifA')));

  const owner = h.as(env, 'ownerA');
  await h.assertSucceeds(setDoc(doc(owner, 'notifications', 'yeni1'), notification('memberA2', 'ownerA')));
  await h.assertFails(setDoc(doc(owner, 'notifications', 'baskaSalon'), notification('memberB', 'ownerA')));
  await h.assertFails(setDoc(doc(owner, 'notifications', 'baskasiAdina'), notification('memberA2', 'admin')));
  await h.assertFails(setDoc(doc(owner, 'notifications', 'okunmus'), notification('memberA2', 'ownerA', { isRead: true })));
  // Üye, randevu isterken antrenörüne bildirim yazabilir (aynı salon).
  await h.assertSucceeds(setDoc(doc(member, 'notifications', 'talep'), notification('trainerA', 'memberA', { type: 'appointment_requested' })));
  await h.assertFails(setDoc(doc(h.as(env, 'newbie'), 'notifications', 'salonsuz'), notification('memberA', 'newbie')));
  // Platform yöneticisi herkese yazabilir (başvuru sonucu).
  await h.assertSucceeds(setDoc(doc(h.as(env, 'admin'), 'notifications', 'sonuc'), notification('pendingApplicant', 'admin', { gymId: null, type: 'gym_application_result' })));
});

test('Duyuru: salon yöneticisi kendi salonuna, platform yöneticisi sisteme yayınlar; kullanıcı kendi salonununkini okur', async () => {
  const announcement = (gymId, createdBy) => ({ gymId, title: 'Duyuru', body: 'Metin', audience: 'all', isPinned: false, publishedAt: serverTimestamp(), createdBy, createdByName: createdBy, createdAt: serverTimestamp() });
  const owner = h.as(env, 'ownerA');
  await h.assertSucceeds(setDoc(doc(owner, 'announcements', 'yeni'), announcement('gymA', 'ownerA')));
  await h.assertSucceeds(updateDoc(doc(owner, 'announcements', 'annGymA'), { isPinned: false, updatedAt: serverTimestamp() }));
  await h.assertSucceeds(deleteDoc(doc(owner, 'announcements', 'annGymA')));
  await h.assertFails(setDoc(doc(owner, 'announcements', 'sistem'), announcement('global', 'ownerA')));
  await h.assertFails(setDoc(doc(owner, 'announcements', 'baskaSalon'), announcement('gymB', 'ownerA')));
  await h.assertFails(deleteDoc(doc(owner, 'announcements', 'annGymB')));
  await h.assertSucceeds(setDoc(doc(h.as(env, 'admin'), 'announcements', 'sistemYeni'), announcement('global', 'admin')));

  const member = h.as(env, 'memberA');
  await h.assertSucceeds(getDoc(doc(member, 'announcements', 'annGlobal')));
  await h.assertSucceeds(getDocs(query(collection(member, 'announcements'), where('gymId', 'in', ['global', 'gymA']))));
  await h.assertFails(getDoc(doc(member, 'announcements', 'annGymB')));
  await h.assertFails(setDoc(doc(member, 'announcements', 'uye'), announcement('gymA', 'memberA')));
  await h.assertSucceeds(getDoc(doc(h.as(env, 'newbie'), 'announcements', 'annGlobal'))); // salonsuz kullanıcı sistem duyurusunu okur
});

test('AC-2.8 tanımlanmamış bir yola yapılan istek reddedilir', async () => {
  for (const uid of ['admin', 'ownerA', 'memberA']) {
    const db = h.as(env, uid);
    await h.assertFails(getDoc(doc(db, 'tanimsiz_koleksiyon', 'kayit')));
    await h.assertFails(setDoc(doc(db, 'tanimsiz_koleksiyon', 'kayit'), { alan: 1 }));
    await h.assertFails(setDoc(doc(db, 'users', uid, 'alt_koleksiyon', 'kayit'), { alan: 1 }));
  }
});
