// P-2.10 – Kural testleri için ortak kurulum: emülatör ortamı ve test verisi
//
// Testler yalnızca yerel Firebase emülatörüne bağlanır. Proje kimliği "demo-"
// ile başladığı için Firebase araçları gerçek bir projeye hiçbir koşulda
// istek göndermez.
const fs = require('node:fs');
const path = require('node:path');
const {
  initializeTestEnvironment,
  assertFails,
  assertSucceeds,
} = require('@firebase/rules-unit-testing');
const { doc, setDoc, setLogLevel, Timestamp } = require('firebase/firestore');

// Reddedilmesi beklenen her istek için SDK'nın yazdığı uyarılar kapatılır.
setLogLevel('silent');

const PROJECT_ID = 'demo-yenifit';
const ROOT = path.join(__dirname, '..', '..');
const HOUR = 60 * 60 * 1000;
const DAY = 24 * HOUR;

/** Şimdiden [ms] milisaniye sonrası (eksi değer geçmiş). */
function fromNow(ms) {
  return Timestamp.fromMillis(Date.now() + ms);
}

/** Randevu başlangıcının UTC karşılığı, yyyyMMddHHmm (docs/04, Bölüm 4.13). */
function slotKeyOf(timestamp) {
  return timestamp.toDate().toISOString().replace(/[-:T]/g, '').slice(0, 12);
}

/**
 * Dört rolün varsayılan yetkilerini docs/06 Bölüm 4.2'deki matristen okur.
 * Testler yetkileri elle yazılmış bir listeden değil dokümandan alır.
 */
function defaultRolePermissions() {
  const lines = fs
    .readFileSync(path.join(ROOT, 'docs', '06-authentication-authorization.md'), 'utf8')
    .split(/\r?\n/);
  const platform = [];
  const start = lines.findIndex((l) => l.startsWith('### 4.1 Yetki kataloğu'));
  const matrix = lines.findIndex((l) => l.startsWith('### 4.2 Varsayılan'));
  const end = lines.findIndex((l) => l.startsWith('### 4.3 Kapsam kuralları'));
  let inPlatform = false;
  for (const line of lines.slice(start, matrix)) {
    if (line.startsWith('**')) inPlatform = line.startsWith('**Platform yetkileri');
    const row = line.match(/^\| `([a-z_.]+)` \|/);
    if (row && inPlatform) platform.push(row[1]);
  }
  const roles = { super_admin: [...platform], gym_owner: [], trainer: [], member: [] };
  for (const line of lines.slice(matrix, end)) {
    const row = line.match(/^\| `([a-z_.]+)` \| (.*) \|$/);
    if (!row) continue;
    const cells = row[2].split('|').map((cell) => cell.trim() === '✓');
    ['super_admin', 'gym_owner', 'trainer', 'member'].forEach((role, index) => {
      if (cells[index]) roles[role].push(row[1]);
    });
  }
  return roles;
}

async function createEnv() {
  return initializeTestEnvironment({
    projectId: PROJECT_ID,
    firestore: { rules: fs.readFileSync(path.join(ROOT, 'firestore.rules'), 'utf8') },
  });
}

function user(fullName, role, gymId, isActive = true) {
  return {
    email: `${fullName.toLowerCase().replace(/\s+/g, '.')}@ornek.test`,
    fullName,
    fullNameLower: fullName.toLowerCase(),
    role,
    ...(gymId ? { gymId } : {}),
    isActive,
    createdAt: fromNow(-30 * DAY),
  };
}

function gym(name, ownerId, status = 'active') {
  return {
    name,
    nameLower: name.toLowerCase(),
    ownerId,
    applicationId: ownerId,
    city: 'Gaziantep',
    address: 'Örnek Mah. 1. Sok. No: 1',
    phone: '3421234567',
    themeColor: '#F4511E',
    workingHours: { mon: { open: '07:00', close: '23:00', closed: false } },
    settings: {
      capacity: 100,
      freezeMaxDays: 30,
      appointmentCancelHours: 12,
      sessionDurationMinutes: 60,
      modules: { ptAppointments: true, supplements: true },
    },
    currentOccupancy: 0,
    status,
    createdAt: fromNow(-60 * DAY),
  };
}

