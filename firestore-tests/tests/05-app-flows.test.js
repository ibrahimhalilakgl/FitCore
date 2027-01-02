// P-2.10 – Kural testleri: uygulamanın küme 05 – 13'te yaptığı yazma ve sorgular
// (olumlu senaryolar; AC-5.14, AC-6.18, AC-7.13, AC-8.16, AC-9.13, AC-10.11,
// AC-11.10, AC-11.11, AC-12.9, AC-12.10, AC-12.11, AC-13.17, AC-3.17)
//
// Flutter testlerindeki sahte veritabanı Security Rules uygulamaz. Bu dosya,
// repository'lerin gerçekte gönderdiği kayıtları ve sorguları aynı alanlarla
// emülatöre gönderir; böylece uygulamanın yaptığı iş ile kuralların izin
// verdiği iş arasındaki bir uyumsuzluk burada yakalanır.
const { after, before, beforeEach, test } = require('node:test');
const { addDoc, average, collection, count, deleteDoc, deleteField, doc, getAggregateFromServer, getCountFromServer, getDoc, getDocs, increment, limit, orderBy, query, serverTimestamp, setDoc, updateDoc, where, writeBatch } = require('firebase/firestore');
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

// ---- Küme 08: antrenör ve randevu

/** Bildirim: randevu işlemlerinde karşı tarafa gider. */
function addAppointmentNotification(db, batch, userId, type, createdBy, appointmentId) {
  batch.set(doc(collection(db, 'notifications')), {
    userId, gymId: 'gymA', type, title: 'Başlık', body: 'Metin',
    relatedType: 'appointments', relatedId: appointmentId, isRead: false, createdBy, createdAt: serverTimestamp(),
  });
}

const lockOf = (trainerId, memberId, startAt, appointmentId) => ({
  gymId: 'gymA', trainerId, memberId, appointmentId, slotKey: h.slotKeyOf(startAt), startAt, createdAt: serverTimestamp(),
});

test('Antrenör: kendi profilini ve müsaitliğini yönetir', async () => {
  const db = h.as(env, 'trainerA');
  await h.assertSucceeds(getDoc(doc(db, 'trainer_profiles', 'trainerA')));
  await h.assertSucceeds(updateDoc(doc(db, 'trainer_profiles', 'trainerA'), {
    bio: 'Kuvvet antrenörü', specialties: ['strength', 'mobility'], experienceYears: 8,
    isAcceptingClients: false, updatedAt: serverTimestamp(),
  }));
  await h.assertSucceeds(updateDoc(doc(db, 'trainer_profiles', 'trainerA'), {
    bio: deleteField(), specialties: [], experienceYears: 8, isAcceptingClients: true, updatedAt: serverTimestamp(),
  }));
  // Antrenör kendini pasifleştiremez ya da salon değiştiremez.
  await h.assertFails(updateDoc(doc(db, 'trainer_profiles', 'trainerA'), { isActive: false }));

  await h.assertSucceeds(getDocs(query(collection(db, 'trainer_availability'), where('gymId', '==', 'gymA'), where('trainerId', '==', 'trainerA'))));
  const created = await h.assertSucceeds(addDoc(collection(db, 'trainer_availability'), {
    gymId: 'gymA', trainerId: 'trainerA', weekday: 3, startTime: '17:00', endTime: '19:00', isActive: true, ...stamps(),
  }));
  await h.assertSucceeds(updateDoc(created, { weekday: 4, startTime: '16:00', endTime: '19:00', isActive: false, updatedAt: serverTimestamp() }));
  await h.assertSucceeds(deleteDoc(created));
  // Başka antrenör adına aralık eklenemez.
  await h.assertFails(addDoc(collection(db, 'trainer_availability'), {
    gymId: 'gymA', trainerId: 'trainerA2', weekday: 3, startTime: '17:00', endTime: '19:00', isActive: true, ...stamps(),
  }));
});

test('Üye: antrenör listesi, antrenör detayı ve boş saat sorguları kabul edilir', async () => {
  const db = h.as(env, 'memberA');
  const t = h.fromNow(3 * h.DAY);
  // S16
  await h.assertSucceeds(getDocs(query(
    collection(db, 'trainer_profiles'),
    where('gymId', '==', 'gymA'), where('isActive', '==', true), orderBy('fullNameLower'),
  )));
  // S17
  await h.assertSucceeds(getDoc(doc(db, 'trainer_profiles', 'trainerA')));
  await h.assertSucceeds(getDocs(query(collection(db, 'trainer_availability'), where('gymId', '==', 'gymA'), where('trainerId', '==', 'trainerA'))));
  await h.assertSucceeds(getDocs(query(
    collection(db, 'appointment_slots'),
    where('gymId', '==', 'gymA'), where('trainerId', '==', 'trainerA'),
    where('startAt', '>=', h.fromNow(0)), where('startAt', '<', h.fromNow(h.DAY)),
  )));
  // Talep öncesi denetimlerin okumaları
  await h.assertSucceeds(getDocs(query(collection(db, 'memberships'), where('memberId', '==', 'memberA'))));
  await h.assertSucceeds(getDocs(query(collection(db, 'appointments'), where('memberId', '==', 'memberA'))));
  await h.assertSucceeds(getDocs(query(collection(db, 'trainer_clients'), where('memberId', '==', 'memberA'), where('trainerId', '==', 'trainerA'))));
  await h.assertSucceeds(getDocs(query(
    collection(db, 'appointment_slots'),
    where('gymId', '==', 'gymA'), where('trainerId', '==', 'trainerA'), where('slotKey', '==', h.slotKeyOf(t)),
  )));
  // Kilit yokken kimlikle okuma reddedilir; uygulama bu yüzden kilidi sorguyla arar.
  await h.assertFails(getDoc(doc(db, 'appointment_slots', 'trainerA_000000000000')));
  // S18
  await h.assertSucceeds(getDocs(query(collection(db, 'appointments'), where('memberId', '==', 'memberA'), orderBy('startAt', 'desc'))));
});

