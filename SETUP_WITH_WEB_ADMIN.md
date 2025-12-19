# Setup Flutter App dengan Laravel Web Admin (rayfansatria/web-admin)

## 📋 Ringkasan

Repository **rayfansatria/web-admin** adalah sistem admin Laravel untuk:
- ✅ Mengelola institutions (multi-tenant)
- ✅ Konfigurasi app settings (branding, features, dll)
- ✅ Generate APK secara otomatis
- ❌ **TIDAK MEMILIKI** API endpoints untuk mobile app attendance

**Yang perlu dilakukan:**
1. **Laravel**: Tambah API endpoints untuk mobile (login, attendance, dll)
2. **Flutter**: Sesuaikan struktur config dengan web-admin
3. **Database**: Setup database & run migrations
4. **Testing**: Integrasi penuh

---

## 🔍 Analisis Repo rayfansatria/web-admin

### ✅ Yang Sudah Ada:

#### 1. Database Structure
```sql
-- institutions table
id, code, name, timezone, logo_url, is_active, timestamps

-- institution_settings table (key-value pairs)
id, institution_id, key, value, value_type, timestamps

-- app_builds table
id, institution_id, config_snapshot_json, status, platform, 
artifact_url, build_log, finished_at, timestamps

-- users table (Laravel default untuk admin)
```

#### 2. Web Admin Features
- **Login Admin**: `/login` (POST email, password)
- **Institutions Management**: `/admin/institutions`
  - Create, Edit, Configure
  - Feature toggles
  - Generate APK
- **API Endpoints** (untuk web admin):
  ```
  GET  /api/institutions - List institutions
  GET  /api/institutions/{id} - Detail + settings
  PUT  /api/institutions/{id}/settings - Update settings
  POST /api/institutions/{id}/generate-app - Trigger APK build
  GET  /api/builds/{buildId} - Check build status
  GET  /api/app-builds - List builds
  ```

#### 3. Config Generator
File: `app/Services/AppConfigGenerator.php`
- Generate config JSON untuk mobile app
- Include: institution info, features, branding, attendance settings
- Output example:
  ```json
  {
    "appId": "com.example.absensi.ABC",
    "displayName": "PT ABC",
    "institution": {"id": 1, "code": "ABC", "name": "PT ABC"},
    "features": {
      "attendance": {"enabled": true},
      "overtime": {"enabled": false}
    },
    "branding": {
      "primaryColor": "#3B82F6",
      "logoUrl": "https://..."
    }
  }
  ```

#### 4. APK Builder
File: `app/Services/FlutterAppBuilder.php`
- Copy flutter template
- Inject config.json ke assets/
- Modify AndroidManifest.xml, build.gradle
- Execute `flutter build apk`
- Upload APK hasil build

### ❌ Yang BELUM Ada (Perlu Ditambah):

#### Mobile API Endpoints untuk Attendance App
Repository ini **TIDAK PUNYA** endpoints untuk mobile app seperti:
```
❌ POST /api/mobile/auth/login - Mobile login
❌ POST /api/mobile/auth/logout - Mobile logout
❌ POST /api/mobile/attendance/check-in - Clock in
❌ POST /api/mobile/attendance/check-out - Clock out
❌ GET  /api/mobile/attendance/history - Attendance history
❌ GET  /api/mobile/user/profile - User profile
❌ GET  /api/mobile/config - Mobile app config
```

**Kesimpulan**: Web-admin hanya untuk generate APK. Perlu tambah API mobile attendance!

---

## 🛠️ Langkah Setup

### BAGIAN 1: Setup Laravel Web Admin

#### 1.1 Clone & Install Laravel
```bash
cd C:\laragon\www
git clone https://github.com/rayfansatria/web-admin.git
cd web-admin

# Install dependencies
composer install

# Copy .env
copy .env.example .env

# Generate key
php artisan key:generate
```

#### 1.2 Konfigurasi Database
Edit `.env`:
```env
DB_CONNECTION=mysql
DB_HOST=127.0.0.1
DB_PORT=3306
DB_DATABASE=absensi_admin
DB_USERNAME=root
DB_PASSWORD=

# Flutter Template Path (sesuaikan dengan lokasi flutter_template_dips kamu)
FLUTTER_TEMPLATE_PATH="C:/laragon/www/flutter_template_dips"
FLUTTER_CMD="C:/Users/rayfa/flutter/bin/flutter.bat"

# APP URL
APP_URL=http://localhost:8000
```

