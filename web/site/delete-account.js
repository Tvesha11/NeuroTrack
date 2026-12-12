// Account deletion on the web, for people who no longer have the app (and
// for Google Play's "delete account" URL). It does exactly what
// Profile → Delete account does in the app: delete every task, night and
// check-in (users/{uid}/sessions|sleep|moods), the profile (users/{uid}),
// then the Firebase sign-in. Firestore's rules already let a signed-in
// person delete only their own documents — no server code is needed.

const SDK = 'https://www.gstatic.com/firebasejs/13.5.0/';

// The web app's config from lib/firebase_options.dart (DefaultFirebaseOptions.web).
// These identify the project; they are not secrets.
const firebaseConfig = {
  apiKey: 'AIzaSyA6shUnmk0pwDHwl-jHJbStBOh7BWFbZ6g',
  authDomain: 'neurotrack-79634.firebaseapp.com',
  projectId: 'neurotrack-79634',
  storageBucket: 'neurotrack-79634.firebasestorage.app',
  messagingSenderId: '604257804659',
  appId: '1:604257804659:web:21d6c2489186b4e379a506',
};

// Mirrors googleSignInEnabled in lib/features/auth/auth_widgets.dart. Turning it
// on also needs this site's domain under Firebase → Authentication → Authorized domains.
const GOOGLE_SIGN_IN = false;

const COLLECTIONS = ['sessions', 'sleep', 'moods'];

// Firebase allows deleting an account only shortly after signing in.
const RECENT_LOGIN_MS = 4 * 60 * 1000;

const $ = (id) => document.getElementById(id);

// Load Firebase in the background so signing in feels instant. Auth keeps the
// session in memory only: it never picks up, or signs out, a session of the
// NeuroTrack web app on the same site, and it ends when this page closes.
const firebase = (async () => {
  const [app, auth, fs] = await Promise.all([
    import(`${SDK}firebase-app.js`),
    import(`${SDK}firebase-auth.js`),
    import(`${SDK}firebase-firestore.js`),
  ]);
  const instance = app.initializeApp(firebaseConfig, 'delete-account');
  return {
    A: auth,
    F: fs,
    auth: auth.initializeAuth(instance, {
      persistence: auth.inMemoryPersistence,
      popupRedirectResolver: auth.browserPopupRedirectResolver,
    }),
    db: fs.getFirestore(instance),
  };
})();
firebase.catch(() => {}); // Reported when it's needed.

// Kept in memory while this page is open, to confirm it's you again right
// before the account is deleted; cleared on sign-out and when done.
let session = null; // { user, method: 'password' | 'google', email, password }

// ---------------------------------------------------------------- Messages

const contact = 'email us (see “Can’t sign in?”)';

function friendly(error) {
  const code = (error && error.code) || '';
  switch (code) {
    case 'auth/invalid-email':
      return 'That email address doesn’t look right.';
    case 'auth/missing-password':
      return 'Enter your password.';
    case 'auth/invalid-credential':
    case 'auth/invalid-login-credentials':
    case 'auth/wrong-password':
    case 'auth/user-not-found':
      return 'Email or password is incorrect.';
    case 'auth/too-many-requests':
      return 'Too many attempts. Please wait a few minutes and try again.';
    case 'auth/network-request-failed':
    case 'unavailable':
      return 'Can’t reach NeuroTrack. Check your internet connection and try again.';
    case 'auth/user-disabled':
      return `This account has been disabled. Please ${contact} and we’ll delete it for you.`;
    case 'auth/operation-not-allowed':
    case 'auth/configuration-not-found':
      return `Signing in isn’t available here right now. Please ${contact} and we’ll delete your account for you.`;
    case 'auth/requires-recent-login':
    case 'auth/user-token-expired':
      return 'For your security, please sign in again and then delete.';
    case 'auth/popup-blocked':
      return 'Your browser blocked the Google sign-in window. Allow pop-ups for this site and try again.';
    case 'auth/unauthorized-domain':
      return 'Google sign-in isn’t enabled for this website yet. Use your email and password instead.';
    case 'permission-denied':
      return `NeuroTrack couldn’t confirm this data is yours. Sign out, sign in again and retry — or ${contact}.`;
    case 'not-found':
    case 'failed-precondition':
      return `NeuroTrack’s database isn’t reachable right now. Please try again later, or ${contact} and we’ll delete your account for you.`;
    case 'deadline-exceeded':
    case 'resource-exhausted':
      return 'NeuroTrack is busy right now. Please try again in a minute.';
    case 'load-failed':
      return `Couldn’t load secure sign-in. Check your connection and reload the page — or ${contact}.`;
    default:
      return `Something went wrong. Please try again, or ${contact} and we’ll help.`;
  }
}

