# API Documentation - Flutter Attendance App

## Overview
Aplikasi absensi Flutter ini dapat dikonfigurasi dan dikelola melalui Laravel Web Admin. Dokumen ini menjelaskan endpoint API yang diperlukan untuk integrasi penuh.

## Base Configuration

### App Config Endpoint
**GET** `/api/config/mobile`

Response struktur untuk konfigurasi aplikasi:
```json
{
  "institution": {
    "name": "Nama Institusi",
    "code": "KODE"
  },
  "features": {
    "qrcode": true,
    "geofence": true,
    "photo": true
  },
  "branding": {
    "primaryColor": "#0F766E",
    "secondaryColor": "#14B8A6",
    "accentColor": "#2DD4BF"
  },
  "api": {
    "baseUrl": "https://your-api.com",
    "endpoints": {
      "login": "/api/auth/login",
      "logout": "/api/auth/logout",
      "checkIn": "/api/attendance/check-in",
      "checkOut": "/api/attendance/check-out",
      "history": "/api/attendance/history",
      "profile": "/api/user/profile"
    }
  }
}
```

## Authentication

### Login
**POST** `/api/auth/login`

Request:
```json
{
  "email": "user@example.com",
  "password": "secret"
}
```

Response (200):
```json
{
  "success": true,
  "token": "bearer_token_here",
  "user": {
    "id": 1,
    "name": "John Doe",
    "email": "user@example.com",
    "nip": "123456789",
    "department": "IT Department",
    "position": "Staff",
    "photo_url": "https://example.com/photos/user.jpg"
  }
}
```

### Logout
**POST** `/api/auth/logout`

Headers:
```
Authorization: Bearer {token}
```

Response (200):
```json
{
  "success": true,
  "message": "Logged out successfully"
}
```

## Attendance

### Clock In
**POST** `/api/attendance/check-in`

Headers:
```
Authorization: Bearer {token}
Content-Type: application/json
```

Request:
```json
{
  "datetime": "2024-01-15T08:00:00.000Z",
  "latitude": -6.2088,
  "longitude": 106.8456,
  "photo": "base64_encoded_image_string",
  "notes": "Optional notes"
}
```

Response (200):
```json
{
  "success": true,
  "message": "Check-in berhasil",
  "data": {
    "id": 123,
    "clock_in_time": "2024-01-15T08:00:00.000Z",
    "clock_in_latitude": -6.2088,
    "clock_in_longitude": 106.8456,
    "status": "On Time",
    "is_within_radius": true
  }
}
```

Response Error (400):
```json
{
  "success": false,
  "message": "Anda sudah melakukan check-in hari ini"
}
```

### Clock Out
**POST** `/api/attendance/check-out`

Headers:
```
Authorization: Bearer {token}
Content-Type: application/json
```

Request:
```json
{
  "datetime": "2024-01-15T17:00:00.000Z",
  "latitude": -6.2088,
  "longitude": 106.8456,
  "photo": "base64_encoded_image_string",
  "notes": "Optional notes"
}
```

Response (200):
```json
{
  "success": true,
  "message": "Check-out berhasil",
  "data": {
    "id": 123,
    "clock_out_time": "2024-01-15T17:00:00.000Z",
    "clock_out_latitude": -6.2088,
    "clock_out_longitude": 106.8456,
    "work_duration": "9 jam 0 menit"
  }
}
```

### Get Attendance History
**GET** `/api/attendance/history`

Headers:
```
Authorization: Bearer {token}
```

Query Parameters:
- `start_date` (optional): Format YYYY-MM-DD
- `end_date` (optional): Format YYYY-MM-DD

Example: `/api/attendance/history?start_date=2024-01-01&end_date=2024-01-31`