function membership(gymId, memberId, overrides = {}) {
  return {
    gymId,
    memberId,
    memberName: memberId,
    packageId: `paket_${gymId}`,
    packageName: 'Aylık',
    durationDays: 30,
    price: 1500,
    startDate: fromNow(-10 * DAY),
    endDate: fromNow(20 * DAY),
    status: 'active',
    frozenDaysUsed: 0,
    createdBy: gymId === 'gymA' ? 'ownerA' : 'ownerB',
    createdAt: fromNow(-10 * DAY),
    ...overrides,
  };
}

function appointment(trainerId, memberId, startAt, status, overrides = {}) {
  return {
    gymId: 'gymA',
    trainerId,
    trainerName: trainerId,
    memberId,
    memberName: memberId,
    membershipId: memberId === 'memberA' ? 'mA' : 'mA2',
    startAt,
    endAt: Timestamp.fromMillis(startAt.toMillis() + HOUR),
    slotKey: slotKeyOf(startAt),
    status,
    createdAt: fromNow(-DAY),
    ...overrides,
  };
}

/** Testlerin kullandığı sabit zamanlar; her veri kurulumunda yeniden hesaplanır. */
function times() {
  return {
    inThreeDays: fromNow(3 * DAY),
    inFourDays: fromNow(4 * DAY),
    inTwoHours: fromNow(2 * HOUR),
    twoHoursAgo: fromNow(-2 * HOUR),
    yesterday: fromNow(-DAY),
  };
}

/**
 * Ortak test verisi: iki etkin salon (gymA, gymB) ve bir askıdaki salon
 * (gymS), her rolden kullanıcılar, dört rol kaydı ve her koleksiyondan örnek
 * kayıtlar. Kurallar devre dışıyken yazılır.
 */
