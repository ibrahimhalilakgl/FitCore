// P-2.10, P-4.4 – Kural testleri: trainer_profiles, trainer_availability, trainer_clients,
// appointments, appointment_slots, trainer_reviews
const { after, before, beforeEach, test } = require('node:test');
const { collection, deleteDoc, doc, getDoc, getDocs, query, serverTimestamp, setDoc, updateDoc, where, writeBatch } = require('firebase/firestore');
const h = require('../helpers/setup');

let env;
let t;
before(async () => { env = await h.createEnv(); });
after(async () => { await env.cleanup(); });
beforeEach(async () => { t = await h.seed(env); });

const slotOf = (trainerId, memberId, startAt, appointmentId) => ({ gymId: 'gymA', trainerId, memberId, appointmentId, slotKey: h.slotKeyOf(startAt), startAt, createdAt: serverTimestamp() });
const review = (overrides = {}) => ({ gymId: 'gymA', trainerId: 'trainerA', memberId: 'memberA', memberName: 'Üye A', appointmentId: 'apptCompleted', rating: 5, comment: 'Çok iyiydi', createdAt: serverTimestamp(), ...overrides });

test('RT-10 üye başka bir üye adına randevu oluşturamaz', async () => {
  const db = h.as(env, 'memberA');
  const start = h.fromNow(6 * h.DAY);
  await h.assertFails(setDoc(doc(db, 'appointments', 'baskasiAdina'), h.appointment('trainerA', 'memberA2', start, 'pending')));
  await h.assertFails(setDoc(doc(db, 'appointments', 'onayliDogmus'), h.appointment('trainerA', 'memberA', start, 'approved')));
  await h.assertFails(setDoc(doc(db, 'appointments', 'gecmiste'), h.appointment('trainerA', 'memberA', h.fromNow(-h.HOUR), 'pending')));
  await h.assertFails(setDoc(doc(db, 'appointments', 'gecersizUyelik'), h.appointment('trainerA', 'memberA', start, 'pending', { membershipId: 'mExpired' })));
  await h.assertFails(setDoc(doc(db, 'appointments', 'baskasininUyeligi'), h.appointment('trainerA', 'memberA', start, 'pending', { membershipId: 'mA2' })));
});

test('Üye: geçerli üyelikle randevu ister; randevu ve saat kilidi aynı toplu yazmada oluşur', async () => {
  const db = h.as(env, 'memberA');
  const start = h.fromNow(6 * h.DAY);
  const batch = writeBatch(db);
  batch.set(doc(db, 'appointments', 'yeniRandevu'), h.appointment('trainerA', 'memberA', start, 'pending'));
  batch.set(doc(db, 'appointment_slots', `trainerA_${h.slotKeyOf(start)}`), slotOf('trainerA', 'memberA', start, 'yeniRandevu'));
  await h.assertSucceeds(batch.commit());
  await h.assertSucceeds(getDoc(doc(db, 'appointments', 'yeniRandevu')));
  await h.assertSucceeds(getDocs(query(collection(db, 'appointments'), where('memberId', '==', 'memberA'))));
  await h.assertSucceeds(getDocs(query(collection(db, 'appointment_slots'), where('gymId', '==', 'gymA'), where('trainerId', '==', 'trainerA'))));
});

test('RT-11 dolu bir antrenör saatine ikinci kilit kaydı oluşturulamaz', async () => {
  const other = h.as(env, 'memberA2');
  const takenId = `trainerA_${h.slotKeyOf(t.inThreeDays)}`;
  await h.assertFails(setDoc(doc(other, 'appointment_slots', takenId), slotOf('trainerA', 'memberA2', t.inThreeDays, 'ikinci')));
  // Randevu ve kilit tek toplu yazmadır; kilit reddedilince randevu da yazılmaz.
  const batch = writeBatch(other);
  batch.set(doc(other, 'appointments', 'ikinci'), h.appointment('trainerA', 'memberA2', t.inThreeDays, 'pending'));
  batch.set(doc(other, 'appointment_slots', takenId), slotOf('trainerA', 'memberA2', t.inThreeDays, 'ikinci'));
  await h.assertFails(batch.commit());
  // Kimliği saatle uyuşmayan kilit de yazılamaz.
  const free = h.fromNow(7 * h.DAY);
  await h.assertFails(setDoc(doc(other, 'appointment_slots', 'trainerA_uydurma'), slotOf('trainerA', 'memberA2', free, 'x')));
  await h.assertFails(setDoc(doc(other, 'appointment_slots', `trainerA_${h.slotKeyOf(free)}`), slotOf('trainerA', 'memberA', free, 'x'))); // başkası adına
});

