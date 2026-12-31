// P-2.10 – Kural testleri: uygulamanın küme 05, 06 ve 07'de yaptığı yazma ve
// sorgular (olumlu senaryolar; AC-5.14, AC-6.18, AC-7.13)
//
// Flutter testlerindeki sahte veritabanı Security Rules uygulamaz. Bu dosya,
// repository'lerin gerçekte gönderdiği kayıtları ve sorguları aynı alanlarla
// emülatöre gönderir; böylece uygulamanın yaptığı iş ile kuralların izin
// verdiği iş arasındaki bir uyumsuzluk burada yakalanır.
const { after, before, beforeEach, test } = require('node:test');
const { addDoc, collection, deleteField, doc, getCountFromServer, getDoc, getDocs, increment, limit, orderBy, query, serverTimestamp, updateDoc, where, writeBatch } = require('firebase/firestore');
const h = require('../helpers/setup');

let env;
before(async () => { env = await h.createEnv(); });
after(async () => { await env.cleanup(); });
beforeEach(async () => { await h.seed(env); });

const stamps = () => ({ createdAt: serverTimestamp(), updatedAt: serverTimestamp() });

/** NotificationRepository.addToBatch ile aynı alanlar. */
function addNotification(db, batch, userId, type, createdBy, relatedId) {
  batch.set(doc(collection(db, 'notifications')), {
    userId, gymId: 'gymA', type, title: 'Başlık', body: 'Metin',
    relatedType: 'memberships', relatedId, isRead: false, createdBy, createdAt: serverTimestamp(),
  });
}

/** AuditLogRepository.addToBatch ile aynı alanlar. */
function addAuditLog(db, batch, actorId, actorRole, action, targetType, targetId) {
  batch.set(doc(collection(db, 'audit_logs')), {
    actorId, actorName: 'İşlemi Yapan', actorRole, gymId: 'gymA', action,
    targetType, targetId, summary: 'Özet', createdAt: serverTimestamp(),
  });
}

test('Salon yöneticisi: üyelik verme toplu yazması (üyelik, ödeme, bildirim, işlem kaydı) kabul edilir', async () => {
  const db = h.as(env, 'ownerA');
  const membership = doc(collection(db, 'memberships'));
  const batch = writeBatch(db);
  batch.set(membership, {
    gymId: 'gymA', memberId: 'memberA2', memberName: 'Üye A İki', packageId: 'paket_gymA',
    packageName: 'Aylık', durationDays: 30, price: 1500, startDate: h.fromNow(30 * h.DAY),
    endDate: h.fromNow(60 * h.DAY), status: 'active', frozenDaysUsed: 0, createdBy: 'ownerA', ...stamps(),
  });
  batch.set(doc(collection(db, 'payments')), {
    gymId: 'gymA', memberId: 'memberA2', memberName: 'Üye A İki', membershipId: membership.id,
    type: 'membership', amount: 1400, method: 'card', paidAt: h.fromNow(0), note: 'İndirimli',
    status: 'completed', createdBy: 'ownerA', ...stamps(),
  });
  addNotification(db, batch, 'memberA2', 'membership_granted', 'ownerA', membership.id);
  addAuditLog(db, batch, 'ownerA', 'gym_owner', 'membership.created', 'memberships', membership.id);
  await h.assertSucceeds(batch.commit());
});

test('Salon yöneticisi: dondurma, devam ettirme, iptal ve hatırlatma toplu yazmaları kabul edilir', async () => {
  const db = h.as(env, 'ownerA');

  const freeze = writeBatch(db);
  freeze.update(doc(db, 'memberships', 'mA'), { status: 'frozen', freezeStartDate: h.fromNow(0), updatedAt: serverTimestamp() });
  addNotification(db, freeze, 'memberA', 'membership_frozen', 'ownerA', 'mA');
  addAuditLog(db, freeze, 'ownerA', 'gym_owner', 'membership.frozen', 'memberships', 'mA');
  await h.assertSucceeds(freeze.commit());

  const resume = writeBatch(db);
  resume.update(doc(db, 'memberships', 'mFrozen'), {
    status: 'active', endDate: h.fromNow(21 * h.DAY), frozenDaysUsed: 1,
    freezeStartDate: deleteField(), updatedAt: serverTimestamp(),
  });
  addNotification(db, resume, 'memberA', 'membership_granted', 'ownerA', 'mFrozen');
  addAuditLog(db, resume, 'ownerA', 'gym_owner', 'membership.resumed', 'memberships', 'mFrozen');
  await h.assertSucceeds(resume.commit());

  const cancel = writeBatch(db);
  cancel.update(doc(db, 'memberships', 'mA2'), {
    status: 'cancelled', cancelReason: 'Üye taşındı', cancelledAt: h.fromNow(0), updatedAt: serverTimestamp(),
  });
  addNotification(db, cancel, 'memberA2', 'membership_cancelled', 'ownerA', 'mA2');
  addAuditLog(db, cancel, 'ownerA', 'gym_owner', 'membership.cancelled', 'memberships', 'mA2');
  await h.assertSucceeds(cancel.commit());

  const reminder = writeBatch(db);
  reminder.update(doc(db, 'memberships', 'mFrozen'), { lastReminderAt: h.fromNow(0), updatedAt: serverTimestamp() });
  addNotification(db, reminder, 'memberA', 'membership_expiring', 'ownerA', 'mFrozen');
  await h.assertSucceeds(reminder.commit());
});

