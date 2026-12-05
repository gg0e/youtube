/// Google OAuth client IDs for "سجل دخول بقناتك".
/// Create them in Google Cloud Console → APIs & Services → Credentials (one iOS client
/// with bundle id com.ytlab.youtubeLab, optionally one Web client for the browser preview),
/// enable "YouTube Analytics API" and "YouTube Data API v3", and add yourself as a test user.
/// The iOS client id must also be set in ios/Runner/Info.plist (GIDClientID + URL scheme).
const googleIosClientId = '136215284104-niu9js8c219gl2ad7mb74ohe7rtjqsc7.apps.googleusercontent.com';
const googleWebClientId = '';

/// The app's iOS bundle id. Sent as X-Ios-Bundle-Identifier so API keys that are
/// restricted to "iOS apps" with this bundle id accept the app's requests.
const iosBundleId = 'com.ytlab.youtubeLab';

/// Keys baked into the build at compile time (via --dart-define in CI), so the app
/// works without the user entering anything. They are NOT stored in source; CI
/// injects them from GitHub repository secrets YT_KEY and GEMINI_KEY.
const builtInYouTubeKey = String.fromEnvironment('YT_KEY');
const builtInGeminiKey = String.fromEnvironment('GEMINI_KEY');
