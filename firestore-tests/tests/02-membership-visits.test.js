// P-2.10 – Kural testleri: membership_packages, memberships, payments, gym_visits
const { after, before, beforeEach, test } = require('node:test');
const { collection, deleteDoc, doc, getDoc, getDocs, query, serverTimestamp, setDoc, updateDoc, where } = require('firebase/firestore');
const h = require('../helpers/setup');

let env;
before(async () => { env = await h.createEnv(); });
after(async () => { await env.cleanup(); });
beforeEach(async () => { await h.seed(env); });

const newVisit = (overrides = {}) => ({ gymId: 'gymA', memberId: 'memberA', memberName: 'Üye A', membershipId: 'mA', checkInAt: serverTimestamp(), checkOutAt: null, method: 'qr', autoClosed: false, createdBy: 'ownerA', createdAt: serverTimestamp(), ...overrides });
const newPayment = (overrides = {}) => ({ gymId: 'gymA', memberId: 'memberA', memberName: 'Üye A', membershipId: 'mA', type: 'membership', amount: 1500, method: 'cash', paidAt: serverTimestamp(), status: 'completed', createdBy: 'ownerA', createdAt: serverTimestamp(), ...overrides });

test('RT-06 salon yöneticisi başka salonun üyelik, ödeme ve giriş kayıtlarını okuyamaz', async () => {
  const db = h.as(env, 'ownerA');
  await h.assertFails(getDoc(doc(db, 'memberships', 'mB')));
  await h.assertFails(getDoc(doc(db, 'payments', 'payB')));
  await h.assertFails(getDoc(doc(db, 'gym_visits', 'visitB')));
  await h.assertFails(getDocs(query(collection(db, 'memberships'), where('gymId', '==', 'gymB'))));
  await h.assertFails(getDocs(collection(db, 'payments')));
});

test('Salon yöneticisi: kendi salonunun üyelik, ödeme ve girişlerini okur ve listeler', async () => {
  const db = h.as(env, 'ownerA');
  await h.assertSucceeds(getDoc(doc(db, 'memberships', 'mA')));
  await h.assertSucceeds(getDocs(query(collection(db, 'memberships'), where('gymId', '==', 'gymA'))));
  await h.assertSucceeds(getDocs(query(collection(db, 'payments'), where('gymId', '==', 'gymA'))));
  await h.assertSucceeds(getDocs(query(collection(db, 'gym_visits'), where('gymId', '==', 'gymA'))));
});

test('RT-07 üye başka üyenin üyeliğini okuyamaz ve kendine üyelik oluşturamaz', async () => {
  const db = h.as(env, 'memberA');
  await h.assertFails(getDoc(doc(db, 'memberships', 'mA2')));
  await h.assertFails(getDocs(query(collection(db, 'memberships'), where('gymId', '==', 'gymA'))));
  await h.assertFails(setDoc(doc(db, 'memberships', 'kendime'), h.membership('gymA', 'memberA', { createdBy: 'memberA' })));
  await h.assertFails(updateDoc(doc(db, 'memberships', 'mA'), { endDate: h.fromNow(365 * h.DAY) }));
});

test('Üye: kendi üyeliğini, ödemesini ve giriş geçmişini okur', async () => {
  const db = h.as(env, 'memberA');
  await h.assertSucceeds(getDoc(doc(db, 'memberships', 'mA')));
  await h.assertSucceeds(getDocs(query(collection(db, 'memberships'), where('memberId', '==', 'memberA'))));
  await h.assertSucceeds(getDoc(doc(db, 'payments', 'payA')));
  await h.assertSucceeds(getDocs(query(collection(db, 'gym_visits'), where('memberId', '==', 'memberA'))));
  await h.assertSucceeds(getDoc(doc(db, 'membership_packages', 'paket_gymA')));
});

test('Salon yöneticisi: paket ekler, üyelik verir, dondurur; başka salona ve salonsuz üyeye veremez', async () => {
  const db = h.as(env, 'ownerA');
  await h.assertSucceeds(setDoc(doc(db, 'membership_packages', 'yeniPaket'), { gymId: 'gymA', name: '3 Aylık', durationDays: 90, price: 4000, isActive: true, createdAt: serverTimestamp() }));
  await h.assertFails(setDoc(doc(db, 'membership_packages', 'yabanciPaket'), { gymId: 'gymB', name: '3 Aylık', durationDays: 90, price: 4000, isActive: true }));
  await h.assertSucceeds(updateDoc(doc(db, 'membership_packages', 'paket_gymA'), { price: 1600, updatedAt: serverTimestamp() }));

  await h.assertSucceeds(setDoc(doc(db, 'memberships', 'yeniUyelik'), h.membership('gymA', 'memberA2')));
  await h.assertFails(setDoc(doc(db, 'memberships', 'yabanci'), h.membership('gymA', 'memberB'))); // üye başka salonda
  await h.assertFails(setDoc(doc(db, 'memberships', 'salonsuz'), h.membership('gymA', 'newbie')));
  await h.assertFails(setDoc(doc(db, 'memberships', 'tersTarih'), h.membership('gymA', 'memberA2', { startDate: h.fromNow(h.DAY), endDate: h.fromNow(-h.DAY) })));
  await h.assertFails(setDoc(doc(db, 'memberships', 'dondurulmus'), h.membership('gymA', 'memberA2', { status: 'frozen' })));

  await h.assertSucceeds(updateDoc(doc(db, 'memberships', 'mA'), { status: 'frozen', freezeStartDate: serverTimestamp(), updatedAt: serverTimestamp() }));
  await h.assertFails(updateDoc(doc(db, 'memberships', 'mA'), { price: 1 }));
  await h.assertFails(updateDoc(doc(db, 'memberships', 'mA'), { memberId: 'memberA2' }));
  await h.assertFails(deleteDoc(doc(db, 'memberships', 'mA')));
});