#### 1.3 Run Migrations
```bash
# Buat database dulu di phpMyAdmin atau:
mysql -u root -e "CREATE DATABASE absensi_admin"

# Run migrations
php artisan migrate

# (Optional) Seed admin user
php artisan tinker
>>> \App\Models\User::create(['name'=>'Admin','email'=>'admin@admin.com','password'=>bcrypt('admin123')]);
>>> exit
```

#### 1.4 Jalankan Laravel
```bash
php artisan serve
# Buka: http://127.0.0.1:8000
# Login: admin@admin.com / admin123
```

---

### BAGIAN 2: Tambah API Mobile Endpoints

**PENTING**: Web-admin belum punya API untuk mobile app. Kamu perlu buat sendiri!

#### 2.1 Buat Migration untuk Users & Attendance

```bash
cd C:\laragon\www\web-admin

# Migration untuk employees/users mobile
php artisan make:migration create_employees_table

# Migration untuk attendance records
php artisan make:migration create_attendance_records_table
```

Edit migration `database/migrations/xxxx_create_employees_table.php`:
```php
<?php
use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration {
    public function up() {
        Schema::create('employees', function (Blueprint $table) {
            $table->id();
            $table->foreignId('institution_id')->constrained()->cascadeOnDelete();
            $table->string('nip')->unique();
            $table->string('name');
            $table->string('email')->unique();
            $table->string('password');
            $table->string('department')->nullable();
            $table->string('position')->nullable();
            $table->string('photo_url')->nullable();
            $table->string('phone')->nullable();
            $table->text('address')->nullable();
            $table->boolean('is_active')->default(true);
            $table->timestamps();
        });
    }

    public function down() {
        Schema::dropIfExists('employees');
    }
};
```

Edit migration `database/migrations/xxxx_create_attendance_records_table.php`:
```php
<?php
use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration {
    public function up() {
        Schema::create('attendance_records', function (Blueprint $table) {
            $table->id();
            $table->foreignId('employee_id')->constrained()->cascadeOnDelete();
            $table->foreignId('institution_id')->constrained()->cascadeOnDelete();
            $table->date('date');
            $table->timestamp('clock_in_time')->nullable();
            $table->timestamp('clock_out_time')->nullable();
            $table->decimal('clock_in_latitude', 10, 7)->nullable();
            $table->decimal('clock_in_longitude', 10, 7)->nullable();
            $table->decimal('clock_out_latitude', 10, 7)->nullable();
            $table->decimal('clock_out_longitude', 10, 7)->nullable();
            $table->string('clock_in_photo')->nullable();
            $table->string('clock_out_photo')->nullable();
            $table->string('status')->default('Present'); // On Time, Late, etc
            $table->text('notes')->nullable();
            $table->boolean('is_within_radius')->default(false);
            $table->timestamps();
            
            $table->unique(['employee_id', 'date']);
        });
    }

    public function down() {
        Schema::dropIfExists('attendance_records');
    }
};
```

Run migrations:
```bash
php artisan migrate
```

#### 2.2 Buat Models

**app/Models/Employee.php**:
```php
<?php
namespace App\Models;

use Illuminate\Foundation\Auth\User as Authenticatable;
use Laravel\Sanctum\HasApiTokens;

class Employee extends Authenticatable
{
    use HasApiTokens;

    protected $fillable = [
        'institution_id', 'nip', 'name', 'email', 'password',
        'department', 'position', 'photo_url', 'phone', 'address', 'is_active'
    ];

    protected $hidden = ['password'];

    protected $casts = [
        'is_active' => 'boolean',
    ];

    public function institution() {
        return $this->belongsTo(Institution::class);
    }

    public function attendanceRecords() {
        return $this->hasMany(AttendanceRecord::class);
    }
}
```