test('Üye: randevu talebi toplu yazması (randevu, kilit, bildirim) kabul edilir; dolu saate ikinci talep reddedilir', async () => {
  const db = h.as(env, 'memberA');
  const start = h.fromNow(5 * h.DAY);
  const appointment = doc(collection(db, 'appointments'));
  const batch = writeBatch(db);
  batch.set(appointment, {
    gymId: 'gymA', trainerId: 'trainerA', trainerName: 'Antrenör A', memberId: 'memberA', memberName: 'Üye A',
    membershipId: 'mA', startAt: start, endAt: h.fromNow(5 * h.DAY + h.HOUR), slotKey: h.slotKeyOf(start),
    status: 'pending', memberNote: 'İlk ders', ...stamps(),
  });
  batch.set(doc(db, 'appointment_slots', `trainerA_${h.slotKeyOf(start)}`), lockOf('trainerA', 'memberA', start, appointment.id));
  addAppointmentNotification(db, batch, 'trainerA', 'appointment_requested', 'memberA', appointment.id);
  await h.assertSucceeds(batch.commit());

  // Başka bir üye aynı saati isterse toplu yazmanın tamamı reddedilir.
  const other = h.as(env, 'memberA2');
  const second = doc(collection(other, 'appointments'));
  const clash = writeBatch(other);
  clash.set(second, {
    gymId: 'gymA', trainerId: 'trainerA', trainerName: 'Antrenör A', memberId: 'memberA2', memberName: 'Üye A İki',
    membershipId: 'mA2', startAt: start, endAt: h.fromNow(5 * h.DAY + h.HOUR), slotKey: h.slotKeyOf(start),
    status: 'pending', ...stamps(),
  });
  clash.set(doc(other, 'appointment_slots', `trainerA_${h.slotKeyOf(start)}`), lockOf('trainerA', 'memberA2', start, second.id));
  addAppointmentNotification(other, clash, 'trainerA', 'appointment_requested', 'memberA2', second.id);
  await h.assertFails(clash.commit());
});

test('Antrenör: randevular ekranının sorguları ve onay toplu yazması (ilişki oluşturma) kabul edilir', async () => {
  const start = h.fromNow(6 * h.DAY);
  await h.adminSet(env, 'appointments', 'apptNew', h.appointment('trainerA', 'memberA2', start, 'pending'));
  await h.adminSet(env, 'appointment_slots', `trainerA_${h.slotKeyOf(start)}`, lockOf('trainerA', 'memberA2', start, 'apptNew'));
  const db = h.as(env, 'trainerA');
  // S24 ve süresi geçen taleplerin bulunması
  await h.assertSucceeds(getDocs(query(collection(db, 'appointments'), where('trainerId', '==', 'trainerA'), orderBy('startAt'))));
  await h.assertSucceeds(getDocs(query(
    collection(db, 'appointments'),
    where('trainerId', '==', 'trainerA'), where('status', '==', 'pending'), where('startAt', '<', h.fromNow(0)),
  )));
  await h.assertSucceeds(getDoc(doc(db, 'appointments', 'apptNew')));
  // İlişki sorguyla aranır.
  await h.assertSucceeds(getDocs(query(collection(db, 'trainer_clients'), where('trainerId', '==', 'trainerA'), where('memberId', '==', 'memberA2'))));

  const approve = writeBatch(db);
  approve.update(doc(db, 'appointments', 'apptNew'), { status: 'approved', updatedAt: serverTimestamp() });
  approve.set(doc(db, 'trainer_clients', 'trainerA_memberA2'), {
    gymId: 'gymA', trainerId: 'trainerA', trainerName: 'Antrenör A', memberId: 'memberA2', memberName: 'Üye A İki',
    status: 'active', source: 'appointment', sourceAppointmentId: 'apptNew', startedAt: h.fromNow(0), createdBy: 'trainerA', ...stamps(),
  });
  addAppointmentNotification(db, approve, 'memberA2', 'appointment_approved', 'trainerA', 'apptNew');
  await h.assertSucceeds(approve.commit());

  // S26 üst bölümü: antrenör (user.read_gym) kendi salonundaki üyenin kaydını okur, başka salonunkini okuyamaz.
  await h.assertSucceeds(getDoc(doc(db, 'users', 'memberA2')));
  await h.assertFails(getDoc(doc(db, 'users', 'memberB')));
  // S25, S26
  await h.assertSucceeds(getDocs(query(
    collection(db, 'trainer_clients'),
    where('trainerId', '==', 'trainerA'), where('status', '==', 'active'), orderBy('memberName'),
  )));
  await h.assertSucceeds(getDocs(query(collection(db, 'appointments'), where('trainerId', '==', 'trainerA'), where('memberId', '==', 'memberA2'))));
});

test('Antrenör: ret, iptal ve sonuç işaretleme yazmaları kabul edilir', async () => {
  const t = h.fromNow(3 * h.DAY);
  const four = h.fromNow(4 * h.DAY);
  await h.adminSet(env, 'appointment_slots', `trainerA_${h.slotKeyOf(four)}`, lockOf('trainerA', 'memberA', four, 'apptApproved'));
  const db = h.as(env, 'trainerA');

  const reject = writeBatch(db);
  reject.update(doc(db, 'appointments', 'apptPending'), { status: 'rejected', responseNote: 'O saatte doluyum', updatedAt: serverTimestamp() });
  reject.delete(doc(db, 'appointment_slots', `trainerA_${h.slotKeyOf(t)}`));
  addAppointmentNotification(db, reject, 'memberA', 'appointment_rejected', 'trainerA', 'apptPending');
  await h.assertSucceeds(reject.commit());

  const cancel = writeBatch(db);
  cancel.update(doc(db, 'appointments', 'apptApproved'), {
    status: 'cancelled', cancelledBy: 'trainerA', cancelReason: 'Hastalandım', updatedAt: serverTimestamp(),
  });
  cancel.delete(doc(db, 'appointment_slots', `trainerA_${h.slotKeyOf(four)}`));
  addAppointmentNotification(db, cancel, 'memberA', 'appointment_cancelled', 'trainerA', 'apptApproved');
  await h.assertSucceeds(cancel.commit());

  // Saati geçmiş onaylı randevu tamamlandı işaretlenir; saati gelmemiş olan işaretlenemez.
  await h.assertSucceeds(updateDoc(doc(db, 'appointments', 'apptStarted'), { status: 'completed', updatedAt: serverTimestamp() }));
  await h.assertFails(updateDoc(doc(db, 'appointments', 'apptSoon'), { status: 'completed', updatedAt: serverTimestamp() }));
});