const cancelled = (e) => ['auth/popup-closed-by-user', 'auth/cancelled-popup-request'].includes(e && e.code);

// The project has no Firestore database yet, so nothing can be stored in it.
const noDatabase = (e) => Boolean(e) && e.code === 'not-found' && /database/i.test(e.message || '');

// Firestore retries some failures (such as a missing database) indefinitely;
// never leave someone watching a spinner.
function inTime(promise, ms = 20000) {
  return Promise.race([promise, new Promise((_, reject) => setTimeout(() => reject({ code: 'deadline-exceeded' }), ms))]);
}

function showAlert(message, { ok = false } = {}) {
  $('alert').classList.toggle('ok', ok);
  $('alert').querySelector('use').setAttribute('href', ok ? '#i-check-circle' : '#i-alert');
  $('alert-text').textContent = message;
  $('alert').hidden = false;
}

function clearAlert() {
  $('alert').hidden = true;
}

async function loadFirebase() {
  try {
    return await firebase;
  } catch (_) {
    throw { code: 'load-failed' };
  }
}

// ---------------------------------------------------------------- Steps

function show(stepId) {
  document.querySelectorAll('[data-step]').forEach((s) => { s.hidden = s.id !== stepId; });
  const heading = $(stepId).querySelector('h2');
  if (heading) heading.focus({ preventScroll: true });
  $(stepId).closest('.panel').scrollIntoView({ behavior: matchMedia('(prefers-reduced-motion: reduce)').matches ? 'auto' : 'smooth', block: 'nearest' });
}

function busy(button, on) {
  button.disabled = on;
  button.setAttribute('aria-busy', String(on));
  const existing = button.querySelector('.spinner');
  if (on && !existing) {
    const spinner = document.createElement('span');
    spinner.className = 'spinner';
    spinner.setAttribute('aria-hidden', 'true');
    button.prepend(spinner);
  } else if (!on && existing) {
    existing.remove();
  }
}

// ---------------------------------------------------------------- 1 · Sign in

const emailInput = $('email');
const passwordInput = $('password');
let triedSubmit = false;

function fieldError(input, message) {
  const error = $(`${input.id}-error`);
  input.setAttribute('aria-invalid', String(Boolean(message)));
  error.textContent = message || '';
  error.hidden = !message;
  return !message;
}

const validEmail = () => fieldError(emailInput, /^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(emailInput.value.trim()) ? '' : 'Enter the email address you use for NeuroTrack.');
const validPassword = () => fieldError(passwordInput, passwordInput.value ? '' : 'Enter your password.');

emailInput.addEventListener('blur', () => { if (triedSubmit) validEmail(); });
passwordInput.addEventListener('blur', () => { if (triedSubmit) validPassword(); });

$('toggle-password').addEventListener('click', (e) => {
  const button = e.currentTarget;
  const showing = passwordInput.type === 'text';
  passwordInput.type = showing ? 'password' : 'text';
  button.setAttribute('aria-pressed', String(!showing));
  button.setAttribute('aria-label', showing ? 'Show password' : 'Hide password');
  button.querySelector('use').setAttribute('href', showing ? '#i-eye' : '#i-eye-off');
});