test('Salon yöneticisi: süresi dolan üyelikleri toplu olarak "expired" yapar', async () => {
  const db = h.as(env, 'ownerA');
  const ended = await h.assertSucceeds(getDocs(query(
    collection(db, 'memberships'),
    where('gymId', '==', 'gymA'), where('status', '==', 'active'), where('endDate', '<', h.fromNow(0)),
  )));
  const batch = writeBatch(db);
  for (const snapshot of ended.docs) {
    batch.update(snapshot.ref, { status: 'expired', updatedAt: serverTimestamp() });
  }
  await h.assertSucceeds(batch.commit());
});

test('Salon yöneticisi: ödeme iptali yalnızca üç alanla kabul edilir; başka alan değişirse reddedilir', async () => {
  const db = h.as(env, 'ownerA');

  // updatedAt da yazılsaydı kural reddederdi; repository bu yüzden yazmaz.
  await h.assertFails(updateDoc(doc(db, 'payments', 'payA'), {
    status: 'voided', voidReason: 'Hatalı kayıt', voidedAt: h.fromNow(0), updatedAt: serverTimestamp(),
  }));

  const batch = writeBatch(db);
  batch.update(doc(db, 'payments', 'payA'), { status: 'voided', voidReason: 'Hatalı kayıt', voidedAt: h.fromNow(0) });
  addAuditLog(db, batch, 'ownerA', 'gym_owner', 'payment.voided', 'payments', 'payA');
  await h.assertSucceeds(batch.commit());
});

test('Salon yöneticisi: üyelikten bağımsız ödeme ekler', async () => {
  const db = h.as(env, 'ownerA');
  await h.assertSucceeds(addDoc(collection(db, 'payments'), {
    gymId: 'gymA', memberId: 'memberA', memberName: 'Üye A', type: 'pt', amount: 600.5,
    method: 'transfer', paidAt: h.fromNow(0), status: 'completed', createdBy: 'ownerA', ...stamps(),
  }));
});

test('Salon yöneticisi: üyeler ve üye detayı ekranlarının sorguları kabul edilir', async () => {
  const db = h.as(env, 'ownerA');
  // S32: salonun üyelikleri ve üyeleri
  await h.assertSucceeds(getDocs(query(
    collection(db, 'memberships'),
    where('gymId', '==', 'gymA'), where('status', 'in', ['active', 'frozen', 'expired']), orderBy('endDate'),
  )));
  await h.assertSucceeds(getDocs(query(
    collection(db, 'users'),
    where('gymId', '==', 'gymA'), where('role', '==', 'member'), orderBy('fullNameLower'), limit(500),
  )));
  await h.assertSucceeds(getDocs(query(
    collection(db, 'users'),
    where('gymId', '==', 'gymA'), where('role', '==', 'member'),
    where('fullNameLower', '>=', 'ü'), where('fullNameLower', '<', 'ü\uf8ff'), orderBy('fullNameLower'), limit(500),
  )));
  // Dondurma hakkı dolanların bulunması
  await h.assertSucceeds(getDocs(query(collection(db, 'memberships'), where('gymId', '==', 'gymA'), where('status', '==', 'frozen'))));
  // S33 ve S34: üyenin üyelik geçmişi ve ödemeleri
  await h.assertSucceeds(getDocs(query(collection(db, 'memberships'), where('gymId', '==', 'gymA'), where('memberId', '==', 'memberA'))));
  await h.assertSucceeds(getDocs(query(collection(db, 'payments'), where('gymId', '==', 'gymA'), where('memberId', '==', 'memberA'))));
  await h.assertSucceeds(getDoc(doc(db, 'users', 'memberA')));
  // Gelir raporu: salonun tarih aralığındaki ödemeleri
  await h.assertSucceeds(getDocs(query(
    collection(db, 'payments'),
    where('gymId', '==', 'gymA'), where('paidAt', '>=', h.fromNow(-30 * h.DAY)), where('paidAt', '<', h.fromNow(h.DAY)),
    orderBy('paidAt', 'desc'),
  )));
  // Salonla sınırlanmamış sorgu reddedilir.
  await h.assertFails(getDocs(query(collection(db, 'memberships'), where('memberId', '==', 'memberA'))));
});