test('Üye: iptal süresi içindeki randevusunu iptal eder; süresi geçmiş randevuyu iptal edemez', async () => {
  const four = h.fromNow(4 * h.DAY);
  await h.adminSet(env, 'appointment_slots', `trainerA_${h.slotKeyOf(four)}`, lockOf('trainerA', 'memberA', four, 'apptApproved'));
  const db = h.as(env, 'memberA');
  await h.assertSucceeds(getDoc(doc(db, 'appointments', 'apptApproved')));

  const cancel = writeBatch(db);
  cancel.update(doc(db, 'appointments', 'apptApproved'), { status: 'cancelled', cancelledBy: 'memberA', updatedAt: serverTimestamp() });
  cancel.delete(doc(db, 'appointment_slots', `trainerA_${h.slotKeyOf(four)}`));
  addAppointmentNotification(db, cancel, 'trainerA', 'appointment_cancelled', 'memberA', 'apptApproved');
  await h.assertSucceeds(cancel.commit());

  // Başlangıcına 2 saat kalan randevu (iptal süresi 12 saat) iptal edilemez.
  await h.assertFails(updateDoc(doc(db, 'appointments', 'apptSoon'), { status: 'cancelled', cancelledBy: 'memberA', updatedAt: serverTimestamp() }));
});

test('Salon yöneticisi ve antrenör: öğrenci atama, yeniden etkinleştirme ve ilişkiyi sonlandırma kabul edilir', async () => {
  const owner = h.as(env, 'ownerA');
  // S36: antrenörün öğrencileri ve atama öncesi sorgu
  await h.assertSucceeds(getDocs(query(
    collection(owner, 'trainer_clients'),
    where('gymId', '==', 'gymA'), where('trainerId', '==', 'trainerA'), where('status', '==', 'active'),
  )));
  await h.assertSucceeds(getDocs(query(
    collection(owner, 'trainer_clients'),
    where('gymId', '==', 'gymA'), where('trainerId', '==', 'trainerA'), where('memberId', '==', 'memberA2'),
  )));
  await h.assertSucceeds(setDoc(doc(owner, 'trainer_clients', 'trainerA_memberA2'), {
    gymId: 'gymA', trainerId: 'trainerA', trainerName: 'Antrenör A', memberId: 'memberA2', memberName: 'Üye A İki',
    status: 'active', source: 'assigned', startedAt: h.fromNow(0), createdBy: 'ownerA', ...stamps(),
  }));
  await h.assertSucceeds(getDoc(doc(owner, 'trainer_clients', 'trainerA_memberA2')));
  await h.assertSucceeds(updateDoc(doc(owner, 'trainer_clients', 'trainerA_memberA2'), { status: 'ended', endedAt: h.fromNow(0), updatedAt: serverTimestamp() }));
  await h.assertSucceeds(updateDoc(doc(owner, 'trainer_clients', 'trainerA_memberA2'), {
    status: 'active', startedAt: h.fromNow(0), endedAt: deleteField(), updatedAt: serverTimestamp(),
  }));

  // Antrenör kendi öğrencisiyle ilişkisini sonlandırır.
  const trainer = h.as(env, 'trainerA');
  await h.assertSucceeds(getDoc(doc(trainer, 'trainer_clients', 'trainerA_memberA')));
  await h.assertSucceeds(updateDoc(doc(trainer, 'trainer_clients', 'trainerA_memberA'), { status: 'ended', endedAt: h.fromNow(0), updatedAt: serverTimestamp() }));
  // Başka antrenörün ilişkisine dokunamaz.
  await h.assertFails(updateDoc(doc(trainer, 'trainer_clients', 'trainerA2_memberA2'), { status: 'ended', endedAt: h.fromNow(0), updatedAt: serverTimestamp() }));
});

// ---- Küme 09: katalog ve antrenman programı

const newExercise = (gymId, createdBy, overrides = {}) => ({
  gymId, name: 'Atlas Hareketi', nameLower: 'atlas hareketi', muscleGroup: 'full_body', equipment: 'other',
  difficulty: 'advanced', isActive: true, createdBy, ...stamps(), ...overrides,
});

const newRow = (programId, overrides = {}) => ({
  programId, gymId: 'gymA', trainerId: 'trainerA', memberId: 'memberA', dayNumber: 1, dayTitle: 'Bacak',
  orderIndex: 1, exerciseId: 'exGlobal', exerciseName: 'Squat', muscleGroup: 'legs', sets: 3, reps: '8-12',
  restSeconds: 90, ...stamps(), ...overrides,
});

test('Katalog: ortak ve salon kayıtları tek sorguyla okunur; antrenör salona özel egzersiz ekler ve günceller', async () => {
  const db = h.as(env, 'trainerA');
  // S09: ortak kayıtlar ve kullanıcının salonu tek sorguda
  await h.assertSucceeds(getDocs(query(collection(db, 'exercises'), where('gymId', 'in', ['global', 'gymA']))));
  // Listeye başka bir salon eklenirse sorgu reddedilir.
  await h.assertFails(getDocs(query(collection(db, 'exercises'), where('gymId', 'in', ['global', 'gymB']))));

  const created = await h.assertSucceeds(addDoc(collection(db, 'exercises'), newExercise('gymA', 'trainerA', { description: 'Açıklama' })));
  await h.assertSucceeds(updateDoc(created, {
    name: 'Yeni Ad', nameLower: 'yeni ad', muscleGroup: 'legs', equipment: 'machine', difficulty: 'beginner',
    isActive: false, description: deleteField(), videoUrl: deleteField(), updatedAt: serverTimestamp(),
  }));
  // Antrenör ortak kataloğa ekleyemez, ortak kaydı düzenleyemez.
  await h.assertFails(addDoc(collection(db, 'exercises'), newExercise('global', 'trainerA')));
  await h.assertFails(updateDoc(doc(db, 'exercises', 'exGlobal'), { isActive: false, updatedAt: serverTimestamp() }));
});

test('Platform yöneticisi: örnek kataloğu ortak kayıtlar olarak toplu yükler', async () => {
  const db = h.as(env, 'admin');
  // Salonu olmayan kullanıcı yalnızca ortak kataloğu sorgular.
  await h.assertSucceeds(getDocs(query(collection(db, 'exercises'), where('gymId', 'in', ['global']))));
  await h.assertSucceeds(getDocs(query(collection(db, 'exercises'), where('gymId', '==', 'global'), limit(1))));
  const batch = writeBatch(db);
  for (const name of ['Bench Press', 'Deadlift', 'Plank']) {
    batch.set(doc(collection(db, 'exercises')), newExercise('global', 'admin', { name, nameLower: name.toLowerCase() }));
  }
  await h.assertSucceeds(batch.commit());
});

