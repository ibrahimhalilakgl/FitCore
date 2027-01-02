// P-2.10 – Kural testleri: users, roles, audit_logs, gyms, gym_applications
// AC-2.10: olumlu senaryoların adı rolle başlar ("Üye:", "Antrenör:",
// "Salon yöneticisi:", "Platform yöneticisi:"); her rol için üçten fazlası vardır.
const { after, before, beforeEach, test } = require('node:test');
const { deleteDoc, doc, getDoc, serverTimestamp, setDoc, updateDoc } = require('firebase/firestore');
const h = require('../helpers/setup');

let env;
before(async () => { env = await h.createEnv(); });
after(async () => { await env.cleanup(); });
beforeEach(async () => { await h.seed(env); });

test('RT-01 oturum açmamış istemci hiçbir koleksiyonu okuyamaz', async () => {
  const db = h.anonymous(env);
  for (const path of ['users/memberA', 'roles/member', 'gyms/gymA', 'memberships/mA', 'exercises/exGlobal', 'announcements/annGlobal']) {
    const [collection, id] = path.split('/');
    await h.assertFails(getDoc(doc(db, collection, id)));
  }
});

test('RT-02 kayıt olurken users kaydına role: super_admin yazılamaz', async () => {
  const db = h.as(env, 'yeniKullanici');
  await h.assertFails(setDoc(doc(db, 'users', 'yeniKullanici'), h.user('Yeni Kullanıcı', 'super_admin', null)));
  await h.assertFails(setDoc(doc(db, 'users', 'yeniKullanici'), h.user('Yeni Kullanıcı', 'gym_owner', null)));
  await h.assertFails(setDoc(doc(db, 'users', 'yeniKullanici'), h.user('Yeni Kullanıcı', 'member', 'gymA')));
  await h.assertFails(setDoc(doc(db, 'users', 'yeniKullanici'), h.user('Yeni Kullanıcı', 'member', null, false)));
  await h.assertFails(setDoc(doc(db, 'users', 'baskaKimlik'), h.user('Yeni Kullanıcı', 'member', null)));
});

test('Üye: kayıt olurken kendi users kaydını üye olarak oluşturabilir', async () => {
  const db = h.as(env, 'yeniKullanici');
  await h.assertSucceeds(setDoc(doc(db, 'users', 'yeniKullanici'), h.user('Yeni Kullanıcı', 'member', null)));
});

test('RT-03 üye kendi role ya da isActive alanını güncelleyemez', async () => {
  const db = h.as(env, 'memberA');
  await h.assertFails(updateDoc(doc(db, 'users', 'memberA'), { role: 'trainer' }));
  await h.assertFails(updateDoc(doc(db, 'users', 'memberA'), { role: 'super_admin' }));
  await h.assertFails(updateDoc(doc(db, 'users', 'memberA'), { isActive: false }));
  await h.assertFails(updateDoc(doc(db, 'users', 'memberA'), { email: 'baska@ornek.test' }));
  await h.assertFails(updateDoc(doc(db, 'users', 'memberA'), { fullName: 'Yeni Ad', role: 'trainer' }));
});

test('Üye: kendi profilini düzenleyebilir, salona katılabilir ve ayrılabilir', async () => {
  const member = h.as(env, 'memberA');
  await h.assertSucceeds(updateDoc(doc(member, 'users', 'memberA'), { fullName: 'Üye A Yeni', fullNameLower: 'üye a yeni', phone: '5321234567', updatedAt: serverTimestamp() }));
  // Salonu olan üye doğrudan başka salona geçemez; önce ayrılır.
  await h.assertFails(updateDoc(doc(member, 'users', 'memberA'), { gymId: 'gymB' }));
  await h.assertSucceeds(updateDoc(doc(member, 'users', 'memberA'), { gymId: null, updatedAt: serverTimestamp() }));

  const newbie = h.as(env, 'newbie');
  await h.assertFails(updateDoc(doc(newbie, 'users', 'newbie'), { gymId: 'gymS' })); // askıdaki salon
  await h.assertFails(updateDoc(doc(newbie, 'users', 'newbie'), { gymId: 'olmayanSalon' }));
  await h.assertSucceeds(updateDoc(doc(newbie, 'users', 'newbie'), { gymId: 'gymA', updatedAt: serverTimestamp() }));
});

test('RT-04 salon yöneticisi başka salondaki kullanıcıyı antrenör yapamaz', async () => {
  const db = h.as(env, 'ownerA');
  await h.assertFails(updateDoc(doc(db, 'users', 'memberB'), { role: 'trainer' }));
  await h.assertFails(updateDoc(doc(db, 'users', 'newbie'), { role: 'trainer' }));
});

test('RT-05 salon yöneticisi üyesini gym_owner ya da super_admin yapamaz', async () => {
  const db = h.as(env, 'ownerA');
  await h.assertFails(updateDoc(doc(db, 'users', 'memberA'), { role: 'gym_owner' }));
  await h.assertFails(updateDoc(doc(db, 'users', 'memberA'), { role: 'super_admin' }));
  await h.assertFails(updateDoc(doc(db, 'users', 'memberA'), { isActive: false }));
  await h.assertFails(updateDoc(doc(db, 'users', 'ownerA'), { role: 'trainer' })); // kendisi
});

