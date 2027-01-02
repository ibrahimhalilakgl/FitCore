// P-14.1 – Kural testleri: salonlar arası yalıtım (AC-14.7)
//
// Salon A'nın yöneticisi, antrenörü ve üyesi, Salon B'ye ait üye, üyelik,
// ödeme, giriş, randevu, duyuru ve salona özel katalog kaydını ne kimliğiyle
// okuyabilir ne sorgulayabilir ne de değiştirebilir.
const { after, before, beforeEach, test } = require('node:test');
const { collection, deleteDoc, doc, getDoc, getDocs, query, serverTimestamp, setDoc, updateDoc, where } = require('firebase/firestore');
const h = require('../helpers/setup');

let env;
before(async () => { env = await h.createEnv(); });
after(async () => { await env.cleanup(); });
beforeEach(async () => {
  await h.seed(env);
  // Salon B'nin bir antrenörü ve randevusu (ortak örnek veride yoktur).
  await h.adminSet(env, 'users', 'trainerB', {
    email: 'trainerb@ornek.test', fullName: 'Antrenör B', fullNameLower: 'antrenör b',
    role: 'trainer', gymId: 'gymB', isActive: true,
  });
  await h.adminSet(env, 'appointments', 'apptB', {
    gymId: 'gymB', trainerId: 'trainerB', trainerName: 'Antrenör B', memberId: 'memberB', memberName: 'Üye B',
    membershipId: 'mB', startAt: h.fromNow(3 * 24 * 60 * 60 * 1000), endAt: h.fromNow(3 * 24 * 60 * 60 * 1000 + 3600000),
    slotKey: '209901010900', status: 'approved',
  });
  await h.adminSet(env, 'supplements', 'supGymB', {
    gymId: 'gymB', name: 'Salon B Karışımı', nameLower: 'salon b karışımı', category: 'other',
    defaultDosage: 'Günde 1', isActive: true, createdBy: 'ownerB',
  });
});

// Salon B'ye ait kayıtlar: koleksiyon ve kimlik.
const gymBRecords = [
  ['users', 'memberB'],
  ['memberships', 'mB'],
  ['payments', 'payB'],
  ['gym_visits', 'visitB'],
  ['appointments', 'apptB'],
  ['announcements', 'annGymB'],
  ['exercises', 'exGymB'],
  ['supplements', 'supGymB'],
];
const gymAUsers = ['ownerA', 'trainerA', 'memberA'];

test('Salon yöneticisi, antrenör ve üye: Salon B\'nin üye, üyelik, ödeme, giriş, randevu, duyuru ve katalog kaydını kimliğiyle okuyamaz', async () => {
  for (const who of gymAUsers) {
    const db = h.as(env, who);
    for (const [name, id] of gymBRecords) {
      await h.assertFails(getDoc(doc(db, name, id)));
    }
  }
  // Salon B'nin kendi kullanıcıları aynı kayıtları okuyabilir (testin kendisi doğru kayda bakıyor).
  const ownerB = h.as(env, 'ownerB');
  for (const [name, id] of gymBRecords) {
    await h.assertSucceeds(getDoc(doc(ownerB, name, id)));
  }
});

test('Salon yöneticisi, antrenör ve üye: Salon B\'nin kayıtlarını salon koşuluyla sorgulayamaz', async () => {
  for (const who of gymAUsers) {
    const db = h.as(env, who);
    for (const [name] of gymBRecords) {
      await h.assertFails(getDocs(query(collection(db, name), where('gymId', '==', 'gymB'))));
    }
    // İki salonu birlikte isteyen sorgu da reddedilir.
    await h.assertFails(getDocs(query(collection(db, 'announcements'), where('gymId', 'in', ['gymA', 'gymB']))));
    await h.assertFails(getDocs(query(collection(db, 'exercises'), where('gymId', 'in', ['global', 'gymA', 'gymB']))));
  }
});

test('Salon yöneticisi: Salon B\'nin kaydını değiştiremez, silemez ve Salon B adına kayıt oluşturamaz', async () => {
  const db = h.as(env, 'ownerA');
  const stamp = { updatedAt: serverTimestamp() };
  await h.assertFails(updateDoc(doc(db, 'users', 'memberB'), { isActive: false, ...stamp }));
  await h.assertFails(updateDoc(doc(db, 'memberships', 'mB'), { status: 'cancelled', ...stamp }));
  await h.assertFails(updateDoc(doc(db, 'payments', 'payB'), { status: 'voided', voidReason: 'yetkisiz', voidedAt: serverTimestamp() }));
  await h.assertFails(updateDoc(doc(db, 'appointments', 'apptB'), { status: 'cancelled', ...stamp }));
  await h.assertFails(updateDoc(doc(db, 'announcements', 'annGymB'), { title: 'Değişti', ...stamp }));
  await h.assertFails(deleteDoc(doc(db, 'announcements', 'annGymB')));
  await h.assertFails(updateDoc(doc(db, 'exercises', 'exGymB'), { isActive: false, ...stamp }));
  await h.assertFails(updateDoc(doc(db, 'gyms', 'gymB'), { name: 'Ele geçirildi', ...stamp }));
  await h.assertFails(setDoc(doc(db, 'announcements', 'sahte'), {
    gymId: 'gymB', title: 'Sahte duyuru', body: 'Bu duyuru yazılamamalı.', audience: 'all', isPinned: false,
    publishedAt: h.fromNow(0), createdBy: 'ownerA', createdByName: 'Sahip A', createdAt: serverTimestamp(),
  }));
});