test('Üye: Üyeliğim ekranının sorguları kabul edilir; başkasının kayıtlarını sorgulayamaz', async () => {
  const db = h.as(env, 'memberA');
  await h.assertSucceeds(getDocs(query(collection(db, 'memberships'), where('memberId', '==', 'memberA'), orderBy('startDate', 'desc'))));
  await h.assertSucceeds(getDocs(query(collection(db, 'payments'), where('memberId', '==', 'memberA'), orderBy('paidAt', 'desc'))));
  await h.assertFails(getDocs(query(collection(db, 'memberships'), where('memberId', '==', 'memberA2'), orderBy('startDate', 'desc'))));
  await h.assertFails(getDocs(query(collection(db, 'payments'), where('memberId', '==', 'memberA2'), orderBy('paidAt', 'desc'))));
});

test('Salon yöneticisi: paket ekler ve günceller; başka salona paket ekleyemez', async () => {
  const db = h.as(env, 'ownerA');
  await h.assertSucceeds(getDocs(query(collection(db, 'membership_packages'), where('gymId', '==', 'gymA'))));
  await h.assertSucceeds(addDoc(collection(db, 'membership_packages'), {
    gymId: 'gymA', name: 'Üç Aylık', description: 'Sınırsız giriş', durationDays: 90, price: 4000, isActive: true, ...stamps(),
  }));
  await h.assertSucceeds(updateDoc(doc(db, 'membership_packages', 'paket_gymA'), {
    name: 'Aylık', description: deleteField(), durationDays: 31, price: 1600, isActive: false, updatedAt: serverTimestamp(),
  }));
  await h.assertFails(addDoc(collection(db, 'membership_packages'), {
    gymId: 'gymB', name: 'Sızma', durationDays: 30, price: 1, isActive: true, ...stamps(),
  }));
});

test('Salon yöneticisi: salon ayarlarını kaydeder', async () => {
  const db = h.as(env, 'ownerA');
  await h.assertSucceeds(updateDoc(doc(db, 'gyms', 'gymA'), {
    name: 'Salon A Plus', nameLower: 'salon a plus', description: deleteField(), city: 'Ankara',
    address: 'Yeni Mah. 2. Sok. No: 2', phone: '3121234567', themeColor: '#1976D2',
    workingHours: { mon: { open: '08:00', close: '22:00', closed: false }, sun: { open: '09:00', close: '18:00', closed: true } },
    settings: { capacity: 250, freezeMaxDays: 15, appointmentCancelHours: 6, sessionDurationMinutes: 45, modules: { ptAppointments: true, supplements: true } },
    updatedAt: serverTimestamp(),
  }));
});

test('Üye: salon listesi sorguları, salon detayı ve salona katılma kabul edilir', async () => {
  const db = h.as(env, 'newbie');
  // S11: etkin salonlar; şehir süzgeci ve ada göre önek araması
  await h.assertSucceeds(getDocs(query(collection(db, 'gyms'), where('status', '==', 'active'), orderBy('nameLower'), limit(50))));
  await h.assertSucceeds(getDocs(query(collection(db, 'gyms'), where('status', '==', 'active'), where('city', '==', 'Gaziantep'), orderBy('nameLower'), limit(50))));
  await h.assertSucceeds(getDocs(query(
    collection(db, 'gyms'),
    where('status', '==', 'active'), where('nameLower', '>=', 'sa'), where('nameLower', '<', 'sa\uf8ff'), orderBy('nameLower'), limit(50),
  )));
  // S12: salonun etkin paketleri
  await h.assertSucceeds(getDocs(query(collection(db, 'membership_packages'), where('gymId', '==', 'gymA'))));
  // Katılmadan önceki okumalar: başvurusu olmayan kullanıcının (var olmayan) başvuru kaydı ve salon
  await h.assertSucceeds(getDoc(doc(db, 'gym_applications', 'newbie')));
  await h.assertSucceeds(getDoc(doc(db, 'gyms', 'gymA')));
  await h.assertSucceeds(updateDoc(doc(db, 'users', 'newbie'), { gymId: 'gymA', updatedAt: serverTimestamp() }));
});