test('RT-12 üye kendi randevusunu approved ya da completed yapamaz', async () => {
  const db = h.as(env, 'memberA');
  await h.assertFails(updateDoc(doc(db, 'appointments', 'apptPending'), { status: 'approved' }));
  await h.assertFails(updateDoc(doc(db, 'appointments', 'apptApproved'), { status: 'completed' }));
  await h.assertFails(updateDoc(doc(db, 'appointments', 'apptStarted'), { status: 'completed' }));
  await h.assertFails(updateDoc(doc(db, 'appointments', 'apptPending'), { startAt: h.fromNow(9 * h.DAY) }));
  await h.assertFails(updateDoc(doc(db, 'appointments', 'apptPending'), { trainerId: 'trainerA2' }));
});

test('RT-13 antrenör başka antrenörün randevusunu güncelleyemez', async () => {
  const db = h.as(env, 'trainerA');
  await h.assertFails(updateDoc(doc(db, 'appointments', 'apptOther'), { status: 'approved' }));
  await h.assertFails(updateDoc(doc(db, 'appointments', 'apptOther'), { status: 'rejected' }));
  await h.assertFails(getDoc(doc(db, 'appointments', 'apptOther')));
});

test('RT-14 üye iptal süresi geçtikten sonra randevusunu iptal edemez', async () => {
  const db = h.as(env, 'memberA');
  // Salonun iptal süresi 12 saat; randevuya 2 saat var.
  await h.assertFails(updateDoc(doc(db, 'appointments', 'apptSoon'), { status: 'cancelled', cancelledBy: 'memberA', updatedAt: serverTimestamp() }));
});

test('Üye: iptal süresi içinde bekleyen ve onaylı randevusunu iptal eder, kilidi siler', async () => {
  const db = h.as(env, 'memberA');
  const batch = writeBatch(db);
  batch.update(doc(db, 'appointments', 'apptPending'), { status: 'cancelled', cancelledBy: 'memberA', cancelReason: 'Gelemiyorum', updatedAt: serverTimestamp() });
  batch.delete(doc(db, 'appointment_slots', `trainerA_${h.slotKeyOf(t.inThreeDays)}`));
  await h.assertSucceeds(batch.commit());
  await h.assertSucceeds(updateDoc(doc(db, 'appointments', 'apptApproved'), { status: 'cancelled', cancelledBy: 'memberA', updatedAt: serverTimestamp() }));
});

test('RT-15 antrenör ders saati gelmeden randevuyu completed yapamaz', async () => {
  const db = h.as(env, 'trainerA');
  await h.assertFails(updateDoc(doc(db, 'appointments', 'apptApproved'), { status: 'completed' }));
  await h.assertFails(updateDoc(doc(db, 'appointments', 'apptSoon'), { status: 'no_show' }));
  await h.assertFails(updateDoc(doc(db, 'appointments', 'apptPending'), { status: 'completed' }));
  await h.assertFails(updateDoc(doc(db, 'appointments', 'apptCompleted'), { status: 'approved' })); // geri dönüş yok
});