$('signin-form').addEventListener('submit', async (e) => {
  e.preventDefault();
  triedSubmit = true;
  clearAlert();
  const emailOk = validEmail();
  const passwordOk = validPassword();
  if (!emailOk || !passwordOk) {
    (emailOk ? passwordInput : emailInput).focus();
    return;
  }
  const button = $('signin-btn');
  busy(button, true);
  try {
    const { A, auth } = await loadFirebase();
    const email = emailInput.value.trim();
    const password = passwordInput.value;
    const { user } = await A.signInWithEmailAndPassword(auth, email, password);
    session = { user, method: 'password', email, password };
    passwordInput.value = '';
    startConfirm();
  } catch (error) {
    showAlert(friendly(error));
  } finally {
    busy(button, false);
  }
});

$('forgot').addEventListener('click', async (e) => {
  clearAlert();
  triedSubmit = true;
  fieldError(passwordInput, '');
  if (!validEmail()) {
    emailInput.focus();
    return;
  }
  const button = e.currentTarget;
  busy(button, true);
  try {
    const { A, auth } = await loadFirebase();
    const email = emailInput.value.trim();
    await A.sendPasswordResetEmail(auth, email);
    showAlert(`If there’s a NeuroTrack account for ${email}, a link to choose a new password is on its way. Then come back here and sign in.`, { ok: true });
  } catch (error) {
    showAlert(friendly(error));
  } finally {
    busy(button, false);
  }
});

if (GOOGLE_SIGN_IN) {
  const button = $('google-btn');
  button.hidden = false;
  button.addEventListener('click', async () => {
    clearAlert();
    busy(button, true);
    try {
      const { A, auth } = await loadFirebase();
      const { user } = await A.signInWithPopup(auth, new A.GoogleAuthProvider());
      session = { user, method: 'google', email: user.email };
      startConfirm();
    } catch (error) {
      if (!cancelled(error)) showAlert(friendly(error));
    } finally {
      busy(button, false);
    }
  });
}

// ---------------------------------------------------------------- 2 · Choose and confirm

const deleteButton = $('delete-btn');
const understand = $('understand');

function mode() {
  return document.querySelector('input[name="mode"]:checked').value;
}

function syncConfirm() {
  deleteButton.disabled = !understand.checked;
  deleteButton.querySelector('.label').textContent = mode() === 'account' ? 'Delete my account and data' : 'Delete my data';
}

understand.addEventListener('change', syncConfirm);
document.querySelectorAll('input[name="mode"]').forEach((r) => r.addEventListener('change', syncConfirm));

async function startConfirm() {
  const { F, db } = await loadFirebase();
  const email = session.email || session.user.email || 'Your account';
  $('who-email').textContent = email;
  $('avatar').textContent = email.trim().charAt(0).toUpperCase() || 'N';
  understand.checked = false;
  document.querySelector('input[name="mode"][value="account"]').checked = true;
  syncConfirm();
  show('step-confirm');

  // How much is stored, so the choice is concrete.
  const counts = $('counts');
  counts.setAttribute('aria-busy', 'true');
  await Promise.all(COLLECTIONS.map(async (name) => {
    const cell = $(`n-${name}`);
    cell.classList.add('loading');
    cell.textContent = '';
    try {
      const snapshot = await inTime(F.getCountFromServer(F.collection(db, 'users', session.user.uid, name)));
      cell.textContent = snapshot.data().count.toLocaleString();
    } catch (error) {
      cell.textContent = noDatabase(error) ? '0' : '—';
    } finally {
      cell.classList.remove('loading');
    }
  }));
  counts.setAttribute('aria-busy', 'false');
}

async function signOutAndReset() {
  try {
    const { A, auth } = await loadFirebase();
    await A.signOut(auth);
  } catch (_) {
    // Signing out of an in-memory session can't meaningfully fail.
  }
  session = null;
  passwordInput.value = '';
  triedSubmit = false;
  fieldError(emailInput, '');
  fieldError(passwordInput, '');
  show('step-signin');
}

$('cancel').addEventListener('click', () => { clearAlert(); signOutAndReset(); });
$('switch-account').addEventListener('click', () => { clearAlert(); emailInput.value = ''; signOutAndReset(); });

// ---------------------------------------------------------------- 3 · Delete