test('Salon yöneticisi: kendi salonundaki üyeyi antrenör yapar ve geri alır', async () => {
  const db = h.as(env, 'ownerA');
  await h.assertSucceeds(getDoc(doc(db, 'users', 'memberA')));
  await h.assertSucceeds(updateDoc(doc(db, 'users', 'memberA2'), { role: 'trainer', updatedAt: serverTimestamp() }));
  await h.assertSucceeds(updateDoc(doc(db, 'users', 'trainerA2'), { role: 'member', updatedAt: serverTimestamp() }));
  await h.assertFails(getDoc(doc(db, 'users', 'memberB'))); // başka salon
});

test('Platform yöneticisi: kullanıcının rolünü, etkinliğini ve salonunu değiştirir', async () => {
  const db = h.as(env, 'admin');
  await h.assertSucceeds(getDoc(doc(db, 'users', 'memberB')));
  await h.assertSucceeds(updateDoc(doc(db, 'users', 'memberB'), { isActive: false, updatedAt: serverTimestamp() }));
  await h.assertSucceeds(updateDoc(doc(db, 'users', 'pendingApplicant'), { role: 'gym_owner', gymId: 'gymB', updatedAt: serverTimestamp() }));
  await h.assertFails(updateDoc(doc(db, 'users', 'admin'), { isActive: false })); // kendisi
  await h.assertFails(updateDoc(doc(db, 'users', 'memberB'), { email: 'x@ornek.test' }));
});

test('RT-21 işlem kaydı güncellenemez ve silinemez', async () => {
  for (const uid of ['admin', 'ownerA']) {
    const db = h.as(env, uid);
    await h.assertFails(updateDoc(doc(db, 'audit_logs', 'logA'), { summary: 'değişti' }));
    await h.assertFails(deleteDoc(doc(db, 'audit_logs', 'logA')));
  }
});

test('İşlem kaydı: yalnızca kendi adına ve gerçek rolle yazılır; audit.read okur', async () => {
  const owner = h.as(env, 'ownerA');
  const log = { actorId: 'ownerA', actorName: 'Sahip A', actorRole: 'gym_owner', gymId: 'gymA', action: 'trainer.assigned', targetType: 'users', targetId: 'memberA2', summary: 'Üye A İki antrenör yapıldı', createdAt: serverTimestamp() };
  await h.assertSucceeds(setDoc(doc(owner, 'audit_logs', 'yeni1'), log));
  await h.assertFails(setDoc(doc(owner, 'audit_logs', 'yeni2'), { ...log, actorId: 'admin' }));
  await h.assertFails(setDoc(doc(owner, 'audit_logs', 'yeni3'), { ...log, actorRole: 'super_admin' }));
  await h.assertFails(getDoc(doc(owner, 'audit_logs', 'logA')));
  await h.assertSucceeds(getDoc(doc(h.as(env, 'admin'), 'audit_logs', 'logA')));
});

test('RT-22 rol kaydı: yetkisiz güncelleme, super_admin rolü ve platform yetkisi ekleme reddedilir', async () => {
  const owner = h.as(env, 'ownerA');
  await h.assertFails(updateDoc(doc(owner, 'roles', 'member'), { permissions: ['gym.join'] }));
  const admin = h.as(env, 'admin');
  await h.assertFails(updateDoc(doc(admin, 'roles', 'super_admin'), { permissions: ['gym.review'] }));
  await h.assertFails(updateDoc(doc(admin, 'roles', 'gym_owner'), { permissions: ['gym.manage_own', 'user.manage_all'] }));
  await h.assertFails(updateDoc(doc(admin, 'roles', 'trainer'), { permissions: ['role.manage'] }));
  await h.assertFails(updateDoc(doc(admin, 'roles', 'member'), { name: 'Başka Ad' }));
  await h.assertFails(updateDoc(doc(admin, 'roles', 'member'), { isSystem: true }));
});

test('Platform yöneticisi: bir rolün yetkilerini düzenler; etkin kullanıcı rolleri okur', async () => {
  const admin = h.as(env, 'admin');
  await h.assertSucceeds(updateDoc(doc(admin, 'roles', 'trainer'), { permissions: ['program.manage', 'client.manage_own'], updatedBy: 'admin', updatedAt: serverTimestamp() }));
  await h.assertSucceeds(getDoc(doc(h.as(env, 'memberA'), 'roles', 'member')));
});

test('RT-23 yetki rolden kaldırılınca o roldeki kullanıcı işlemi yapamaz', async () => {
  const owner = h.as(env, 'ownerA');
  await h.assertSucceeds(updateDoc(doc(owner, 'users', 'memberA2'), { role: 'trainer', updatedAt: serverTimestamp() }));
  const remaining = h.defaultRolePermissions().gym_owner.filter((p) => p !== 'trainer.assign');
  await h.assertSucceeds(updateDoc(doc(h.as(env, 'admin'), 'roles', 'gym_owner'), { permissions: remaining, updatedBy: 'admin', updatedAt: serverTimestamp() }));
  await h.assertFails(updateDoc(doc(owner, 'users', 'memberA'), { role: 'trainer', updatedAt: serverTimestamp() }));
});