**app/Models/AttendanceRecord.php**:
```php
<?php
namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class AttendanceRecord extends Model
{
    protected $fillable = [
        'employee_id', 'institution_id', 'date',
        'clock_in_time', 'clock_out_time',
        'clock_in_latitude', 'clock_in_longitude',
        'clock_out_latitude', 'clock_out_longitude',
        'clock_in_photo', 'clock_out_photo',
        'status', 'notes', 'is_within_radius'
    ];

    protected $casts = [
        'date' => 'date',
        'clock_in_time' => 'datetime',
        'clock_out_time' => 'datetime',
        'is_within_radius' => 'boolean',
    ];

    public function employee() {
        return $this->belongsTo(Employee::class);
    }

    public function institution() {
        return $this->belongsTo(Institution::class);
    }
}
```

#### 2.3 Buat Mobile API Controller

**app/Http/Controllers/Mobile/AuthController.php**:
```php
<?php
namespace App\Http\Controllers\Mobile;

use App\Http\Controllers\Controller;
use App\Models\Employee;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Hash;

class AuthController extends Controller
{
    public function login(Request $request)
    {
        $request->validate([
            'email' => 'required|email',
            'password' => 'required',
        ]);

        $employee = Employee::where('email', $request->email)
            ->where('is_active', true)
            ->first();

        if (!$employee || !Hash::check($request->password, $employee->password)) {
            return response()->json([
                'success' => false,
                'message' => 'Email atau password salah'
            ], 401);
        }

        $token = $employee->createToken('mobile-app')->plainTextToken;

        return response()->json([
            'success' => true,
            'token' => $token,
            'user' => [
                'id' => $employee->id,
                'name' => $employee->name,
                'email' => $employee->email,
                'nip' => $employee->nip,
                'department' => $employee->department,
                'position' => $employee->position,
                'photo_url' => $employee->photo_url,
            ]
        ]);
    }

    public function logout(Request $request)
    {
        $request->user()->currentAccessToken()->delete();

        return response()->json([
            'success' => true,
            'message' => 'Logged out successfully'
        ]);
    }

    public function profile(Request $request)
    {
        return response()->json([
            'success' => true,
            'data' => [
                'id' => $request->user()->id,
                'name' => $request->user()->name,
                'email' => $request->user()->email,
                'nip' => $request->user()->nip,
                'department' => $request->user()->department,
                'position' => $request->user()->position,
                'photo_url' => $request->user()->photo_url,
                'phone' => $request->user()->phone,
                'address' => $request->user()->address,
            ]
        ]);
    }
}
```