test('Antrenör: program oluşturur, satırlarını yönetir, yayınlar ve arşivler', async () => {
  const db = h.as(env, 'trainerA');
  // S26 Program sekmesi ve ilişki denetimi
  await h.assertSucceeds(getDocs(query(collection(db, 'workout_programs'), where('memberId', '==', 'memberA'))));
  await h.assertSucceeds(getDocs(query(collection(db, 'trainer_clients'), where('trainerId', '==', 'trainerA'), where('memberId', '==', 'memberA'))));

  const program = doc(collection(db, 'workout_programs'));
  await h.assertSucceeds(setDoc(program, {
    gymId: 'gymA', trainerId: 'trainerA', trainerName: 'Antrenör A', memberId: 'memberA', memberName: 'Üye A',
    title: 'Güç Programı', goal: 'strength', daysPerWeek: 2, startDate: h.fromNow(0), status: 'draft', ...stamps(),
  }));
  await h.assertSucceeds(getDoc(program));
  // Satırlar: program ve üye birlikte belirtilir.
  await h.assertSucceeds(getDocs(query(collection(db, 'program_exercises'), where('programId', '==', program.id), where('memberId', '==', 'memberA'))));
  // Yalnızca programla sorgu reddedilir (kural üyeyi bilemez).
  await h.assertFails(getDocs(query(collection(db, 'program_exercises'), where('programId', '==', program.id))));

  const first = await h.assertSucceeds(addDoc(collection(db, 'program_exercises'), newRow(program.id, { orderIndex: 0 })));
  const second = await h.assertSucceeds(addDoc(collection(db, 'program_exercises'), newRow(program.id, { orderIndex: 1, weightKg: 40, note: 'Not' })));
  await h.assertSucceeds(updateDoc(second, {
    sets: 5, reps: '5', restSeconds: 180, weightKg: deleteField(), note: deleteField(), updatedAt: serverTimestamp(),
  }));

  // Sıra değiştirme ve gün başlığı: tek toplu yazma
  const swap = writeBatch(db);
  swap.update(first, { orderIndex: 1, updatedAt: serverTimestamp() });
  swap.update(second, { orderIndex: 0, updatedAt: serverTimestamp() });
  await h.assertSucceeds(swap.commit());
  const rename = writeBatch(db);
  rename.update(first, { dayTitle: 'Alt Vücut', updatedAt: serverTimestamp() });
  rename.update(second, { dayTitle: 'Alt Vücut', updatedAt: serverTimestamp() });
  await h.assertSucceeds(rename.commit());

  // Başlık düzenleme: gün sayısı azalınca kaldırılan günün satırı aynı toplu yazmada silinir.
  const dayTwo = await h.assertSucceeds(addDoc(collection(db, 'program_exercises'), newRow(program.id, { dayNumber: 2, dayTitle: 'Üst Vücut', orderIndex: 0 })));
  const header = writeBatch(db);
  header.update(program, {
    title: 'Güç Programı 2', goal: 'muscle_gain', daysPerWeek: 1, startDate: h.fromNow(0),
    endDate: deleteField(), description: deleteField(), updatedAt: serverTimestamp(),
  });
  header.delete(dayTwo);
  await h.assertSucceeds(header.commit());

  // Yayınlama: üyenin mevcut etkin programı arşivlenir, yenisi etkin olur, üyeye bildirim gider.
  await h.assertSucceeds(getDocs(query(collection(db, 'workout_programs'), where('memberId', '==', 'memberA'), where('status', '==', 'active'))));
  const publish = writeBatch(db);
  publish.update(doc(db, 'workout_programs', 'progA'), { status: 'archived', updatedAt: serverTimestamp() });
  publish.update(program, { status: 'active', updatedAt: serverTimestamp() });
  publish.set(doc(collection(db, 'notifications')), {
    userId: 'memberA', gymId: 'gymA', type: 'program_assigned', title: 'Başlık', body: 'Metin',
    relatedType: 'workout_programs', relatedId: program.id, isRead: false, createdBy: 'trainerA', createdAt: serverTimestamp(),
  });
  await h.assertSucceeds(publish.commit());

  await h.assertSucceeds(deleteDoc(first));
  await h.assertSucceeds(updateDoc(program, { status: 'archived', updatedAt: serverTimestamp() }));
});

test('Üye: etkin programını ve satırlarını sorgular; taslakları sorgulayamaz, program yazamaz', async () => {
  const db = h.as(env, 'memberA');
  // S19
  await h.assertSucceeds(getDocs(query(collection(db, 'workout_programs'), where('memberId', '==', 'memberA'), where('status', '==', 'active'))));
  await h.assertSucceeds(getDocs(query(collection(db, 'program_exercises'), where('programId', '==', 'progA'), where('memberId', '==', 'memberA'))));
  // Durum süzgeci olmadan ya da taslaklar için sorgu reddedilir (BR-WRK-10).
  await h.assertFails(getDocs(query(collection(db, 'workout_programs'), where('memberId', '==', 'memberA'))));
  await h.assertFails(getDocs(query(collection(db, 'workout_programs'), where('memberId', '==', 'memberA'), where('status', '==', 'draft'))));
  await h.assertFails(getDoc(doc(db, 'workout_programs', 'progDraft')));
  // Üye program ve satır yazamaz.
  await h.assertFails(updateDoc(doc(db, 'workout_programs', 'progA'), { title: 'Değişti', updatedAt: serverTimestamp() }));
  await h.assertFails(addDoc(collection(db, 'program_exercises'), newRow('progA')));
  await h.assertFails(updateDoc(doc(db, 'program_exercises', 'peA'), { sets: 10 }));
});

// ---- Küme 10: takviye kataloğu ve planı

const newSupplement = (gymId, createdBy, overrides = {}) => ({
  gymId, name: 'Salon Karışımı', nameLower: 'salon karışımı', category: 'amino_acid',
  defaultDosage: 'Günde 10 g', isActive: true, createdBy, ...stamps(), ...overrides,
});

const planItems = [
  { supplementId: 'supGlobal', supplementName: 'Kreatin', dosage: 'Günde 5 g', timing: 'morning' },
  { supplementId: 'supGlobal', supplementName: 'Kreatin', dosage: 'Günde 5 g', timing: 'post_workout', note: 'Bol suyla' },
];

