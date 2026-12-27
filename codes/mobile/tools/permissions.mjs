// What the app may ask the phone for: the list in aidlc-docs/mobile-flutter-2026-12-26/rules.md, "Security". A new line there is the owner's to give.
export const IOS_QUESTIONS = new Set(['NSFaceIDUsageDescription']);
// Flutter asks this one so that its own tools can reach a debug build
const DEBUG_QUESTIONS = new Set(['NSLocalNetworkUsageDescription']);
export const ANDROID_PERMISSIONS = new Set(['INTERNET', 'RECEIVE_BOOT_COMPLETED', 'USE_BIOMETRIC', 'SCHEDULE_EXACT_ALARM']);

/** the Info.plist of an iPhone app, as an object */
export function problemsOfPlist(plist, variant = 'production') {
  const isKnown = (key) => IOS_QUESTIONS.has(key) || (variant === 'debug' && DEBUG_QUESTIONS.has(key));
  const problems = Object.keys(plist).filter((key) => key.endsWith('UsageDescription') && !isKnown(key)).map((key) => `${key} is not on the list of permissions`);
  if (plist.NSAppTransportSecurity) problems.push('NSAppTransportSecurity opens the way to plain http');
  if (plist.CFBundleURLTypes) problems.push('another app could open this one by an address of its own');
  if (plist.UIFileSharingEnabled || plist.LSSupportsOpeningDocumentsInPlace) problems.push('the files of the app can be read from outside');
  if (plist.UIBackgroundModes) problems.push('the app may not work in the background');
  return problems;
}

/** the text of Android's main manifest */
export function problemsOfManifest(manifest) {
  const problems = [...manifest.matchAll(/<uses-permission[^>]*android:name="(?:android\.permission\.)?([^"]+)"/g)].map(([, name]) => name)
    .filter((name) => !ANDROID_PERMISSIONS.has(name)).map((name) => `${name} is not on the list of permissions`);
  if (!manifest.includes('android:allowBackup="false"')) problems.push('a backup would carry the data away');
  if (!manifest.includes('android:usesCleartextTraffic="false"')) problems.push('plain http is not refused');
  // the first page is open to others, nothing else is
  if ((manifest.match(/android:exported="true"/g) ?? []).length !== 1) problems.push('more than the first page is open to other apps');
  if (/android\.intent\.action\.VIEW/.test(manifest)) problems.push('another app could open this one by an address of its own');
  return problems;
}