**app/Http/Controllers/Mobile/AttendanceController.php**:
```php
<?php
namespace App\Http\Controllers\Mobile;

use App\Http\Controllers\Controller;
use App\Models\AttendanceRecord;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Storage;

class AttendanceController extends Controller
{
    public function checkIn(Request $request)
    {
        $request->validate([
            'datetime' => 'required|date',
            'latitude' => 'required|numeric',
            'longitude' => 'required|numeric',
            'photo' => 'required|string', // base64
            'notes' => 'nullable|string',
        ]);

        $employee = $request->user();
        $date = date('Y-m-d', strtotime($request->datetime));

        // Check if already checked in today
        $existing = AttendanceRecord::where('employee_id', $employee->id)
            ->where('date', $date)
            ->first();

        if ($existing && $existing->clock_in_time) {
            return response()->json([
                'success' => false,
                'message' => 'Anda sudah melakukan check-in hari ini'
            ], 400);
        }

        // Save photo
        $photoPath = null;
        if ($request->photo) {
            $photoData = base64_decode($request->photo);
            $photoPath = 'attendance/' . $employee->id . '_' . time() . '_in.jpg';
            Storage::disk('public')->put($photoPath, $photoData);
        }

        // Calculate if within radius (simple check, you can enhance this)
        $isWithinRadius = $this->checkRadius(
            $request->latitude,
            $request->longitude,
            $employee->institution
        );

        $record = AttendanceRecord::updateOrCreate(
            [
                'employee_id' => $employee->id,
                'date' => $date,
            ],
            [
                'institution_id' => $employee->institution_id,
                'clock_in_time' => $request->datetime,
                'clock_in_latitude' => $request->latitude,
                'clock_in_longitude' => $request->longitude,
                'clock_in_photo' => $photoPath ? Storage::url($photoPath) : null,
                'notes' => $request->notes,
                'is_within_radius' => $isWithinRadius,
                'status' => $this->determineStatus($request->datetime, 'in'),
            ]
        );

        return response()->json([
            'success' => true,
            'message' => 'Check-in berhasil',
            'data' => [
                'id' => $record->id,
                'clock_in_time' => $record->clock_in_time,
                'clock_in_latitude' => $record->clock_in_latitude,
                'clock_in_longitude' => $record->clock_in_longitude,
                'status' => $record->status,
                'is_within_radius' => $record->is_within_radius,
            ]
        ]);
    }

    public function checkOut(Request $request)
    {
        $request->validate([
            'datetime' => 'required|date',
            'latitude' => 'required|numeric',
            'longitude' => 'required|numeric',
            'photo' => 'required|string',
            'notes' => 'nullable|string',
        ]);

        $employee = $request->user();
        $date = date('Y-m-d', strtotime($request->datetime));

        $record = AttendanceRecord::where('employee_id', $employee->id)
            ->where('date', $date)
            ->first();

        if (!$record || !$record->clock_in_time) {
            return response()->json([
                'success' => false,
                'message' => 'Anda belum melakukan check-in hari ini'
            ], 400);
        }

        if ($record->clock_out_time) {
            return response()->json([
                'success' => false,
                'message' => 'Anda sudah melakukan check-out hari ini'
            ], 400);
        }

        // Save photo
        $photoPath = null;
        if ($request->photo) {
            $photoData = base64_decode($request->photo);
            $photoPath = 'attendance/' . $employee->id . '_' . time() . '_out.jpg';
            Storage::disk('public')->put($photoPath, $photoData);
        }

        $record->update([
            'clock_out_time' => $request->datetime,
            'clock_out_latitude' => $request->latitude,
            'clock_out_longitude' => $request->longitude,
            'clock_out_photo' => $photoPath ? Storage::url($photoPath) : null,
        ]);

        return response()->json([
            'success' => true,
            'message' => 'Check-out berhasil',
            'data' => [
                'id' => $record->id,
                'clock_out_time' => $record->clock_out_time,
                'clock_out_latitude' => $record->clock_out_latitude,
                'clock_out_longitude' => $record->clock_out_longitude,
            ]
        ]);
    }

    public function history(Request $request)
    {
        $employee = $request->user();
        $startDate = $request->query('start_date');
        $endDate = $request->query('end_date');

        $query = AttendanceRecord::where('employee_id', $employee->id);

        if ($startDate) {
            $query->where('date', '>=', $startDate);
        }

        if ($endDate) {
            $query->where('date', '<=', $endDate);
        }

        $records = $query->orderBy('date', 'desc')->get();

        return response()->json([
            'success' => true,
            'data' => $records->map(function ($record) {
                return [
                    'id' => $record->id,
                    'date' => $record->date->format('Y-m-d'),
                    'clock_in_time' => $record->clock_in_time?->toISOString(),
                    'clock_out_time' => $record->clock_out_time?->toISOString(),
                    'clock_in_latitude' => $record->clock_in_latitude,
                    'clock_in_longitude' => $record->clock_in_longitude,
                    'clock_out_latitude' => $record->clock_out_latitude,
                    'clock_out_longitude' => $record->clock_out_longitude,
                    'clock_in_photo' => $record->clock_in_photo,
                    'clock_out_photo' => $record->clock_out_photo,
                    'status' => $record->status,
                    'notes' => $record->notes,
                ];
            })
        ]);
    }

    private function checkRadius($lat, $lon, $institution)
    {
        // Get office coordinates from institution settings
        $settings = $institution->settingsKeyValue();
        $officeLat = $settings['office.latitude'] ?? -6.2088;
        $officeLon = $settings['office.longitude'] ?? 106.8456;
        $validRadius = $settings['office.valid_radius'] ?? 100; // meters

        $distance = $this->haversineDistance($lat, $lon, $officeLat, $officeLon);
        return $distance <= $validRadius;
    }

    private function haversineDistance($lat1, $lon1, $lat2, $lon2)
    {
        $earthRadius = 6371000; // meters
        $dLat = deg2rad($lat2 - $lat1);
        $dLon = deg2rad($lon2 - $lon1);
        $a = sin($dLat / 2) * sin($dLat / 2) +
            cos(deg2rad($lat1)) * cos(deg2rad($lat2)) *
            sin($dLon / 2) * sin($dLon / 2);
        $c = 2 * atan2(sqrt($a), sqrt(1 - $a));
        return $earthRadius * $c;
    }

    private function determineStatus($datetime, $type)
    {
        $hour = date('H', strtotime($datetime));
        if ($type === 'in') {
            return $hour <= 8 || ($hour == 8 && date('i', strtotime($datetime)) <= 15) ? 'On Time' : 'Late';
        }
        return 'Present';
    }
}
```