test('Takviye kataloğu: tek sorguyla okunur; antrenör salona özel takviye ekler ve günceller; platform yöneticisi örnek kataloğu yükler', async () => {
  const db = h.as(env, 'trainerA');
  await h.assertSucceeds(getDocs(query(collection(db, 'supplements'), where('gymId', 'in', ['global', 'gymA']))));
  await h.assertFails(getDocs(query(collection(db, 'supplements'), where('gymId', 'in', ['global', 'gymB']))));
  const created = await h.assertSucceeds(addDoc(collection(db, 'supplements'), newSupplement('gymA', 'trainerA', { description: 'Açıklama', warnings: 'Uyarı' })));
  await h.assertSucceeds(updateDoc(created, {
    name: 'Yeni Karışım', nameLower: 'yeni karışım', category: 'other', defaultDosage: 'Günde 5 g', isActive: false,
    description: deleteField(), warnings: deleteField(), updatedAt: serverTimestamp(),
  }));
  await h.assertFails(addDoc(collection(db, 'supplements'), newSupplement('global', 'trainerA')));
  await h.assertFails(updateDoc(doc(db, 'supplements', 'supGlobal'), { isActive: false, updatedAt: serverTimestamp() }));

  const admin = h.as(env, 'admin');
  await h.assertSucceeds(getDocs(query(collection(admin, 'supplements'), where('gymId', '==', 'global'), limit(1))));
  const batch = writeBatch(admin);
  for (const name of ['Whey Protein', 'Omega 3']) {
    batch.set(doc(collection(admin, 'supplements')), newSupplement('global', 'admin', { name, nameLower: name.toLowerCase() }));
  }
  await h.assertSucceeds(batch.commit());
});

test('Antrenör: takviye planı oluşturur (eski plan arşivlenir, üyeye bildirim gider), günceller ve arşivler', async () => {
  const db = h.as(env, 'trainerA');
  // S26 Takviye sekmesi ve oluşturma öncesi sorgular
  await h.assertSucceeds(getDocs(query(collection(db, 'supplement_plans'), where('memberId', '==', 'memberA'))));
  await h.assertSucceeds(getDocs(query(collection(db, 'trainer_clients'), where('trainerId', '==', 'trainerA'), where('memberId', '==', 'memberA'))));
  const active = await h.assertSucceeds(getDocs(query(collection(db, 'supplement_plans'), where('memberId', '==', 'memberA'), where('status', '==', 'active'))));

  const plan = doc(collection(db, 'supplement_plans'));
  const create = writeBatch(db);
  for (const snapshot of active.docs) {
    create.update(snapshot.ref, { status: 'archived', updatedAt: serverTimestamp() });
  }
  create.set(plan, {
    gymId: 'gymA', trainerId: 'trainerA', trainerName: 'Antrenör A', memberId: 'memberA', memberName: 'Üye A',
    title: 'Kas Kazanım Planı', items: planItems, generalNote: 'Bol su için', startDate: h.fromNow(0), status: 'active', ...stamps(),
  });
  create.set(doc(collection(db, 'notifications')), {
    userId: 'memberA', gymId: 'gymA', type: 'supplement_plan_assigned', title: 'Başlık', body: 'Metin',
    relatedType: 'supplement_plans', relatedId: plan.id, isRead: false, createdBy: 'trainerA', createdAt: serverTimestamp(),
  });
  await h.assertSucceeds(create.commit());

  await h.assertSucceeds(getDoc(plan));
  await h.assertSucceeds(updateDoc(plan, {
    title: 'Güncel Plan', items: [planItems[0]], startDate: h.fromNow(0),
    endDate: deleteField(), generalNote: deleteField(), updatedAt: serverTimestamp(),
  }));
  await h.assertSucceeds(updateDoc(plan, { status: 'archived', updatedAt: serverTimestamp() }));
  // Öğrencisi olmayan üye için plan yazılamaz.
  await h.assertFails(setDoc(doc(collection(db, 'supplement_plans')), {
    gymId: 'gymA', trainerId: 'trainerA', trainerName: 'Antrenör A', memberId: 'memberA2', memberName: 'Üye A İki',
    title: 'Yabancı', items: planItems, startDate: h.fromNow(0), status: 'active', ...stamps(),
  }));
});

test('Üye: etkin takviye planını ve kataloğu okur; plan yazamaz', async () => {
  const db = h.as(env, 'memberA');
  // S20: etkin plan ve uyarı metinleri için katalog
  await h.assertSucceeds(getDocs(query(collection(db, 'supplement_plans'), where('memberId', '==', 'memberA'), where('status', '==', 'active'))));
  await h.assertSucceeds(getDocs(query(collection(db, 'supplements'), where('gymId', 'in', ['global', 'gymA']))));
  // Başkasının planını sorgulayamaz; plan yazamaz.
  await h.assertFails(getDocs(query(collection(db, 'supplement_plans'), where('memberId', '==', 'memberA2'), where('status', '==', 'active'))));
  await h.assertFails(setDoc(doc(collection(db, 'supplement_plans')), {
    gymId: 'gymA', trainerId: 'trainerA', trainerName: 'Antrenör A', memberId: 'memberA', memberName: 'Üye A',
    title: 'Kendi Planım', items: planItems, startDate: h.fromNow(0), status: 'active', ...stamps(),
  }));
  const own = await getDocs(query(collection(db, 'supplement_plans'), where('memberId', '==', 'memberA'), where('status', '==', 'active')));
  for (const snapshot of own.docs) {
    await h.assertFails(updateDoc(snapshot.ref, { title: 'Değişti', updatedAt: serverTimestamp() }));
  }
});

// ---- Küme 11: vücut ölçümü

const measurementsOf = (db, memberId) =>
  query(collection(db, 'body_measurements'), where('memberId', '==', memberId), orderBy('measuredAt', 'desc'));

const newMeasurement = (memberId, recordedBy, recordedByRole, overrides = {}) => ({
  memberId, measuredAt: h.fromNow(0), weightKg: 78.5, recordedBy, recordedByRole, ...stamps(), ...overrides,
});

// Düzenlemede boşaltılan isteğe bağlı değerler kayıttan silinir.
const clearedOptionals = () => ({
  bodyFatPercent: deleteField(), muscleMassKg: deleteField(), chestCm: deleteField(), hipCm: deleteField(),
  armCm: deleteField(), thighCm: deleteField(), note: deleteField(),
});

