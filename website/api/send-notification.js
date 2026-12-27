// PocketCampus push sender — free Vercel serverless function.
//
// Why this exists: sending a push notification needs a trusted
// server. Firebase's own server (Cloud Functions) requires a
// billing account, so instead this tiny function runs free on
// Vercel (Hobby plan, no card) next to the PocketCampus website.
//
// Setup (one time):
//   1. Firebase Console -> Project settings -> Service accounts
//      -> "Generate new private key" -> download the JSON file.
//   2. Vercel -> your project -> Settings -> Environment
//      Variables -> add FIREBASE_SERVICE_ACCOUNT and paste the
//      WHOLE contents of that JSON file as the value.
//   3. Put this file at website/api/send-notification.js in the
//      repo and push. Vercel redeploys automatically.
//
// SECURITY: the service-account JSON is a secret key. It belongs
// ONLY in the Vercel environment variable — never commit it to
// GitHub, never put it in the app.
//
// The app calls this with the signed-in user's Firebase ID token;
// we verify it before sending anything, so strangers cannot use
// this endpoint to spam phones.

const crypto = require('crypto');

let cachedCerts = null;
let cachedCertsAt = 0;
let cachedAccessToken = null;
let cachedAccessTokenAt = 0;

function base64UrlDecode(segment) {
  return Buffer.from(
    segment.replace(/-/g, '+').replace(/_/g, '/'),
    'base64'
  );
}

function base64UrlEncode(buffer) {
  return buffer
    .toString('base64')
    .replace(/\+/g, '-')
    .replace(/\//g, '_')
    .replace(/=+$/, '');
}

function serviceAccount() {
  const raw = process.env.FIREBASE_SERVICE_ACCOUNT;
  if (!raw) throw new Error('FIREBASE_SERVICE_ACCOUNT is not set');
  return JSON.parse(raw);
}

/// Verify a Firebase ID token (RS256) against Google's public
/// certificates. Returns the user id, or null if invalid.
async function verifyIdToken(idToken, projectId) {
  const parts = String(idToken || '').split('.');
  if (parts.length !== 3) return null;
  let header, payload;
  try {
    header = JSON.parse(base64UrlDecode(parts[0]).toString('utf8'));
    payload = JSON.parse(base64UrlDecode(parts[1]).toString('utf8'));
  } catch {
    return null;
  }
  const now = Math.floor(Date.now() / 1000);
  if (header.alg !== 'RS256' || !header.kid) return null;
  if (payload.aud !== projectId) return null;
  if (payload.iss !== `https://securetoken.google.com/${projectId}`) return null;
  if (!payload.exp || payload.exp < now) return null;
  if (!payload.sub) return null;

  if (!cachedCerts || Date.now() - cachedCertsAt > 60 * 60 * 1000) {
    const res = await fetch(
      'https://www.googleapis.com/robot/v1/metadata/x509/' +
        'securetoken@system.gserviceaccount.com'
    );
    if (!res.ok) return null;
    cachedCerts = await res.json();
    cachedCertsAt = Date.now();
  }
  const cert = cachedCerts[header.kid];
  if (!cert) return null;
  const verifier = crypto.createVerify('RSA-SHA256');
  verifier.update(`${parts[0]}.${parts[1]}`);
  const ok = verifier.verify(cert, base64UrlDecode(parts[2]));
  return ok ? payload.sub : null;
}

/// OAuth2 access token for FCM, signed with the service account.
async function fcmAccessToken(sa) {
  if (cachedAccessToken && Date.now() - cachedAccessTokenAt < 50 * 60 * 1000) {
    return cachedAccessToken;
  }
  const now = Math.floor(Date.now() / 1000);
  const header = base64UrlEncode(
    Buffer.from(JSON.stringify({ alg: 'RS256', typ: 'JWT' }))
  );
  const claims = base64UrlEncode(
    Buffer.from(
      JSON.stringify({
        iss: sa.client_email,
        scope: 'https://www.googleapis.com/auth/firebase.messaging',
        aud: 'https://oauth2.googleapis.com/token',
        iat: now,
        exp: now + 3600,
      })
    )
  );
  const signer = crypto.createSign('RSA-SHA256');
  signer.update(`${header}.${claims}`);
  const signature = base64UrlEncode(signer.sign(sa.private_key));
  const assertion = `${header}.${claims}.${signature}`;

  const res = await fetch('https://oauth2.googleapis.com/token', {
    method: 'POST',
    headers: { 'Content-Type': 'application/x-www-form-urlencoded' },
    body:
      'grant_type=urn:ietf:params:oauth:grant-type:jwt-bearer' +
      `&assertion=${assertion}`,
  });
  if (!res.ok) throw new Error(`OAuth token request failed: ${res.status}`);
  const data = await res.json();
  cachedAccessToken = data.access_token;
  cachedAccessTokenAt = Date.now();
  return cachedAccessToken;
}

module.exports = async (req, res) => {
  if (req.method !== 'POST') {
    return res.status(405).json({ error: 'POST only' });
  }
  let sa;
  try {
    sa = serviceAccount();
  } catch {
    return res.status(500).json({ error: 'Server not configured' });
  }

  const auth = req.headers.authorization || '';
  const idToken = auth.startsWith('Bearer ') ? auth.slice(7) : '';
  const uid = await verifyIdToken(idToken, sa.project_id);
  if (!uid) return res.status(401).json({ error: 'Sign in required' });

  const body = typeof req.body === 'string' ? JSON.parse(req.body) : req.body || {};
  const tokens = Array.isArray(body.tokens)
    ? body.tokens.filter((t) => typeof t === 'string' && t.length > 10).slice(0, 50)
    : [];
  const title = String(body.title || '').slice(0, 100);
  const text = String(body.body || '').slice(0, 300);
  if (tokens.length === 0 || !title || !text) {
    return res.status(400).json({ error: 'tokens, title and body required' });
  }
  const data = {};
  if (body.data && typeof body.data.groupId === 'string') {
    data.groupId = body.data.groupId.slice(0, 100);
  }

  try {
    const accessToken = await fcmAccessToken(sa);
    const url = `https://fcm.googleapis.com/v1/projects/${sa.project_id}/messages:send`;
    const results = await Promise.all(
      tokens.map(async (token) => {
        const r = await fetch(url, {
          method: 'POST',
          headers: {
            Authorization: `Bearer ${accessToken}`,
            'Content-Type': 'application/json',
          },
          body: JSON.stringify({
            message: {
              token,
              notification: { title, body: text },
              data,
              android: {
                priority: 'high',
                notification: { channel_id: 'pocketcampus' },
              },
            },
          }),
        });
        return r.ok;
      })
    );
    return res.status(200).json({ sent: results.filter(Boolean).length });
  } catch {
    return res.status(502).json({ error: 'Could not send' });
  }
};