**app/Http/Controllers/Mobile/ConfigController.php**:
```php
<?php
namespace App\Http\Controllers\Mobile;

use App\Http\Controllers\Controller;
use App\Services\AppConfigGenerator;
use Illuminate\Http\Request;

class ConfigController extends Controller
{
    public function getMobileConfig(Request $request)
    {
        // Get institution from query param or user
        $institutionId = $request->query('institution_id');
        
        if (!$institutionId && $request->user()) {
            $institutionId = $request->user()->institution_id;
        }

        if (!$institutionId) {
            return response()->json([
                'success' => false,
                'message' => 'Institution ID required'
            ], 400);
        }

        $generator = new AppConfigGenerator();
        $config = $generator->generateForInstitution($institutionId);

        return response()->json($config);
    }
}
```

#### 2.4 Update Routes API

Edit `routes/api.php`, tambahkan di akhir file:
```php
<?php
use App\Http\Controllers\Mobile\AuthController;
use App\Http\Controllers\Mobile\AttendanceController;
use App\Http\Controllers\Mobile\ConfigController;

// ... existing routes ...

// Mobile App API Endpoints
Route::prefix('mobile')->group(function () {
    // Public endpoints
    Route::post('/auth/login', [AuthController::class, 'login']);
    Route::get('/config', [ConfigController::class, 'getMobileConfig']);

    // Protected endpoints (require authentication)
    Route::middleware('auth:sanctum')->group(function () {
        Route::post('/auth/logout', [AuthController::class, 'logout']);
        Route::get('/user/profile', [AuthController::class, 'profile']);
        
        Route::prefix('attendance')->group(function () {
            Route::post('/check-in', [AttendanceController::class, 'checkIn']);
            Route::post('/check-out', [AttendanceController::class, 'checkOut']);
            Route::get('/history', [AttendanceController::class, 'history']);
        });
    });
});
```

#### 2.5 Install Laravel Sanctum (untuk token auth)

```bash
composer require laravel/sanctum

php artisan vendor:publish --provider="Laravel\Sanctum\SanctumServiceProvider"

php artisan migrate
```

Edit `config/sanctum.php`, pastikan:
```php
'stateful' => explode(',', env('SANCTUM_STATEFUL_DOMAINS', sprintf(
    '%s%s',
    'localhost,localhost:3000,127.0.0.1,127.0.0.1:8000,::1',
    env('APP_URL') ? ','.parse_url(env('APP_URL'), PHP_URL_HOST) : ''
))),
```

---

### BAGIAN 3: Update Flutter App

#### 3.1 Update API Client

Edit `lib/services/api_client.dart`, sesuaikan base URL dan endpoints:

```dart
class ApiClient {
  final String baseUrl;
  final http.Client _client = http.Client();
  String? _token;

  ApiClient(this.baseUrl);

  // Update endpoints untuk match Laravel routes
  Future<Map<String, dynamic>?> login(String email, String password) async {
    try {
      final response = await _client.post(
        Uri.parse('$baseUrl/api/mobile/auth/login'), // Updated path
        headers: {'Content-Type': 'application/json'},
        body: json.encode({'email': email, 'password': password}),
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['success'] == true && data['token'] != null) {
          _token = data['token'];
          await _saveToken(_token!);
          return data;
        }
      }
    } catch (e) {
      print('Login error: $e');
    }
    return null;
  }

  // Clock in dengan endpoint baru
  Future<Map<String, dynamic>?> clockIn({
    required String datetime,
    required double latitude,
    required double longitude,
    required String photoBase64,
    String? notes,
  }) async {
    if (_token == null) return null;

    try {
      final response = await _client.post(
        Uri.parse('$baseUrl/api/mobile/attendance/check-in'), // Updated path
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $_token',
        },
        body: json.encode({
          'datetime': datetime,
          'latitude': latitude,
          'longitude': longitude,
          'photo': photoBase64,
          'notes': notes,
        }),
      );

      if (response.statusCode == 200) {
        return json.decode(response.body);
      }
    } catch (e) {
      print('Clock in error: $e');
    }
    return null;
  }

  // Similar updates for clockOut, getAttendanceHistory, getUserProfile, logout
  // ... (copy dari file lama, ganti path dengan /api/mobile/...)
}
```