test('Üye: ölçümlerini sorgular; ölçüm ekler, günceller ve siler; antrenörün girdiği ölçümü değiştiremez', async () => {
  const db = h.as(env, 'memberA');
  // S21: ölçümler yeniden eskiye
  const own = await h.assertSucceeds(getDocs(measurementsOf(db, 'memberA')));
  const created = await h.assertSucceeds(addDoc(collection(db, 'body_measurements'),
    newMeasurement('memberA', 'memberA', 'member', { bodyFatPercent: 21.5, waistCm: 88, note: 'Sabah' })));
  await h.assertSucceeds(updateDoc(created, {
    measuredAt: h.fromNow(0), weightKg: 78.1, waistCm: 87.5, ...clearedOptionals(), updatedAt: serverTimestamp(),
  }));
  await h.assertSucceeds(deleteDoc(created));
  // Antrenörün girdiği kayıt üyenin listesinde görünür ama değiştirilemez.
  if (!own.docs.some((snapshot) => snapshot.id === 'measByTrainer')) throw new Error('antrenörün ölçümü listede yok');
  await h.assertFails(updateDoc(doc(db, 'body_measurements', 'measByTrainer'), { weightKg: 70, updatedAt: serverTimestamp() }));
  await h.assertFails(deleteDoc(doc(db, 'body_measurements', 'measByTrainer')));
  // Başka üyenin ölçümleri sorgulanamaz.
  await h.assertFails(getDocs(measurementsOf(db, 'memberA2')));
});

test('Antrenör: öğrencisinin ölçümlerini sorgular ve antrenör adına ölçüm ekler; ilişki sonlanınca erişemez, üye görmeye devam eder', async () => {
  const db = h.as(env, 'trainerA');
  // S26 Ölçümler sekmesi ve ekleme öncesi ilişki sorgusu
  await h.assertSucceeds(getDocs(measurementsOf(db, 'memberA')));
  await h.assertSucceeds(getDocs(query(collection(db, 'trainer_clients'), where('trainerId', '==', 'trainerA'), where('memberId', '==', 'memberA'))));
  const created = await h.assertSucceeds(addDoc(collection(db, 'body_measurements'), newMeasurement('memberA', 'trainerA', 'trainer')));
  await h.assertSucceeds(updateDoc(created, {
    measuredAt: h.fromNow(0), weightKg: 78, waistCm: deleteField(), ...clearedOptionals(), updatedAt: serverTimestamp(),
  }));
  // Üyenin girdiğini değiştiremez; öğrencisi olmayan üyeye ölçüm ekleyemez.
  await h.assertFails(updateDoc(doc(db, 'body_measurements', 'measA'), { weightKg: 70, updatedAt: serverTimestamp() }));
  await h.assertFails(addDoc(collection(db, 'body_measurements'), newMeasurement('memberA2', 'trainerA', 'trainer')));
  await h.assertFails(getDocs(measurementsOf(db, 'memberA2')));

  // İlişki sonlanır: antrenörün erişimi biter (kendi girdiği kayıt dahil).
  await h.assertSucceeds(updateDoc(doc(db, 'trainer_clients', 'trainerA_memberA'), { status: 'ended', endedAt: h.fromNow(0), updatedAt: serverTimestamp() }));
  await h.assertFails(getDocs(measurementsOf(db, 'memberA')));
  await h.assertFails(addDoc(collection(db, 'body_measurements'), newMeasurement('memberA', 'trainerA', 'trainer')));
  await h.assertFails(updateDoc(created, { weightKg: 77, updatedAt: serverTimestamp() }));
  await h.assertFails(deleteDoc(created));

  // Kayıtlar üyede kalır; antrenörün girdiği de listededir.
  const member = h.as(env, 'memberA');
  const remaining = await h.assertSucceeds(getDocs(measurementsOf(member, 'memberA')));
  if (!remaining.docs.some((snapshot) => snapshot.id === created.id)) throw new Error('antrenörün eklediği ölçüm üyede kalmadı');
});

test('Salon yöneticisi ve platform yöneticisi üyelerin ölçümlerini sorgulayamaz', async () => {
  await h.assertFails(getDocs(measurementsOf(h.as(env, 'ownerA'), 'memberA')));
  await h.assertFails(getDocs(measurementsOf(h.as(env, 'admin'), 'memberA')));
});

// ---- Küme 12: bildirim ve duyuru

test('Kullanıcı: bildirimlerini ve okunmamış sayısını sorgular; okundu yapar, tümünü okundu yapar ve siler', async () => {
  const db = h.as(env, 'memberA');
  // S06: yeniden eskiye, sayfalı
  await h.assertSucceeds(getDocs(query(collection(db, 'notifications'), where('userId', '==', 'memberA'), orderBy('createdAt', 'desc'), limit(20))));
  // Zil rozeti: okunmamışlar
  const unread = await h.assertSucceeds(getDocs(query(collection(db, 'notifications'), where('userId', '==', 'memberA'), where('isRead', '==', false))));
  if (unread.size !== 1) throw new Error('okunmamış sayısı beklenenden farklı: ' + unread.size);
  // Tümünü okundu yap: tek toplu yazma, yalnızca isRead
  const batch = writeBatch(db);
  for (const snapshot of unread.docs) batch.update(snapshot.ref, { isRead: true });
  await h.assertSucceeds(batch.commit());
  await h.assertSucceeds(updateDoc(doc(db, 'notifications', 'notifA'), { isRead: true }));
  await h.assertSucceeds(deleteDoc(doc(db, 'notifications', 'notifA')));
  // Başkasının bildirimleri sorgulanamaz; alıcı belirtilmeyen sorgu reddedilir.
  await h.assertFails(getDocs(query(collection(db, 'notifications'), where('userId', '==', 'memberA2'), where('isRead', '==', false))));
  await h.assertFails(getDocs(query(collection(db, 'notifications'), orderBy('createdAt', 'desc'), limit(20))));
});

const announcementsOf = (db, scopes) =>
  query(collection(db, 'announcements'), where('gymId', 'in', scopes), orderBy('isPinned', 'desc'), orderBy('publishedAt', 'desc'));

test('Duyurular: kullanıcı kendi salonunun ve sistemin duyurularını tek sorguyla okur; başka salonunkini okuyamaz', async () => {
  const member = h.as(env, 'memberA');
  const own = await h.assertSucceeds(getDocs(announcementsOf(member, ['global', 'gymA'])));
  const ids = own.docs.map((snapshot) => snapshot.id);
  // Sabitlenen üstte gelir.
  if (ids.join(',') !== 'annGymA,annGlobal') throw new Error('duyuru sırası beklenenden farklı: ' + ids.join(','));
  // AC-12.9: başka salonun duyuruları istenemez.
  await h.assertFails(getDocs(announcementsOf(member, ['global', 'gymB'])));
  await h.assertFails(getDocs(announcementsOf(h.as(env, 'memberB'), ['global', 'gymA'])));
  await h.assertSucceeds(getDocs(announcementsOf(h.as(env, 'memberB'), ['global', 'gymB'])));
  // Salonu olmayan kullanıcı yalnızca sistem duyurularını ister.
  await h.assertSucceeds(getDocs(announcementsOf(h.as(env, 'newbie'), ['global'])));
  await h.assertSucceeds(getDocs(announcementsOf(h.as(env, 'trainerA'), ['global', 'gymA'])));
});

