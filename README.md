# Flutter Attendance App Template

Template aplikasi absensi Flutter yang dapat dikonfigurasi melalui Laravel Web Admin. Aplikasi ini mendukung GPS location validation, camera selfie, dan sinkronisasi data dengan backend API.

## Features

- ✅ **Remote Configuration**: Load app config dari Laravel API atau local asset fallback
- ✅ **Authentication**: Login/logout dengan JWT token management
- ✅ **GPS Location**: Validasi lokasi absensi dengan geofence (Haversine formula)
- ✅ **Camera Integration**: Selfie capture untuk bukti absensi
- ✅ **Attendance System**: Clock-in/Clock-out dengan validasi waktu dan lokasi
- ✅ **Offline Support**: Fallback mode jika API tidak tersedia
- ✅ **Session Persistence**: SharedPreferences untuk maintain login state
- ✅ **Indonesian Locale**: Date formatting dan UI dalam Bahasa Indonesia
- ✅ **Customizable Branding**: Primary/secondary colors dari remote config

## Architecture

```
lib/
├── config/
│   └── app_config.dart          # Remote config loader
├── models/
│   ├── user_model.dart          # User data model
│   └── attendance_model.dart    # Attendance record model
├── services/
│   ├── api_client.dart          # HTTP client for Laravel API
│   ├── location_service.dart    # GPS & geofence validation
│   └── camera_service.dart      # Camera capture & image management
├── screens/
│   └── attendance_screen.dart   # Main attendance UI
├── utils/
│   ├── constants.dart           # App constants
│   └── helpers.dart             # Date format, distance calc, etc
└── main.dart                    # App entry point
```

## Prerequisites

- Flutter SDK 3.10.1 or higher
- Dart 3.0 or higher
- Android Studio / VS Code
- Laravel backend (see [API_DOCUMENTATION.md](API_DOCUMENTATION.md))

## Installation

### 1. Clone Repository
```bash
git clone <repository-url>
cd flutter_template_dips
```

### 2. Install Dependencies
```bash
flutter pub get
```

### 3. Configure Assets
Edit `assets/config.json` dengan konfigurasi institusi Anda:
```json
{
  "institution": {
    "name": "Your Institution",
    "code": "CODE"
  },
  "features": {
    "qrcode": true,
    "geofence": true,
    "photo": true
  },
  "branding": {
    "primaryColor": "#0F766E"
  },
  "api": {
    "baseUrl": "https://your-laravel-api.com"
  }
}
```

### 4. Update Constants
Edit `lib/utils/constants.dart` untuk office coordinates:
```dart
static const double officeLatitude = -6.2088;  // Jakarta latitude
static const double officeLongitude = 106.8456; // Jakarta longitude
static const double validRadius = 100; // meters
```

### 5. Run App
```bash
# Debug mode
flutter run

# Release mode
flutter run --release

# Build APK
flutter build apk --release
```

## Configuration

### Remote Config URL
Aplikasi akan fetch config dari endpoint:
```
{baseUrl}/api/config/mobile
```

Jika endpoint tidak tersedia, akan fallback ke `assets/config.json`.

### Required Permissions

**Android** (`android/app/src/main/AndroidManifest.xml`):
- `INTERNET`
- `ACCESS_FINE_LOCATION`
- `ACCESS_COARSE_LOCATION`
- `CAMERA`

**iOS** (`ios/Runner/Info.plist`):
- `NSCameraUsageDescription`
- `NSLocationWhenInUseUsageDescription`
- `NSPhotoLibraryUsageDescription`

Permissions sudah dikonfigurasi dalam template ini.

## API Integration

Aplikasi membutuhkan Laravel backend dengan endpoints:
- `POST /api/auth/login` - Authentication
- `POST /api/attendance/check-in` - Clock in
- `POST /api/attendance/check-out` - Clock out
- `GET /api/attendance/history` - Get attendance records
- `GET /api/user/profile` - Get user profile

Lihat detail lengkap di [API_DOCUMENTATION.md](API_DOCUMENTATION.md).

## Business Rules

### Geofence Validation
- Jarak maksimal dari kantor: **100 meter**
- Menggunakan Haversine formula untuk akurasi
- Status `is_within_radius` dikirim ke server

### Work Hours
- Jam kerja default: **08:00 - 17:00 WIB**
- Toleransi terlambat: **15 menit**
- Status otomatis: On Time / Late / Early Leave

### Photo Requirements
- Format: Base64 encoded
- Quality: 85%
- Front camera preferred (selfie)
- Dikirim saat check-in dan check-out

## Testing

```bash
# Run all tests
flutter test

# Run with coverage
flutter test --coverage

# Run specific test file
flutter test test/widget_test.dart
```

## Troubleshooting

### Location Permission Denied
- Pastikan GPS enabled di device
- Check permission di Settings > Apps > [App Name] > Permissions
- iOS: Pastikan "Location Services" enabled

### Camera Not Working
- Check permission di device settings
- iOS: Pastikan app memiliki camera access

### API Connection Failed
- Check `baseUrl` di config.json
- Pastikan Laravel API running
- Check network connectivity
- Verify API endpoints dengan curl/Postman

### Build Failed (Gradle)
```bash
cd android
./gradlew clean
cd ..
flutter clean
flutter pub get
flutter run
```

## Development

### Add New Dependency
```bash
flutter pub add package_name
```

### Format Code
```bash
flutter format lib/
```

### Analyze Code
```bash
flutter analyze
```

## Production Deployment

### Android APK
```bash
flutter build apk --release --split-per-abi
```

Output: `build/app/outputs/flutter-apk/`

### Android App Bundle (Google Play)
```bash
flutter build appbundle --release
```

Output: `build/app/outputs/bundle/release/`

### iOS
```bash
flutter build ios --release
```

Open `ios/Runner.xcworkspace` di Xcode untuk signing & upload.

## Reference

Aplikasi ini terinspirasi dari struktur UI repository:
- [nadhiipp/Absensi-Dipointer](https://github.com/nadhiipp/Absensi-Dipointer)

Dengan tambahan:
- Laravel API integration
- Offline mode support
- Remote configuration
- Enhanced session management

## License

This project is licensed under the MIT License.

## Support

Untuk pertanyaan atau issues, silakan buat issue di repository atau hubungi tim development.