#### 3.2 Update Assets Config

Edit `assets/config.json`:
```json
{
  "institution": {
    "name": "PT Testing",
    "code": "TEST"
  },
  "features": {
    "qrcode": false,
    "geofence": true,
    "photo": true
  },
  "branding": {
    "primaryColor": "#0F766E",
    "secondaryColor": "#14B8A6",
    "accentColor": "#2DD4BF"
  },
  "api": {
    "baseUrl": "http://10.0.2.2:8000",
    "endpoints": {
      "login": "/api/mobile/auth/login",
      "logout": "/api/mobile/auth/logout",
      "checkIn": "/api/mobile/attendance/check-in",
      "checkOut": "/api/mobile/attendance/check-out",
      "history": "/api/mobile/attendance/history",
      "profile": "/api/mobile/user/profile",
      "config": "/api/mobile/config"
    }
  }
}
```

**Note**: `10.0.2.2` adalah IP untuk localhost dari Android Emulator. Kalau test di device fisik, ganti dengan IP komputer kamu (misal `192.168.1.10`).

---

### BAGIAN 4: Testing Lengkap

#### 4.1 Buat Test Data

Login ke Laravel tinker:
```bash
php artisan tinker
```

Buat institution dan employee:
```php
$inst = \App\Models\Institution::create([
    'code' => 'TEST',
    'name' => 'PT Testing',
    'timezone' => 'Asia/Jakarta',
    'is_active' => true
]);

// Tambah settings
\App\Models\InstitutionSetting::create([
    'institution_id' => $inst->id,
    'key' => 'office.latitude',
    'value' => '-6.2088',
    'value_type' => 'string'
]);

\App\Models\InstitutionSetting::create([
    'institution_id' => $inst->id,
    'key' => 'office.longitude',
    'value' => '106.8456',
    'value_type' => 'string'
]);

\App\Models\InstitutionSetting::create([
    'institution_id' => $inst->id,
    'key' => 'office.valid_radius',
    'value' => '100',
    'value_type' => 'string'
]);

// Buat employee untuk testing
\App\Models\Employee::create([
    'institution_id' => $inst->id,
    'nip' => '12345',
    'name' => 'Test User',
    'email' => 'test@test.com',
    'password' => bcrypt('password123'),
    'department' => 'IT',
    'position' => 'Developer',
    'is_active' => true
]);

exit
```

#### 4.2 Test API dengan Postman/curl

**Test Login**:
```bash
curl -X POST http://localhost:8000/api/mobile/auth/login \
  -H "Content-Type: application/json" \
  -d '{"email":"test@test.com","password":"password123"}'
```

Response:
```json
{
  "success": true,
  "token": "1|xxxxxxxxxxxxx",
  "user": {
    "id": 1,
    "name": "Test User",
    "email": "test@test.com",
    "nip": "12345"
  }
}
```

**Test Check-in**:
```bash
curl -X POST http://localhost:8000/api/mobile/attendance/check-in \
  -H "Content-Type: application/json" \
  -H "Authorization: Bearer YOUR_TOKEN_HERE" \
  -d '{
    "datetime":"2025-12-19T08:00:00.000Z",
    "latitude":-6.2088,
    "longitude":106.8456,
    "photo":"base64_string_here",
    "notes":"Test check-in"
  }'
```

#### 4.3 Test Flutter App

```bash
cd C:\laragon\www\flutter_template_dips

# Update config dengan IP yang benar
# Edit assets/config.json

flutter clean
flutter pub get
flutter run
```

Test flow:
1. Login dengan email: `test@test.com`, password: `password123`
2. Klik tombol "Absensi"
3. Allow GPS permission
4. Allow Camera permission
5. Ambil selfie
6. Klik "Clock In"
7. Verifikasi response berhasil

---

## 📁 File Structure Summary