test('Salon yöneticisi: duyuru yayınlar, günceller ve siler; üye ve antrenör duyuru yazamaz', async () => {
  const owner = h.as(env, 'ownerA');
  // Sabitleme sınırı için salonun sabit duyuruları
  await h.assertSucceeds(getDocs(query(collection(owner, 'announcements'), where('gymId', '==', 'gymA'), where('isPinned', '==', true))));
  const created = await h.assertSucceeds(addDoc(collection(owner, 'announcements'), {
    gymId: 'gymA', title: 'Bayram tatili', body: 'Salon bayramın ilk günü kapalıdır.', audience: 'members', isPinned: true,
    publishedAt: h.fromNow(0), createdBy: 'ownerA', createdByName: 'Sahip A', ...stamps(),
  }));
  await h.assertSucceeds(updateDoc(created, {
    title: 'Bayram tatili (güncel)', body: 'Salon bayram boyunca kapalıdır.', audience: 'all', isPinned: false, updatedAt: serverTimestamp(),
  }));
  await h.assertSucceeds(deleteDoc(created));
  // Başka salonun sabit duyuruları sorgulanamaz.
  await h.assertFails(getDocs(query(collection(owner, 'announcements'), where('gymId', '==', 'gymB'), where('isPinned', '==', true))));

  const draft = { gymId: 'gymA', title: 'Yetkisiz', body: 'Bu duyuru yazılamamalı.', audience: 'all', isPinned: false, publishedAt: h.fromNow(0), createdByName: 'X', ...stamps() };
  await h.assertFails(addDoc(collection(h.as(env, 'memberA'), 'announcements'), { ...draft, createdBy: 'memberA' }));
  await h.assertFails(addDoc(collection(h.as(env, 'trainerA'), 'announcements'), { ...draft, createdBy: 'trainerA' }));
  await h.assertFails(updateDoc(doc(h.as(env, 'memberA'), 'announcements', 'annGymA'), { isPinned: false, updatedAt: serverTimestamp() }));
});

// ---- Küme 04'ün antrenör atama akışı (P-12.4 olay denetiminde eklendi)

const profileOf = (db, gymId, userId) =>
  query(collection(db, 'trainer_profiles'), where('gymId', '==', gymId), where('userId', '==', userId), limit(1));

test('Salon yöneticisi: üyeyi antrenör yapar (rol, profil, bildirim ve işlem kaydı tek toplu yazmada) ve antrenörlükten çıkarır', async () => {
  const db = h.as(env, 'ownerA');
  // Profil kaydı yokken kimlikle okuma reddedilir; uygulama profili sorguyla arar.
  await h.assertFails(getDoc(doc(db, 'trainer_profiles', 'memberA')));
  const existing = await h.assertSucceeds(getDocs(profileOf(db, 'gymA', 'memberA')));
  if (!existing.empty) throw new Error('üyenin antrenör profili olmamalıydı');

  const assign = writeBatch(db);
  assign.update(doc(db, 'users', 'memberA'), { role: 'trainer', updatedAt: serverTimestamp() });
  assign.set(doc(db, 'trainer_profiles', 'memberA'), {
    gymId: 'gymA', userId: 'memberA', fullName: 'Üye A', fullNameLower: 'üye a', specialties: [],
    experienceYears: 0, isAcceptingClients: true, isActive: true, ...stamps(),
  });
  assign.set(doc(collection(db, 'notifications')), {
    userId: 'memberA', gymId: 'gymA', type: 'trainer_assigned', title: 'Başlık', body: 'Metin',
    relatedType: 'trainer_profiles', relatedId: 'memberA', isRead: false, createdBy: 'ownerA', createdAt: serverTimestamp(),
  });
  addAuditLog(db, assign, 'ownerA', 'gym_owner', 'trainer.assigned', 'users', 'memberA');
  await h.assertSucceeds(assign.commit());

  // Antrenörlükten çıkarma: profil artık vardır ve sorguyla bulunur.
  const found = await h.assertSucceeds(getDocs(profileOf(db, 'gymA', 'memberA')));
  if (found.size !== 1) throw new Error('atanan antrenörün profili bulunamadı');
  const links = await h.assertSucceeds(getDocs(query(collection(db, 'trainer_clients'),
    where('gymId', '==', 'gymA'), where('trainerId', '==', 'memberA'), where('status', '==', 'active'))));
  const remove = writeBatch(db);
  remove.update(doc(db, 'users', 'memberA'), { role: 'member', updatedAt: serverTimestamp() });
  remove.update(found.docs[0].ref, { isActive: false, updatedAt: serverTimestamp() });
  for (const link of links.docs) remove.update(link.ref, { status: 'ended', endedAt: serverTimestamp(), updatedAt: serverTimestamp() });
  addAuditLog(db, remove, 'ownerA', 'gym_owner', 'trainer.removed', 'users', 'memberA');
  await h.assertSucceeds(remove.commit());

  // Daha önce antrenörlük yapmış üye yeniden atanır: profil yeniden etkinleşir.
  const again = writeBatch(db);
  again.update(doc(db, 'users', 'memberA'), { role: 'trainer', updatedAt: serverTimestamp() });
  again.update(found.docs[0].ref, { fullName: 'Üye A', fullNameLower: 'üye a', isActive: true, updatedAt: serverTimestamp() });
  await h.assertSucceeds(again.commit());
  // Başka salonun profilleri sorgulanamaz.
  await h.assertFails(getDocs(profileOf(db, 'gymB', 'memberB')));
});

// ---- Küme 13: ana sayfa sayımları ve rapor sorguları

const DAY_MS = 24 * 60 * 60 * 1000;
const countOf = (q) => getCountFromServer(q);