test('Antrenör: talebi onaylar, reddeder, iptal eder ve ders saatinden sonra tamamlandı işaretler', async () => {
  const db = h.as(env, 'trainerA');
  await h.assertSucceeds(getDocs(query(collection(db, 'appointments'), where('trainerId', '==', 'trainerA'))));
  await h.assertSucceeds(updateDoc(doc(db, 'appointments', 'apptPending'), { status: 'approved', responseNote: 'Görüşmek üzere', updatedAt: serverTimestamp() }));
  await h.assertSucceeds(updateDoc(doc(db, 'appointments', 'apptStarted'), { status: 'completed', updatedAt: serverTimestamp() }));
  await h.assertSucceeds(updateDoc(doc(db, 'appointments', 'apptApproved'), { status: 'cancelled', cancelledBy: 'trainerA', cancelReason: 'Rahatsızım', updatedAt: serverTimestamp() }));
  await h.assertSucceeds(deleteDoc(doc(db, 'appointment_slots', `trainerA_${h.slotKeyOf(t.inThreeDays)}`)));
});

test('Salon yöneticisi: salonundaki randevuları görür ve iptal eder; onaylayamaz', async () => {
  const db = h.as(env, 'ownerA');
  await h.assertSucceeds(getDocs(query(collection(db, 'appointments'), where('gymId', '==', 'gymA'))));
  await h.assertSucceeds(updateDoc(doc(db, 'appointments', 'apptSoon'), { status: 'cancelled', cancelledBy: 'ownerA', cancelReason: 'Salon kapalı', updatedAt: serverTimestamp() }));
  await h.assertFails(updateDoc(doc(db, 'appointments', 'apptPending'), { status: 'approved' }));
  await h.assertFails(updateDoc(doc(h.as(env, 'ownerB'), 'appointments', 'apptPending'), { status: 'cancelled' }));
});

test('RT-18 tamamlanmamış randevuya ve aynı randevuya ikinci kez değerlendirme yazılamaz', async () => {
  const db = h.as(env, 'memberA');
  await h.assertFails(setDoc(doc(db, 'trainer_reviews', 'apptApproved'), review({ appointmentId: 'apptApproved' })));
  await h.assertFails(setDoc(doc(db, 'trainer_reviews', 'apptPending'), review({ appointmentId: 'apptPending' })));
  await h.assertSucceeds(setDoc(doc(db, 'trainer_reviews', 'apptCompleted'), review()));
  await h.assertFails(setDoc(doc(db, 'trainer_reviews', 'apptCompleted'), review({ rating: 1 }))); // ikinci kez: güncelleme sayılır
  await h.assertFails(updateDoc(doc(db, 'trainer_reviews', 'apptCompleted'), { rating: 1 }));
});

test('Değerlendirme: yalnızca randevunun üyesi, 1–5 puanla, doğru antrenöre yazar; yazan siler', async () => {
  const db = h.as(env, 'memberA');
  await h.assertFails(setDoc(doc(db, 'trainer_reviews', 'apptCompleted'), review({ rating: 6 })));
  await h.assertFails(setDoc(doc(db, 'trainer_reviews', 'apptCompleted'), review({ rating: 0 })));
  await h.assertFails(setDoc(doc(db, 'trainer_reviews', 'apptCompleted'), review({ rating: 4.5 })));
  await h.assertFails(setDoc(doc(db, 'trainer_reviews', 'apptCompleted'), review({ trainerId: 'trainerA2' })));
  await h.assertFails(setDoc(doc(db, 'trainer_reviews', 'baskaKimlik'), review()));
  await h.assertFails(setDoc(doc(h.as(env, 'memberA2'), 'trainer_reviews', 'apptCompleted'), review({ memberId: 'memberA2' })));
  await h.assertSucceeds(setDoc(doc(db, 'trainer_reviews', 'apptCompleted'), review()));
  await h.assertSucceeds(getDoc(doc(h.as(env, 'memberA2'), 'trainer_reviews', 'apptCompleted'))); // aynı salon okur
  await h.assertFails(getDoc(doc(h.as(env, 'memberB'), 'trainer_reviews', 'apptCompleted')));
  await h.assertFails(deleteDoc(doc(h.as(env, 'trainerA'), 'trainer_reviews', 'apptCompleted')));
  await h.assertSucceeds(deleteDoc(doc(db, 'trainer_reviews', 'apptCompleted')));
});

