/// Set to false to run the app on built-in demo data without Firebase.
const bool useFirebase = true;

/// Cloudinary settings for service photos. Both values are safe to keep in
/// the app. NEVER put the Cloudinary API secret here.
///
/// 1. Cloud name: shown on your Cloudinary dashboard.
/// 2. Upload preset: Settings > Upload > Upload presets, signing mode "Unsigned".
const String cloudinaryCloudName = 'YOUR_CLOUD_NAME';
const String cloudinaryUploadPreset = 'YOUR_UPLOAD_PRESET';

bool get cloudinaryConfigured =>
    cloudinaryCloudName != 'YOUR_CLOUD_NAME' &&
    cloudinaryUploadPreset != 'YOUR_UPLOAD_PRESET';