test('Platform yöneticisi: ana sayfa sayımları (başvuru, salon, kullanıcı, role göre kullanıcı) ve son başvurular', async () => {
  const db = h.as(env, 'admin');
  const pending = await h.assertSucceeds(countOf(query(collection(db, 'gym_applications'), where('status', '==', 'pending'))));
  if (pending.data().count < 1) throw new Error('bekleyen başvuru sayılamadı');
  await h.assertSucceeds(getDocs(query(collection(db, 'gym_applications'), orderBy('createdAt', 'desc'), limit(5))));
  for (const status of ['active', 'suspended']) {
    await h.assertSucceeds(countOf(query(collection(db, 'gyms'), where('status', '==', status))));
  }
  const total = await h.assertSucceeds(countOf(collection(db, 'users')));
  let byRole = 0;
  for (const role of ['member', 'trainer', 'gym_owner', 'super_admin']) {
    byRole += (await h.assertSucceeds(countOf(query(collection(db, 'users'), where('role', '==', role))))).data().count;
  }
  if (byRole !== total.data().count) throw new Error('role göre sayıların toplamı toplam kullanıcıya eşit değil');
  // Salon yöneticisi bütün kullanıcıları ve bütün başvuruları sayamaz.
  const owner = h.as(env, 'ownerA');
  await h.assertFails(countOf(collection(owner, 'users')));
  await h.assertFails(countOf(query(collection(owner, 'gym_applications'), where('status', '==', 'pending'))));
});

test('Antrenör: ana sayfa sayımları (bekleyen talep, etkin öğrenci) ve puan özeti; başka antrenörünkini sayamaz', async () => {
  const db = h.as(env, 'trainerA');
  await h.assertSucceeds(countOf(query(collection(db, 'appointments'),
    where('trainerId', '==', 'trainerA'), where('status', '==', 'pending'), where('startAt', '>', h.fromNow(0)))));
  const clients = await h.assertSucceeds(countOf(query(collection(db, 'trainer_clients'),
    where('trainerId', '==', 'trainerA'), where('status', '==', 'active'))));
  if (clients.data().count < 1) throw new Error('etkin öğrenci sayılamadı');
  // Puan özeti: ortalama ve sayım toplama sorgusuyla (BR-APT-15)
  await h.assertSucceeds(getAggregateFromServer(
    query(collection(db, 'trainer_reviews'), where('gymId', '==', 'gymA'), where('trainerId', '==', 'trainerA')),
    { total: count(), rating: average('rating') }));
  await h.assertFails(countOf(query(collection(db, 'appointments'),
    where('trainerId', '==', 'trainerA2'), where('status', '==', 'pending'), where('startAt', '>', h.fromNow(0)))));
  await h.assertFails(countOf(query(collection(db, 'trainer_clients'),
    where('trainerId', '==', 'trainerA2'), where('status', '==', 'active'))));
  await h.assertFails(getDocs(query(collection(db, 'trainer_reviews'), where('gymId', '==', 'gymB'), where('trainerId', '==', 'trainerA'))));
});

test('Salon yöneticisi: ana sayfa sayımı ve rapor sorguları (ödeme, üyelik, giriş, randevu) salon ve tarih aralığıyla kabul edilir', async () => {
  const db = h.as(env, 'ownerA');
  const from = h.fromNow(-30 * DAY_MS);
  const to = h.fromNow(DAY_MS);
  const ranged = (name, field, order) => query(collection(db, name),
    where('gymId', '==', 'gymA'), where(field, '>=', from), where(field, '<', to), orderBy(field, order), limit(2001));
  // Bugünkü giriş sayısı
  await h.assertSucceeds(countOf(query(collection(db, 'gym_visits'), where('gymId', '==', 'gymA'), where('checkInAt', '>=', h.fromNow(-DAY_MS)))));
  // Bu ayın geliri (canlı) ve rapor sorguları
  await h.assertSucceeds(getDocs(query(collection(db, 'payments'),
    where('gymId', '==', 'gymA'), where('paidAt', '>=', from), orderBy('paidAt', 'desc'), limit(2001))));
  const payments = await h.assertSucceeds(getDocs(ranged('payments', 'paidAt', 'desc')));
  if (payments.empty) throw new Error('aralıktaki ödemeler okunamadı');
  await h.assertSucceeds(getDocs(ranged('memberships', 'createdAt', 'desc')));
  await h.assertSucceeds(getDocs(ranged('gym_visits', 'checkInAt', 'desc')));
  await h.assertSucceeds(getDocs(ranged('appointments', 'startAt', 'asc')));

  // Başka salonun raporu istenemez; salon koşulu olmayan sorgu reddedilir.
  for (const [name, field] of [['payments', 'paidAt'], ['memberships', 'createdAt'], ['gym_visits', 'checkInAt'], ['appointments', 'startAt']]) {
    await h.assertFails(getDocs(query(collection(db, name),
      where('gymId', '==', 'gymB'), where(field, '>=', from), where(field, '<', to), orderBy(field, 'desc'), limit(2001))));
    await h.assertFails(getDocs(query(collection(db, name), where(field, '>=', from), where(field, '<', to), orderBy(field, 'desc'), limit(2001))));
  }
  // Antrenör ve üye salonun ödeme raporunu okuyamaz.
  for (const who of ['trainerA', 'memberA']) {
    await h.assertFails(getDocs(query(collection(h.as(env, who), 'payments'),
      where('gymId', '==', 'gymA'), where('paidAt', '>=', from), where('paidAt', '<', to), orderBy('paidAt', 'desc'), limit(2001))));
  }
});

// ---- Küme 03'ün kayıt akışı (öğrencinin elle testinde bulunan hata üzerine eklendi, G-093; AC-3.17)

test('Yeni kayıt: kullanıcı kaydı sunucuya yazılmadan rol kaydı okunamaz; yazıldıktan sonra okunur', async () => {
  // Kayıt anı: oturum açılmıştır ama `users` kaydı henüz sunucuda yoktur.
  const db = h.as(env, 'yeniKayit');
  await h.assertFails(getDoc(doc(db, 'roles', 'member')));
  await h.assertFails(getDocs(query(collection(db, 'announcements'), where('gymId', 'in', ['global']))));
  // Kullanıcı kaydı sunucuya yazılınca aynı okumalar kabul edilir.
  await h.assertSucceeds(setDoc(doc(db, 'users', 'yeniKayit'), {
    email: 'yeni@ornek.test', fullName: 'Yeni Kayıt', fullNameLower: 'yeni kayıt', role: 'member', isActive: true, ...stamps(),
  }));
  const role = await h.assertSucceeds(getDoc(doc(db, 'roles', 'member')));
  if (!role.exists()) throw new Error('üye rol kaydı okunamadı');
  await h.assertSucceeds(getDocs(query(collection(db, 'announcements'), where('gymId', 'in', ['global']))));
});