test('Antrenör: kendi profilini ve müsaitliğini yönetir; salon yöneticisi profil açar', async () => {
  const trainer = h.as(env, 'trainerA');
  await h.assertSucceeds(updateDoc(doc(trainer, 'trainer_profiles', 'trainerA'), { bio: '10 yıllık deneyim', specialties: ['strength', 'mobility'], updatedAt: serverTimestamp() }));
  await h.assertFails(updateDoc(doc(trainer, 'trainer_profiles', 'trainerA'), { isActive: false }));
  await h.assertFails(updateDoc(doc(trainer, 'trainer_profiles', 'trainerA2'), { bio: 'x' }));
  await h.assertSucceeds(setDoc(doc(trainer, 'trainer_availability', 'yeni'), { gymId: 'gymA', trainerId: 'trainerA', weekday: 2, startTime: '14:00', endTime: '18:00', isActive: true, createdAt: serverTimestamp() }));
  await h.assertFails(setDoc(doc(trainer, 'trainer_availability', 'baskasiAdina'), { gymId: 'gymA', trainerId: 'trainerA2', weekday: 2, startTime: '14:00', endTime: '18:00', isActive: true }));
  await h.assertSucceeds(updateDoc(doc(trainer, 'trainer_availability', 'availA'), { isActive: false, updatedAt: serverTimestamp() }));
  await h.assertSucceeds(deleteDoc(doc(trainer, 'trainer_availability', 'availA')));

  const owner = h.as(env, 'ownerA');
  await h.assertSucceeds(setDoc(doc(owner, 'trainer_profiles', 'memberA2'), { gymId: 'gymA', userId: 'memberA2', fullName: 'Üye A İki', fullNameLower: 'üye a iki', specialties: [], experienceYears: 0, isAcceptingClients: true, isActive: true, createdAt: serverTimestamp() }));
  await h.assertSucceeds(updateDoc(doc(owner, 'trainer_profiles', 'trainerA2'), { isActive: false, updatedAt: serverTimestamp() }));
  await h.assertFails(setDoc(doc(owner, 'trainer_profiles', 'memberB'), { gymId: 'gymB', userId: 'memberB', fullName: 'Üye B', fullNameLower: 'üye b', specialties: [], experienceYears: 0, isAcceptingClients: true, isActive: true }));

  const member = h.as(env, 'memberA');
  await h.assertSucceeds(getDocs(query(collection(member, 'trainer_profiles'), where('gymId', '==', 'gymA'))));
  await h.assertSucceeds(getDocs(query(collection(member, 'trainer_availability'), where('gymId', '==', 'gymA'), where('trainerId', '==', 'trainerA'))));
  await h.assertFails(getDoc(doc(h.as(env, 'memberB'), 'trainer_profiles', 'trainerA')));
});

test('Öğrenci ilişkisi: salon yöneticisi atar; antrenör randevuya dayanarak kurar; üye sonlandırır', async () => {
  const link = (trainerId, memberId, overrides = {}) => ({ gymId: 'gymA', trainerId, trainerName: trainerId, memberId, memberName: memberId, status: 'active', source: 'assigned', startedAt: serverTimestamp(), createdBy: 'ownerA', createdAt: serverTimestamp(), ...overrides });
  const owner = h.as(env, 'ownerA');
  await h.assertSucceeds(setDoc(doc(owner, 'trainer_clients', 'trainerA_memberA2'), link('trainerA', 'memberA2')));
  await h.assertFails(setDoc(doc(owner, 'trainer_clients', 'yanlisKimlik'), link('trainerA2', 'memberA')));

  const trainer = h.as(env, 'trainerA2');
  // Antrenör randevusu olmayan üyeyi kendine öğrenci yapamaz.
  await h.assertFails(setDoc(doc(trainer, 'trainer_clients', 'trainerA2_memberA'), link('trainerA2', 'memberA', { source: 'appointment', sourceAppointmentId: 'apptPending', createdBy: 'trainerA2' })));
  await h.assertFails(setDoc(doc(trainer, 'trainer_clients', 'trainerA2_memberA'), link('trainerA2', 'memberA', { source: 'appointment', createdBy: 'trainerA2' })));
  await h.assertSucceeds(updateDoc(doc(trainer, 'trainer_clients', 'trainerA2_memberA2'), { status: 'ended', endedAt: serverTimestamp(), updatedAt: serverTimestamp() }));

  const trainerA = h.as(env, 'trainerA');
  await h.adminSet(env, 'trainer_clients', 'trainerA_memberA', { ...link('trainerA', 'memberA'), status: 'ended', startedAt: h.fromNow(-h.DAY), createdAt: h.fromNow(-h.DAY) });
  await h.assertSucceeds(updateDoc(doc(trainerA, 'trainer_clients', 'trainerA_memberA'), { status: 'active', startedAt: serverTimestamp(), updatedAt: serverTimestamp() }));
  await h.assertFails(updateDoc(doc(trainerA, 'trainer_clients', 'trainerA_memberA'), { memberId: 'memberA2' }));

  const member = h.as(env, 'memberA');
  await h.assertSucceeds(getDoc(doc(member, 'trainer_clients', 'trainerA_memberA')));
  await h.assertSucceeds(updateDoc(doc(member, 'trainer_clients', 'trainerA_memberA'), { status: 'ended', endedAt: serverTimestamp(), updatedAt: serverTimestamp() }));
  await h.assertFails(updateDoc(doc(member, 'trainer_clients', 'trainerA_memberA'), { status: 'active' }));
  await h.assertFails(getDoc(doc(member, 'trainer_clients', 'trainerA2_memberA2')));
});