test('Platform yöneticisi: salonları listeler, askıya alır, yeniden açar ve işlem kaydı yazar', async () => {
  const db = h.as(env, 'admin');
  await h.assertSucceeds(getDocs(query(collection(db, 'gyms'), orderBy('nameLower'), limit(50))));
  await h.assertSucceeds(getDoc(doc(db, 'users', 'ownerA')));

  const suspend = writeBatch(db);
  suspend.update(doc(db, 'gyms', 'gymA'), { status: 'suspended', updatedAt: serverTimestamp() });
  addAuditLog(db, suspend, 'admin', 'super_admin', 'gym.suspended', 'gyms', 'gymA');
  await h.assertSucceeds(suspend.commit());

  const reopen = writeBatch(db);
  reopen.update(doc(db, 'gyms', 'gymS'), { status: 'active', updatedAt: serverTimestamp() });
  addAuditLog(db, reopen, 'admin', 'super_admin', 'gym.reactivated', 'gyms', 'gymS');
  await h.assertSucceeds(reopen.commit());
});

// ---- Küme 07: giriş-çıkış

test('Salon yöneticisi: giriş ve çıkış toplu yazmaları (kayıt ve doluluk sayacı) kabul edilir', async () => {
  const db = h.as(env, 'ownerA');
  const visit = doc(collection(db, 'gym_visits'));

  const checkIn = writeBatch(db);
  checkIn.set(visit, {
    gymId: 'gymA', memberId: 'memberA2', memberName: 'Üye A İki', membershipId: 'mA2',
    checkInAt: h.fromNow(0), method: 'manual', autoClosed: false, createdBy: 'ownerA',
    checkOutAt: null, ...stamps(),
  });
  // Salon kaydında yalnızca sayaç yazılır.
  checkIn.update(doc(db, 'gyms', 'gymA'), { currentOccupancy: increment(1) });
  await h.assertSucceeds(checkIn.commit());

  const checkOut = writeBatch(db);
  checkOut.update(visit, { checkOutAt: h.fromNow(0), updatedAt: serverTimestamp() });
  checkOut.update(doc(db, 'gyms', 'gymA'), { currentOccupancy: increment(-1) });
  await h.assertSucceeds(checkOut.commit());

  // Sayacın gerçek sayıya eşitlenmesi
  await h.assertSucceeds(updateDoc(doc(db, 'gyms', 'gymA'), { currentOccupancy: 1 }));
});

test('Salon yöneticisi: giriş-çıkış ekranının okumaları ve sorguları kabul edilir; başka salonun üyesini okuyamaz', async () => {
  const db = h.as(env, 'ownerA');
  // Okutulan üyenin bulunması
  await h.assertSucceeds(getDoc(doc(db, 'users', 'memberA')));
  // Başka salonun üyesi okunamaz; uygulama bunu "salonunuzun üyesi değil" olarak gösterir.
  await h.assertFails(getDoc(doc(db, 'users', 'memberB')));
  // Üyenin açık kaydı
  await h.assertSucceeds(getDocs(query(
    collection(db, 'gym_visits'),
    where('gymId', '==', 'gymA'), where('memberId', '==', 'memberA'), where('checkOutAt', '==', null),
  )));
  // İçeridekiler
  await h.assertSucceeds(getDocs(query(
    collection(db, 'gym_visits'),
    where('gymId', '==', 'gymA'), where('checkOutAt', '==', null), orderBy('checkInAt', 'desc'),
  )));
  // Bugün
  await h.assertSucceeds(getDocs(query(
    collection(db, 'gym_visits'),
    where('gymId', '==', 'gymA'), where('checkInAt', '>=', h.fromNow(-12 * h.HOUR)), orderBy('checkInAt', 'desc'),
  )));
  // Üye detayındaki son girişler
  await h.assertSucceeds(getDocs(query(collection(db, 'gym_visits'), where('gymId', '==', 'gymA'), where('memberId', '==', 'memberA'))));
  // Açık kayıt sayısı (sayım sorgusu)
  await h.assertSucceeds(getCountFromServer(query(
    collection(db, 'gym_visits'),
    where('gymId', '==', 'gymA'), where('checkOutAt', '==', null),
  )));
});

test('Üye: giriş geçmişini sıralı ve sınırlı sorgular; başkasının geçmişini sorgulayamaz', async () => {
  const db = h.as(env, 'memberA');
  await h.assertSucceeds(getDocs(query(collection(db, 'gym_visits'), where('memberId', '==', 'memberA'), orderBy('checkInAt', 'desc'), limit(20))));
  await h.assertFails(getDocs(query(collection(db, 'gym_visits'), where('memberId', '==', 'memberA2'), orderBy('checkInAt', 'desc'), limit(20))));
});
