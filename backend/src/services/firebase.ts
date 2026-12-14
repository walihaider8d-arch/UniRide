import { cert, getApps, initializeApp, type App } from 'firebase-admin/app';

const APP_NAME = 'unitrans-push';

export function getFirebaseApp(credentialsJson: string): App | null {
  if (credentialsJson.trim() === '') return null;
  const existing = getApps().find((candidate) => candidate.name === APP_NAME);
  if (existing) return existing;
  try {
    return initializeApp(
      { credential: cert(JSON.parse(credentialsJson)) },
      APP_NAME,
    );
  } catch {
    console.error(
      'Firebase credentials are unusable: FIREBASE_SERVICE_ACCOUNT_JSON is not valid JSON',
    );
    return null;
  }
}