function step(key, state, count) {
  const row = document.querySelector(`#progress li[data-key="${key}"]`);
  if (!row) return;
  row.dataset.state = state;
  if (count !== undefined) row.querySelector('.n').textContent = count.toLocaleString();
  const label = row.childNodes[1].textContent.trim();
  $('progress-status').textContent = state === 'done' ? `${label} deleted` : `Deleting ${label.toLowerCase()}…`;
}

async function deleteData({ F, db }, uid) {
  // A quick one-shot query first: it fails fast where a listing would keep retrying.
  try {
    await inTime(F.getCountFromServer(F.collection(db, 'users', uid, COLLECTIONS[0])));
  } catch (error) {
    if (!noDatabase(error)) throw error;
    // No database means nothing was ever stored: on to the sign-in itself.
    for (const key of [...COLLECTIONS, 'profile']) step(key, 'done', key === 'profile' ? undefined : 0);
    return;
  }
  for (const name of COLLECTIONS) {
    step(name, 'active', 0);
    let deleted = 0;
    // Pages of 400 stay under Firestore's 500-writes-per-batch limit.
    for (;;) {
      const page = await inTime(F.getDocs(F.query(F.collection(db, 'users', uid, name), F.limit(400))));
      if (page.empty) break;
      const batch = F.writeBatch(db);
      page.docs.forEach((d) => batch.delete(d.ref));
      await inTime(batch.commit());
      deleted += page.size;
      step(name, 'active', deleted);
    }
    step(name, 'done', deleted);
  }
  step('profile', 'active');
  await inTime(F.deleteDoc(F.doc(db, 'users', uid)));
  step('profile', 'done');
}

// Firebase deletes an account only if its owner signed in moments ago.
async function confirmItsYou({ A }, user, force = false) {
  const last = Date.parse(user.metadata.lastSignInTime || '');
  if (!force && Date.now() - last < RECENT_LOGIN_MS) return;
  if (session.method === 'password') {
    await A.reauthenticateWithCredential(user, A.EmailAuthProvider.credential(session.email, session.password));
  } else {
    await A.reauthenticateWithPopup(user, new A.GoogleAuthProvider());
  }
}

async function deleteAccount(fb, user) {
  step('account', 'active');
  await confirmItsYou(fb, user);
  try {
    await fb.A.deleteUser(user);
  } catch (error) {
    if (error.code !== 'auth/requires-recent-login') throw error;
    await confirmItsYou(fb, user, true);
    await fb.A.deleteUser(user);
  }
  step('account', 'done');
}

const leaveWarning = (e) => { e.preventDefault(); e.returnValue = ''; };

$('confirm-form').addEventListener('submit', async (e) => {
  e.preventDefault();
  if (!understand.checked || !session) return;
  clearAlert();
  const whole = mode() === 'account';
  document.querySelectorAll('#progress li').forEach((row) => {
    row.dataset.state = '';
    row.querySelector('.n').textContent = '';
  });
  document.querySelector('#progress li[data-key="account"]').hidden = !whole;
  show('step-working');
  window.addEventListener('beforeunload', leaveWarning);

  try {
    const fb = await loadFirebase();
    const user = fb.auth.currentUser || session.user;
    await deleteData(fb, user.uid);
    if (whole) {
      await deleteAccount(fb, user);
    } else {
      await fb.A.signOut(fb.auth);
    }
    session = null;
    $('done-title').textContent = whole ? 'Your account has been deleted' : 'Your data has been deleted';
    $('done-text').textContent = whole
      ? 'Your NeuroTrack sign-in and everything stored with it are gone. If you have the app installed, uninstall it to remove the settings kept on your phone.'
      : 'Your profile, tasks, sleep log and check-ins are gone. Your account is still there — sign in to NeuroTrack any time to start a fresh baseline.';
    show('step-done');
  } catch (error) {
    show('step-confirm');
    showAlert(`${friendly(error)} Anything already deleted stays deleted; trying again carries on from there.`);
  } finally {
    window.removeEventListener('beforeunload', leaveWarning);
  }
});