```
C:\laragon\www\
├── web-admin\                    # Laravel Admin
│   ├── app\
│   │   ├── Http\Controllers\
│   │   │   ├── Admin\
│   │   │   │   └── InstitutionController.php
│   │   │   └── Mobile\           # 🆕 TAMBAH INI
│   │   │       ├── AuthController.php
│   │   │       ├── AttendanceController.php
│   │   │       └── ConfigController.php
│   │   ├── Models\
│   │   │   ├── Institution.php
│   │   │   ├── Employee.php      # 🆕 TAMBAH INI
│   │   │   └── AttendanceRecord.php # 🆕 TAMBAH INI
│   │   └── Services\
│   │       ├── AppConfigGenerator.php
│   │       └── FlutterAppBuilder.php
│   ├── database\migrations\
│   │   ├── xxxx_create_institutions_table.php
│   │   ├── xxxx_create_employees_table.php      # 🆕 TAMBAH INI
│   │   └── xxxx_create_attendance_records_table.php # 🆕 TAMBAH INI
│   └── routes\
│       ├── web.php
│       └── api.php               # 🔧 UPDATE dengan mobile endpoints
│
└── flutter_template_dips\        # Flutter App
    ├── lib\
    │   ├── services\
    │   │   └── api_client.dart   # 🔧 UPDATE endpoints
    │   └── screens\
    │       └── attendance_screen.dart
    └── assets\
        └── config.json            # 🔧 UPDATE baseUrl
```

---

## 🔗 Endpoint Mapping

| Flutter Needs | Laravel Web-Admin Status | Solution |
|--------------|--------------------------|----------|
| `POST /api/auth/login` | ❌ Not exist | ✅ Create `POST /api/mobile/auth/login` |
| `POST /api/attendance/check-in` | ❌ Not exist | ✅ Create `POST /api/mobile/attendance/check-in` |
| `POST /api/attendance/check-out` | ❌ Not exist | ✅ Create `POST /api/mobile/attendance/check-out` |
| `GET /api/attendance/history` | ❌ Not exist | ✅ Create `GET /api/mobile/attendance/history` |
| `GET /api/user/profile` | ❌ Not exist | ✅ Create `GET /api/mobile/user/profile` |
| `GET /api/config/mobile` | ⚠️ Partial (generator exists) | ✅ Create `GET /api/mobile/config` |

---

## ⚠️ Catatan Penting

1. **Storage Setup**: 
   ```bash
   php artisan storage:link
   ```
   Agar foto attendance bisa diakses via URL.

2. **CORS Configuration**: Tambah di `config/cors.php`:
   ```php
   'paths' => ['api/*', 'sanctum/csrf-cookie'],
   'supports_credentials' => true,
   ```

3. **Queue Worker**: Kalau mau generate APK jalan:
   ```bash
   php artisan queue:work
   ```

4. **Flutter Network Permission**: Sudah ada di `AndroidManifest.xml`

5. **IP Address**:
   - Emulator Android: `10.0.2.2:8000`
   - Device fisik: `192.168.x.x:8000` (cek dengan `ipconfig`)
   - iOS Simulator: `localhost:8000` atau `127.0.0.1:8000`

---

## 🎯 Next Steps

1. **Setup Laravel web-admin** (BAGIAN 1)
2. **Tambah API mobile endpoints** (BAGIAN 2) - **INI YANG PALING PENTING!**
3. **Update Flutter API client** (BAGIAN 3)
4. **Test end-to-end** (BAGIAN 4)

**Total waktu setup: ~2-3 jam**

---

## 📞 Troubleshooting

### Error: "Connection refused" di Flutter
- Cek Laravel server jalan: `php artisan serve`
- Cek IP address benar (10.0.2.2 untuk emulator)
- Cek firewall Windows allow port 8000

### Error: "Unauthenticated" 
- Token tidak tersimpan atau expired
- Cek header Authorization: `Bearer {token}`
- Cek Sanctum middleware di routes

### Error: "SQLSTATE connection refused"
- Cek MySQL/MariaDB jalan di Laragon
- Cek .env DB credentials benar
- Jalankan `php artisan migrate`

### Photo upload gagal
- Jalankan `php artisan storage:link`
- Cek permission folder storage
- Cek base64 decode berhasil

---

Selamat mencoba! 🚀