test('Platform yöneticisi: antrenörü üyeye çevirirken randevuları okur, profili kapatır, öğrenci ilişkisini yalnızca sonlandırır', async () => {
  const db = h.as(env, 'admin');
  await h.assertSucceeds(getDocs(query(collection(db, 'appointments'), where('gymId', '==', 'gymA'), where('trainerId', '==', 'trainerA'), where('startAt', '>', h.fromNow(0)))));
  await h.assertSucceeds(getDocs(query(collection(db, 'trainer_clients'), where('gymId', '==', 'gymA'), where('trainerId', '==', 'trainerA'), where('status', '==', 'active'))));
  const batch = writeBatch(db);
  batch.update(doc(db, 'users', 'trainerA'), { role: 'member', updatedAt: serverTimestamp() });
  batch.update(doc(db, 'trainer_profiles', 'trainerA'), { isActive: false, updatedAt: serverTimestamp() });
  batch.update(doc(db, 'trainer_clients', 'trainerA_memberA'), { status: 'ended', endedAt: serverTimestamp(), updatedAt: serverTimestamp() });
  await h.assertSucceeds(batch.commit());
  // Yönetici ilişkiyi yeniden etkinleştiremez, oluşturamaz; randevuyu değiştiremez.
  await h.assertFails(updateDoc(doc(db, 'trainer_clients', 'trainerA_memberA'), { status: 'active', updatedAt: serverTimestamp() }));
  await h.assertFails(updateDoc(doc(db, 'trainer_clients', 'trainerA2_memberA2'), { memberId: 'memberA' }));
  await h.assertFails(updateDoc(doc(db, 'appointments', 'apptPending'), { status: 'cancelled' }));
});

test('Salon yöneticisi: antrenörünün yaklaşan randevularını ve etkin öğrencilerini sorgular; başka salonunkini sorgulayamaz', async () => {
  const db = h.as(env, 'ownerA');
  await h.assertSucceeds(getDocs(query(collection(db, 'appointments'), where('gymId', '==', 'gymA'), where('trainerId', '==', 'trainerA'), where('startAt', '>', h.fromNow(0)))));
  await h.assertSucceeds(getDocs(query(collection(db, 'trainer_clients'), where('gymId', '==', 'gymA'), where('trainerId', '==', 'trainerA'), where('status', '==', 'active'))));
  await h.assertFails(getDocs(query(collection(db, 'appointments'), where('gymId', '==', 'gymB'), where('trainerId', '==', 'trainerA'), where('startAt', '>', h.fromNow(0)))));
  await h.assertFails(getDocs(query(collection(db, 'appointments'), where('trainerId', '==', 'trainerA'))));
});