Response (200):
```json
{
  "success": true,
  "data": [
    {
      "id": 123,
      "date": "2024-01-15",
      "clock_in_time": "2024-01-15T08:00:00.000Z",
      "clock_out_time": "2024-01-15T17:00:00.000Z",
      "clock_in_latitude": -6.2088,
      "clock_in_longitude": 106.8456,
      "clock_out_latitude": -6.2088,
      "clock_out_longitude": 106.8456,
      "clock_in_photo": "https://example.com/photos/checkin_123.jpg",
      "clock_out_photo": "https://example.com/photos/checkout_123.jpg",
      "status": "On Time",
      "notes": "Optional notes",
      "work_duration": "9 jam 0 menit"
    }
  ],
  "meta": {
    "total": 20,
    "current_page": 1,
    "per_page": 10
  }
}
```

## User Profile

### Get User Profile
**GET** `/api/user/profile`

Headers:
```
Authorization: Bearer {token}
```

Response (200):
```json
{
  "success": true,
  "data": {
    "id": 1,
    "name": "John Doe",
    "email": "user@example.com",
    "nip": "123456789",
    "department": "IT Department",
    "position": "Staff",
    "photo_url": "https://example.com/photos/user.jpg",
    "phone": "+628123456789",
    "address": "Jakarta, Indonesia"
  }
}
```

## Business Rules

### Geofence Validation
- Office coordinates harus dikonfigurasi di app constants
- Default radius: 100 meter
- Jika geofence enabled, sistem akan validasi jarak user dari office coordinates
- Status `is_within_radius` akan dikirim ke server

### Work Hours
- Default jam kerja: 08:00 - 17:00 WIB
- Toleransi terlambat: 15 menit
- Status attendance:
  - "On Time": Check-in <= 08:15
  - "Late": Check-in > 08:15
  - "Early Leave": Check-out < 17:00
  - "On Time": Check-out >= 17:00

### Photo Upload
- Format: Base64 encoded string
- Image quality: 85%
- Prefer front camera untuk selfie
- Photo dikirim saat check-in dan check-out

### Session Management
- Token disimpan di SharedPreferences
- Token included di semua authenticated requests via Bearer header
- Logout menghapus token dari local storage

## Error Responses

Standard error response format:
```json
{
  "success": false,
  "message": "Error message here",
  "errors": {
    "field_name": ["Error detail"]
  }
}
```

HTTP Status Codes:
- `200` - Success
- `400` - Bad Request (validation error)
- `401` - Unauthorized (token invalid/expired)
- `403` - Forbidden (insufficient permissions)
- `404` - Not Found
- `500` - Internal Server Error

## Notes for Backend Developer

1. **CORS Configuration**: Pastikan CORS dikonfigurasi untuk mobile app
2. **Token Expiration**: Implementasikan refresh token mechanism jika diperlukan
3. **File Storage**: Photo base64 harus di-decode dan disimpan di storage
4. **Distance Calculation**: Server bisa validasi ulang jarak menggunakan Haversine formula
5. **Timezone**: Semua datetime gunakan UTC, konversi ke WIB di app
6. **Naming Convention**: API bisa return snake_case atau camelCase, app support keduanya
7. **Pagination**: History endpoint harus support pagination
8. **Rate Limiting**: Implementasikan rate limiting untuk prevent abuse

## Testing

Test API dengan curl:
```bash
# Login
curl -X POST https://your-api.com/api/auth/login \
  -H "Content-Type: application/json" \
  -d '{"email":"test@example.com","password":"secret"}'

# Check-in
curl -X POST https://your-api.com/api/attendance/check-in \
  -H "Authorization: Bearer YOUR_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "datetime":"2024-01-15T08:00:00.000Z",
    "latitude":-6.2088,
    "longitude":106.8456,
    "photo":"iVBORw0KGgoAAAANSUhEUg..."
  }'
```

## Environment Variables (Laravel)

Recommended `.env` configuration:
```env
ATTENDANCE_OFFICE_LATITUDE=-6.2088
ATTENDANCE_OFFICE_LONGITUDE=106.8456
ATTENDANCE_VALID_RADIUS=100
ATTENDANCE_WORK_START=08:00
ATTENDANCE_WORK_END=17:00
ATTENDANCE_LATE_TOLERANCE=15
```