async function seed(env) {
  const t = times();
  const permissions = defaultRolePermissions();
  const all = [...new Set(Object.values(permissions).flat())];
  const data = {
    roles: {
      super_admin: { name: 'Platform Yöneticisi', description: 'Tüm sistem', permissions: all, isSystem: true, sortOrder: 1 },
      gym_owner: { name: 'Salon Yöneticisi', description: 'Kendi salonu', permissions: permissions.gym_owner, isSystem: false, sortOrder: 2 },
      trainer: { name: 'Antrenör', description: 'Öğrencileri', permissions: permissions.trainer, isSystem: false, sortOrder: 3 },
      member: { name: 'Üye', description: 'Kendi kayıtları', permissions: permissions.member, isSystem: false, sortOrder: 4 },
    },
    users: {
      admin: user('Platform Admin', 'super_admin', null),
      ownerA: user('Sahip A', 'gym_owner', 'gymA'),
      ownerB: user('Sahip B', 'gym_owner', 'gymB'),
      trainerA: user('Antrenör A', 'trainer', 'gymA'),
      trainerA2: user('Antrenör A İki', 'trainer', 'gymA'),
      memberA: user('Üye A', 'member', 'gymA'),
      memberA2: user('Üye A İki', 'member', 'gymA'),
      memberB: user('Üye B', 'member', 'gymB'),
      newbie: user('Yeni Üye', 'member', null),
      rejected: user('Reddedilen Başvuran', 'member', null),
      pendingApplicant: user('Bekleyen Başvuran', 'member', null),
      passive: user('Pasif Üye', 'member', 'gymA', false),
    },
    gyms: {
      gymA: gym('Salon A', 'ownerA'),
      gymB: gym('Salon B', 'ownerB'),
      gymS: gym('Askıdaki Salon', 'ownerS', 'suspended'),
    },
    gym_applications: {
      rejected: { applicantId: 'rejected', applicantName: 'Reddedilen Başvuran', applicantEmail: 'r@ornek.test', gymName: 'Deneme Salon', city: 'Ankara', address: 'Adres', phone: '3121234567', status: 'rejected', rejectionReason: 'Adres eksik', createdAt: fromNow(-5 * DAY) },
      pendingApplicant: { applicantId: 'pendingApplicant', applicantName: 'Bekleyen Başvuran', applicantEmail: 'b@ornek.test', gymName: 'Yeni Salon', city: 'İzmir', address: 'Adres', phone: '2321234567', status: 'pending', createdAt: fromNow(-DAY) },
    },
    audit_logs: {
      logA: { actorId: 'ownerA', actorName: 'Sahip A', actorRole: 'gym_owner', gymId: 'gymA', action: 'membership.created', targetType: 'memberships', targetId: 'mA', summary: 'Üye A için üyelik verildi', createdAt: fromNow(-10 * DAY) },
    },
    membership_packages: {
      paket_gymA: { gymId: 'gymA', name: 'Aylık', durationDays: 30, price: 1500, isActive: true, createdAt: fromNow(-50 * DAY) },
      paket_gymB: { gymId: 'gymB', name: 'Aylık', durationDays: 30, price: 1200, isActive: true, createdAt: fromNow(-50 * DAY) },
    },
    memberships: {
      mA: membership('gymA', 'memberA'),
      mA2: membership('gymA', 'memberA2'),
      mB: membership('gymB', 'memberB'),
      mExpired: membership('gymA', 'memberA', { startDate: fromNow(-60 * DAY), endDate: fromNow(-30 * DAY) }),
      mFrozen: membership('gymA', 'memberA', { status: 'frozen', freezeStartDate: fromNow(-DAY) }),
    },
    payments: {
      payA: { gymId: 'gymA', memberId: 'memberA', memberName: 'Üye A', membershipId: 'mA', type: 'membership', amount: 1500, method: 'cash', paidAt: fromNow(-10 * DAY), status: 'completed', createdBy: 'ownerA', createdAt: fromNow(-10 * DAY) },
      payB: { gymId: 'gymB', memberId: 'memberB', memberName: 'Üye B', membershipId: 'mB', type: 'membership', amount: 1200, method: 'card', paidAt: fromNow(-10 * DAY), status: 'completed', createdBy: 'ownerB', createdAt: fromNow(-10 * DAY) },
    },
    gym_visits: {
      visitA: { gymId: 'gymA', memberId: 'memberA', memberName: 'Üye A', membershipId: 'mA', checkInAt: fromNow(-HOUR), checkOutAt: null, method: 'qr', autoClosed: false, createdBy: 'ownerA', createdAt: fromNow(-HOUR) },
      visitB: { gymId: 'gymB', memberId: 'memberB', memberName: 'Üye B', membershipId: 'mB', checkInAt: fromNow(-HOUR), checkOutAt: null, method: 'qr', autoClosed: false, createdBy: 'ownerB', createdAt: fromNow(-HOUR) },
    },
    trainer_profiles: {
      trainerA: { gymId: 'gymA', userId: 'trainerA', fullName: 'Antrenör A', fullNameLower: 'antrenör a', specialties: ['strength'], experienceYears: 5, isAcceptingClients: true, isActive: true, createdAt: fromNow(-40 * DAY) },
      trainerA2: { gymId: 'gymA', userId: 'trainerA2', fullName: 'Antrenör A İki', fullNameLower: 'antrenör a iki', specialties: [], experienceYears: 2, isAcceptingClients: true, isActive: true, createdAt: fromNow(-40 * DAY) },
    },
    trainer_availability: {
      availA: { gymId: 'gymA', trainerId: 'trainerA', weekday: 1, startTime: '09:00', endTime: '12:00', isActive: true, createdAt: fromNow(-40 * DAY) },
    },
    trainer_clients: {
      trainerA_memberA: { gymId: 'gymA', trainerId: 'trainerA', trainerName: 'Antrenör A', memberId: 'memberA', memberName: 'Üye A', status: 'active', source: 'assigned', startedAt: fromNow(-20 * DAY), createdBy: 'ownerA', createdAt: fromNow(-20 * DAY) },
      trainerA2_memberA2: { gymId: 'gymA', trainerId: 'trainerA2', trainerName: 'Antrenör A İki', memberId: 'memberA2', memberName: 'Üye A İki', status: 'active', source: 'assigned', startedAt: fromNow(-20 * DAY), createdBy: 'ownerA', createdAt: fromNow(-20 * DAY) },
    },
    appointments: {
      apptPending: appointment('trainerA', 'memberA', t.inThreeDays, 'pending'),
      apptApproved: appointment('trainerA', 'memberA', t.inFourDays, 'approved'),
      apptSoon: appointment('trainerA', 'memberA', t.inTwoHours, 'approved'),
      apptStarted: appointment('trainerA', 'memberA', t.twoHoursAgo, 'approved'),
      apptCompleted: appointment('trainerA', 'memberA', t.yesterday, 'completed'),
      apptOther: appointment('trainerA2', 'memberA2', t.inThreeDays, 'pending'),
    },
    appointment_slots: {
      [`trainerA_${slotKeyOf(t.inThreeDays)}`]: { gymId: 'gymA', trainerId: 'trainerA', memberId: 'memberA', appointmentId: 'apptPending', slotKey: slotKeyOf(t.inThreeDays), startAt: t.inThreeDays, createdAt: fromNow(-DAY) },
    },
    exercises: {
      exGlobal: { gymId: 'global', name: 'Squat', nameLower: 'squat', muscleGroup: 'legs', equipment: 'barbell', difficulty: 'intermediate', isActive: true, createdBy: 'admin', createdAt: fromNow(-50 * DAY) },
      exGymA: { gymId: 'gymA', name: 'Salon A Özel', nameLower: 'salon a özel', muscleGroup: 'core', equipment: 'other', difficulty: 'beginner', isActive: true, createdBy: 'ownerA', createdAt: fromNow(-50 * DAY) },
      exGymB: { gymId: 'gymB', name: 'Salon B Özel', nameLower: 'salon b özel', muscleGroup: 'core', equipment: 'other', difficulty: 'beginner', isActive: true, createdBy: 'ownerB', createdAt: fromNow(-50 * DAY) },
    },
    supplements: {
      supGlobal: { gymId: 'global', name: 'Kreatin', nameLower: 'kreatin', category: 'creatine', defaultDosage: 'Günde 5 g', isActive: true, createdBy: 'admin', createdAt: fromNow(-50 * DAY) },
    },
    workout_programs: {
      progA: { gymId: 'gymA', trainerId: 'trainerA', trainerName: 'Antrenör A', memberId: 'memberA', memberName: 'Üye A', title: 'Başlangıç', goal: 'general_fitness', daysPerWeek: 3, startDate: fromNow(-5 * DAY), status: 'active', createdAt: fromNow(-5 * DAY) },
      progDraft: { gymId: 'gymA', trainerId: 'trainerA', trainerName: 'Antrenör A', memberId: 'memberA', memberName: 'Üye A', title: 'Taslak', goal: 'strength', daysPerWeek: 4, startDate: fromNow(DAY), status: 'draft', createdAt: fromNow(-DAY) },
      progA2: { gymId: 'gymA', trainerId: 'trainerA2', trainerName: 'Antrenör A İki', memberId: 'memberA2', memberName: 'Üye A İki', title: 'Kuvvet', goal: 'strength', daysPerWeek: 3, startDate: fromNow(-5 * DAY), status: 'active', createdAt: fromNow(-5 * DAY) },
    },
    program_exercises: {
      peA: { programId: 'progA', gymId: 'gymA', trainerId: 'trainerA', memberId: 'memberA', dayNumber: 1, dayTitle: 'Bacak', orderIndex: 0, exerciseId: 'exGlobal', exerciseName: 'Squat', muscleGroup: 'legs', sets: 3, reps: '12', restSeconds: 60, createdAt: fromNow(-5 * DAY) },
    },
    workout_logs: {
      wlogA: { memberId: 'memberA', programId: 'progA', programTitle: 'Başlangıç', dayNumber: 1, dayTitle: 'Bacak', performedAt: fromNow(-DAY), durationMinutes: 50, completedExerciseCount: 1, totalExerciseCount: 1, createdAt: fromNow(-DAY) },
    },
    supplement_plans: {
      planA: { gymId: 'gymA', trainerId: 'trainerA', trainerName: 'Antrenör A', memberId: 'memberA', memberName: 'Üye A', title: 'Temel', items: [{ supplementId: 'supGlobal', supplementName: 'Kreatin', dosage: 'Günde 5 g', timing: 'post_workout' }], startDate: fromNow(-5 * DAY), status: 'active', createdAt: fromNow(-5 * DAY) },
      planA2: { gymId: 'gymA', trainerId: 'trainerA2', trainerName: 'Antrenör A İki', memberId: 'memberA2', memberName: 'Üye A İki', title: 'Temel', items: [{ supplementId: 'supGlobal', supplementName: 'Kreatin', dosage: 'Günde 5 g', timing: 'morning' }], startDate: fromNow(-5 * DAY), status: 'active', createdAt: fromNow(-5 * DAY) },
    },
    body_measurements: {
      measA: { memberId: 'memberA', measuredAt: fromNow(-3 * DAY), weightKg: 80, recordedBy: 'memberA', recordedByRole: 'member', createdAt: fromNow(-3 * DAY) },
      measByTrainer: { memberId: 'memberA', measuredAt: fromNow(-2 * DAY), weightKg: 79.5, recordedBy: 'trainerA', recordedByRole: 'trainer', createdAt: fromNow(-2 * DAY) },
      measA2: { memberId: 'memberA2', measuredAt: fromNow(-3 * DAY), weightKg: 65, recordedBy: 'memberA2', recordedByRole: 'member', createdAt: fromNow(-3 * DAY) },
    },
    notifications: {
      notifA: { userId: 'memberA', gymId: 'gymA', type: 'membership_granted', title: 'Üyeliğiniz başladı', body: 'Aylık paketiniz tanımlandı.', isRead: false, createdBy: 'ownerA', createdAt: fromNow(-10 * DAY) },
      notifA2: { userId: 'memberA2', gymId: 'gymA', type: 'membership_granted', title: 'Üyeliğiniz başladı', body: 'Aylık paketiniz tanımlandı.', isRead: false, createdBy: 'ownerA', createdAt: fromNow(-10 * DAY) },
    },
    announcements: {
      annGlobal: { gymId: 'global', title: 'Sistem bakımı', body: 'Pazar gecesi bakım yapılacak.', audience: 'all', isPinned: false, publishedAt: fromNow(-DAY), createdBy: 'admin', createdByName: 'Platform Admin', createdAt: fromNow(-DAY) },
      annGymA: { gymId: 'gymA', title: 'Bayram saatleri', body: 'Bayramda 10:00–18:00 açığız.', audience: 'all', isPinned: true, publishedAt: fromNow(-DAY), createdBy: 'ownerA', createdByName: 'Sahip A', createdAt: fromNow(-DAY) },
      annGymB: { gymId: 'gymB', title: 'Yeni ekipman', body: 'Yeni koşu bantları geldi.', audience: 'all', isPinned: false, publishedAt: fromNow(-DAY), createdBy: 'ownerB', createdByName: 'Sahip B', createdAt: fromNow(-DAY) },
    },
  };

  await env.clearFirestore();
  await env.withSecurityRulesDisabled(async (context) => {
    const db = context.firestore();
    const writes = [];
    for (const [collection, records] of Object.entries(data)) {
      for (const [id, record] of Object.entries(records)) {
        writes.push(setDoc(doc(db, collection, id), record));
      }
    }
    await Promise.all(writes);
  });
  return t;
}

/** [uid] kullanıcısı olarak oturum açmış istemci. */
function as(env, uid) {
  return env.authenticatedContext(uid).firestore();
}

/** Oturum açmamış istemci. */
function anonymous(env) {
  return env.unauthenticatedContext().firestore();
}

/** Kurallar devre dışıyken tek kayıt yazar (test içinde ek veri kurmak için). */
async function adminSet(env, collection, id, record) {
  await env.withSecurityRulesDisabled((context) =>
    setDoc(doc(context.firestore(), collection, id), record),
  );
}

module.exports = {
  DAY,
  HOUR,
  adminSet,
  anonymous,
  appointment,
  as,
  assertFails,
  assertSucceeds,
  createEnv,
  defaultRolePermissions,
  fromNow,
  membership,
  seed,
  slotKeyOf,
  user,
};
