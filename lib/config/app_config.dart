/// The single place for app-wide settings.
///
/// To rename the app everywhere (this file, Android label, iOS display name),
/// run: `dart run tool/set_app_name.dart "Your Name"`.
library;

const appName = 'Fukdo';

/// When false, every theme is free, the paywall never shows and no purchase
/// code runs. Flip to true only after a real [PurchaseService] is wired up.
const paywallEnabled = false;

/// iOS bundle ID and Android applicationId. Mirrored in ios/Runner.xcodeproj,
/// android/app/build.gradle.kts and the TestFlight workflow. Never change it after the first upload.
const bundleId = 'com.appsbysheks.fukdo';

/// Public pages (hosted from /docs with GitHub Pages). Apple asks for a
/// privacy policy link inside the app and in App Store Connect.
const privacyPolicyUrl = 'https://abhi153628.github.io/goofu-app/privacy.html';
const termsUrl =
    'https://www.apple.com/legal/internet-services/itunes/dev/stdeula/';
const supportUrl = 'https://abhi153628.github.io/goofu-app/support.html';