test('RT-08 ödeme kaydı silinemez ve tutarı güncellenemez', async () => {
  const db = h.as(env, 'ownerA');
  await h.assertFails(deleteDoc(doc(db, 'payments', 'payA')));
  await h.assertFails(updateDoc(doc(db, 'payments', 'payA'), { amount: 1 }));
  await h.assertFails(updateDoc(doc(db, 'payments', 'payA'), { status: 'voided', amount: 1 }));
  await h.assertFails(updateDoc(doc(db, 'payments', 'payA'), { memberId: 'memberA2' }));
  await h.assertFails(deleteDoc(doc(h.as(env, 'admin'), 'payments', 'payA')));
});

test('Salon yöneticisi: ödeme kaydeder ve iptal eder', async () => {
  const db = h.as(env, 'ownerA');
  await h.assertSucceeds(setDoc(doc(db, 'payments', 'yeniOdeme'), newPayment()));
  await h.assertFails(setDoc(doc(db, 'payments', 'sifir'), newPayment({ amount: 0 })));
  await h.assertFails(setDoc(doc(db, 'payments', 'baskasiAdina'), newPayment({ createdBy: 'ownerB' })));
  await h.assertFails(setDoc(doc(db, 'payments', 'iptalDogmus'), newPayment({ status: 'voided' })));
  await h.assertSucceeds(updateDoc(doc(db, 'payments', 'payA'), { status: 'voided', voidReason: 'Yanlış tutar girildi', voidedAt: serverTimestamp() }));
});

test('RT-09 süresi dolmuş, dondurulmuş ya da başka salona ait üyelikle giriş kaydı oluşturulamaz', async () => {
  const db = h.as(env, 'ownerA');
  await h.assertFails(setDoc(doc(db, 'gym_visits', 'suresiDolmus'), newVisit({ membershipId: 'mExpired' })));
  await h.assertFails(setDoc(doc(db, 'gym_visits', 'dondurulmus'), newVisit({ membershipId: 'mFrozen' })));
  await h.assertFails(setDoc(doc(db, 'gym_visits', 'baskaSalon'), newVisit({ membershipId: 'mB', memberId: 'memberB' })));
  await h.assertFails(setDoc(doc(db, 'gym_visits', 'baskasininUyeligi'), newVisit({ membershipId: 'mA2' }))); // üyelik memberA2'nin
  await h.assertFails(setDoc(doc(db, 'gym_visits', 'olmayan'), newVisit({ membershipId: 'yok' })));
  await h.assertFails(setDoc(doc(db, 'gym_visits', 'cikisliDogmus'), newVisit({ checkOutAt: serverTimestamp() })));
});

test('Salon yöneticisi: geçerli üyelikle giriş kaydı açar ve çıkışı işler; üye açamaz', async () => {
  const db = h.as(env, 'ownerA');
  await h.assertSucceeds(setDoc(doc(db, 'gym_visits', 'yeniGiris'), newVisit({ memberId: 'memberA2', membershipId: 'mA2' })));
  await h.assertSucceeds(updateDoc(doc(db, 'gym_visits', 'visitA'), { checkOutAt: serverTimestamp(), autoClosed: false, updatedAt: serverTimestamp() }));
  await h.assertFails(updateDoc(doc(db, 'gym_visits', 'visitA'), { memberId: 'memberA2' }));
  await h.assertFails(setDoc(doc(h.as(env, 'memberA'), 'gym_visits', 'kendiGirisim'), newVisit({ createdBy: 'memberA' })));
  await h.assertFails(setDoc(doc(h.as(env, 'trainerA'), 'gym_visits', 'antrenorGirisi'), newVisit({ createdBy: 'trainerA' })));
});

test('RT-25 kaydın gymId alanı başka bir salona çevrilemez', async () => {
  const db = h.as(env, 'ownerA');
  await h.assertFails(updateDoc(doc(db, 'memberships', 'mA'), { gymId: 'gymB' }));
  await h.assertFails(updateDoc(doc(db, 'membership_packages', 'paket_gymA'), { gymId: 'gymB' }));
  await h.assertFails(updateDoc(doc(db, 'payments', 'payA'), { gymId: 'gymB' }));
  await h.assertFails(updateDoc(doc(db, 'gym_visits', 'visitA'), { gymId: 'gymB' }));
  await h.assertFails(updateDoc(doc(db, 'trainer_profiles', 'trainerA'), { gymId: 'gymB' }));
  await h.assertFails(updateDoc(doc(db, 'exercises', 'exGymA'), { gymId: 'global' }));
  await h.assertFails(updateDoc(doc(db, 'announcements', 'annGymA'), { gymId: 'gymB' }));
  await h.assertFails(updateDoc(doc(h.as(env, 'trainerA'), 'workout_programs', 'progA'), { gymId: 'gymB' }));
});

test('Askıdaki salonda üyelik, giriş kaydı ve randevu açılamaz', async () => {
  await h.adminSet(env, 'gyms', 'gymA', { ...(await getDoc(doc(h.as(env, 'admin'), 'gyms', 'gymA'))).data(), status: 'suspended' });
  const owner = h.as(env, 'ownerA');
  await h.assertFails(setDoc(doc(owner, 'memberships', 'askida'), h.membership('gymA', 'memberA2')));
  await h.assertFails(setDoc(doc(owner, 'gym_visits', 'askida'), newVisit()));
  await h.assertFails(setDoc(doc(h.as(env, 'memberA'), 'appointments', 'askida'), h.appointment('trainerA', 'memberA', h.fromNow(5 * h.DAY), 'pending')));
});