test('RT-24 pasifleştirilmiş kullanıcı kendi users kaydı dışında okuyamaz ve yazamaz', async () => {
  const db = h.as(env, 'passive');
  await h.assertSucceeds(getDoc(doc(db, 'users', 'passive')));
  await h.assertFails(getDoc(doc(db, 'roles', 'member')));
  await h.assertFails(getDoc(doc(db, 'gyms', 'gymA')));
  await h.assertFails(getDoc(doc(db, 'announcements', 'annGymA')));
  await h.assertFails(updateDoc(doc(db, 'users', 'passive'), { fullName: 'Yeni Ad' }));
  await h.assertFails(updateDoc(doc(db, 'users', 'passive'), { isActive: true }));
  await h.assertFails(setDoc(doc(db, 'body_measurements', 'yeni'), { memberId: 'passive', measuredAt: h.fromNow(0), weightKg: 70, recordedBy: 'passive', recordedByRole: 'member' }));
});

test('Salon: platform yöneticisi oluşturur ve askıya alır; salon yöneticisi kendi salonunu düzenler', async () => {
  const admin = h.as(env, 'admin');
  const record = (await getDoc(doc(admin, 'gyms', 'gymA'))).data();
  await h.assertSucceeds(setDoc(doc(admin, 'gyms', 'yeniSalon'), { ...record, name: 'Yeni Salon', ownerId: 'pendingApplicant', applicationId: 'pendingApplicant' }));
  await h.assertSucceeds(updateDoc(doc(admin, 'gyms', 'gymB'), { status: 'suspended', updatedAt: serverTimestamp() }));

  const owner = h.as(env, 'ownerA');
  await h.assertSucceeds(updateDoc(doc(owner, 'gyms', 'gymA'), { themeColor: '#1976D2', 'settings.capacity': 150, updatedAt: serverTimestamp() }));
  await h.assertSucceeds(updateDoc(doc(owner, 'gyms', 'gymA'), { currentOccupancy: 1 }));
  await h.assertFails(updateDoc(doc(owner, 'gyms', 'gymA'), { status: 'suspended' }));
  await h.assertFails(updateDoc(doc(owner, 'gyms', 'gymA'), { ownerId: 'memberA' }));
  await h.assertFails(updateDoc(doc(owner, 'gyms', 'gymB'), { themeColor: '#1976D2' }));
  await h.assertFails(setDoc(doc(owner, 'gyms', 'kendiSalonum'), record));
  await h.assertFails(updateDoc(doc(h.as(env, 'memberA'), 'gyms', 'gymA'), { currentOccupancy: 5 }));
  await h.assertFails(deleteDoc(doc(admin, 'gyms', 'gymB')));
});

test('Salon başvurusu: üye başvurur, geri çeker, reddedileni yeniden gönderir; başkasınınkini okuyamaz', async () => {
  const application = { applicantId: 'newbie', applicantName: 'Yeni Üye', applicantEmail: 'yeni@ornek.test', gymName: 'Hayalimdeki Salon', city: 'Adana', address: 'Adres', phone: '3221234567', status: 'pending', createdAt: serverTimestamp() };
  const newbie = h.as(env, 'newbie');
  await h.assertFails(setDoc(doc(newbie, 'gym_applications', 'newbie'), { ...application, status: 'approved' }));
  await h.assertFails(setDoc(doc(newbie, 'gym_applications', 'baskasi'), application));
  await h.assertSucceeds(setDoc(doc(newbie, 'gym_applications', 'newbie'), application));
  await h.assertFails(updateDoc(doc(newbie, 'gym_applications', 'newbie'), { status: 'approved' }));
  await h.assertFails(getDoc(doc(newbie, 'gym_applications', 'pendingApplicant')));
  await h.assertSucceeds(deleteDoc(doc(newbie, 'gym_applications', 'newbie')));

  // Salonu olan kullanıcı başvuramaz.
  await h.assertFails(setDoc(doc(h.as(env, 'memberA'), 'gym_applications', 'memberA'), { ...application, applicantId: 'memberA' }));

  const rejected = h.as(env, 'rejected');
  await h.assertSucceeds(updateDoc(doc(rejected, 'gym_applications', 'rejected'), { address: 'Tam adres', status: 'pending', updatedAt: serverTimestamp() }));
});

test('Platform yöneticisi: başvuruyu okur ve karara bağlar', async () => {
  const admin = h.as(env, 'admin');
  await h.assertSucceeds(getDoc(doc(admin, 'gym_applications', 'pendingApplicant')));
  await h.assertSucceeds(updateDoc(doc(admin, 'gym_applications', 'pendingApplicant'), { status: 'rejected', rejectionReason: 'Telefon hatalı', reviewedBy: 'admin', reviewedAt: serverTimestamp() }));
});
