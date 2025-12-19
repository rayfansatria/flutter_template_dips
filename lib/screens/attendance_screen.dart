import 'package:flutter/material.dart';
import 'dart:io';
import 'dart:convert';
import '../services/location_service.dart';
import '../services/camera_service.dart';
import '../services/api_client.dart';
import '../config/app_config.dart';
import '../utils/helpers.dart';

class AttendanceScreen extends StatefulWidget {
  final AppConfig config;
  final ApiClient? apiClient;

  const AttendanceScreen({Key? key, required this.config, this.apiClient})
      : super(key: key);

  @override
  State<AttendanceScreen> createState() => _AttendanceScreenState();
}

class _AttendanceScreenState extends State<AttendanceScreen> {
  final LocationService _locationService = LocationService();
  final CameraService _cameraService = CameraService();

  bool _isLoading = false;
  bool _hasClockIn = false;
  String? _clockInTime;
  String? _clockOutTime;
  File? _capturedImage;
  double? _latitude;
  double? _longitude;
  bool _isWithinRadius = false;

  @override
  void initState() {
    super.initState();
    _checkCurrentLocation();
  }

  Future<void> _checkCurrentLocation() async {
    setState(() => _isLoading = true);

    final position = await _locationService.getCurrentLocation();

    if (position != null) {
      setState(() {
        _latitude = position.latitude;
        _longitude = position.longitude;
        _isWithinRadius = Helpers.isWithinValidRadius(
          position.latitude,
          position.longitude,
        );
      });
    } else {
      if (mounted) {
        Helpers.showSnackBar(
          context,
          'Gagal mendapatkan lokasi. Pastikan GPS aktif.',
          isError: true,
        );
      }
    }

    setState(() => _isLoading = false);
  }

  Future<void> _takeSelfie() async {
    final photo = await _cameraService.takePicture();
    if (photo != null) {
      setState(() => _capturedImage = photo);
    }
  }

  Future<void> _clockIn() async {
    if (_capturedImage == null) {
      Helpers.showSnackBar(
        context,
        'Silakan ambil foto selfie terlebih dahulu',
        isError: true,
      );
      return;
    }

    if (_latitude == null || _longitude == null) {
      Helpers.showSnackBar(
        context,
        'Lokasi tidak terdeteksi',
        isError: true,
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      // Convert image to base64 for API if available
      String? photoBase64;
      if (widget.apiClient != null) {
        final bytes = await _capturedImage!.readAsBytes();
        photoBase64 = base64Encode(bytes);

        final result = await widget.apiClient!.clockIn(
          latitude: _latitude!,
          longitude: _longitude!,
          photoBase64: photoBase64,
        );

        if (result != null) {
          setState(() {
            _hasClockIn = true;
            _clockInTime = Helpers.formatTime(DateTime.now());
          });

          if (mounted) {
            Helpers.showSnackBar(
              context,
              'Clock In berhasil! ${_isWithinRadius ? "Dalam radius kantor" : "Di luar radius kantor"}',
            );
          }
        } else {
          if (mounted) {
            Helpers.showSnackBar(
              context,
              'Gagal clock in. Silakan coba lagi.',
              isError: true,
            );
          }
        }
      } else {
        // Fallback: simulate success if no API
        await Future.delayed(const Duration(seconds: 2));
        await _cameraService.savePhoto(_capturedImage!, 'clock_in');

        setState(() {
          _hasClockIn = true;
          _clockInTime = Helpers.formatTime(DateTime.now());
        });

        if (mounted) {
          Helpers.showSnackBar(
            context,
            'Clock In berhasil (mode offline)!',
          );
        }
      }
    } catch (e) {
      print('Clock in error: $e');
      if (mounted) {
        Helpers.showSnackBar(
          context,
          'Terjadi kesalahan. Silakan coba lagi.',
          isError: true,
        );
      }
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _clockOut() async {
    if (_capturedImage == null) {
      Helpers.showSnackBar(
        context,
        'Silakan ambil foto selfie terlebih dahulu',
        isError: true,
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      String? photoBase64;
      if (widget.apiClient != null) {
        final bytes = await _capturedImage!.readAsBytes();
        photoBase64 = base64Encode(bytes);

        final result = await widget.apiClient!.clockOut(
          latitude: _latitude!,
          longitude: _longitude!,
          photoBase64: photoBase64,
        );

        if (result != null) {
          setState(() => _clockOutTime = Helpers.formatTime(DateTime.now()));

          if (mounted) {
            Helpers.showSnackBar(context, 'Clock Out berhasil!');
            Future.delayed(const Duration(seconds: 1), () {
              Navigator.pop(context);
            });
          }
        } else {
          if (mounted) {
            Helpers.showSnackBar(
              context,
              'Gagal clock out. Silakan coba lagi.',
              isError: true,
            );
          }
        }
      } else {
        // Fallback: simulate success
        await Future.delayed(const Duration(seconds: 2));
        await _cameraService.savePhoto(_capturedImage!, 'clock_out');

        setState(() => _clockOutTime = Helpers.formatTime(DateTime.now()));

        if (mounted) {
          Helpers.showSnackBar(context, 'Clock Out berhasil (mode offline)!');
          Future.delayed(const Duration(seconds: 1), () {
            Navigator.pop(context);
          });
        }
      }
    } catch (e) {
      print('Clock out error: $e');
      if (mounted) {
        Helpers.showSnackBar(
          context,
          'Terjadi kesalahan. Silakan coba lagi.',
          isError: true,
        );
      }
    } finally {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Absensi'),
        backgroundColor: colorScheme.primary,
        foregroundColor: Colors.white,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Location Status Card
                  Card(
                    color: _isWithinRadius
                        ? colorScheme.primaryContainer
                        : Colors.orange.shade100,
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Row(
                        children: [
                          Icon(
                            _isWithinRadius
                                ? Icons.location_on
                                : Icons.location_off,
                            color: _isWithinRadius
                                ? colorScheme.primary
                                : Colors.orange.shade700,
                            size: 32,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  _isWithinRadius
                                      ? 'Dalam Radius Kantor'
                                      : 'Di Luar Radius Kantor',
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                    color: _isWithinRadius
                                        ? colorScheme.primary
                                        : Colors.orange.shade900,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  _latitude != null
                                      ? 'Lat: ${_latitude!.toStringAsFixed(4)}, Lon: ${_longitude!.toStringAsFixed(4)}'
                                      : 'Lokasi tidak tersedia',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Colors.grey.shade700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.refresh),
                            onPressed: _checkCurrentLocation,
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  
                  // Camera Preview
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        children: [
                          Container(
                            height: 300,
                            decoration: BoxDecoration(
                              color: Colors.grey[200],
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: _capturedImage != null
                                ? ClipRRect(
                                    borderRadius: BorderRadius.circular(8),
                                    child: Image.file(
                                      _capturedImage!,
                                      fit: BoxFit.cover,
                                      width: double.infinity,
                                    ),
                                  )
                                : Center(
                                    child: Column(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        Icon(
                                          Icons.camera_alt,
                                          size: 64,
                                          color: Colors.grey[400],
                                        ),
                                        const SizedBox(height: 8),
                                        Text(
                                          'Belum ada foto',
                                          style: TextStyle(
                                            color: Colors.grey[600],
                                            fontSize: 14,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                          ),
                          const SizedBox(height: 16),
                          ElevatedButton.icon(
                            onPressed: _takeSelfie,
                            icon: const Icon(Icons.camera_alt),
                            label: const Text('Ambil Foto Selfie'),
                            style: ElevatedButton.styleFrom(
                              minimumSize: const Size.fromHeight(48),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  
                  // Clock In/Out Status
                  if (_hasClockIn) ...[
                    Card(
                      color: Colors.green.shade50,
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.check_circle,
                              color: Colors.green,
                              size: 32,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'Clock In',
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.green,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    _clockInTime ?? '-',
                                    style: const TextStyle(
                                      fontSize: 14,
                                      color: Colors.black87,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],
                  
                  if (_clockOutTime != null) ...[
                    Card(
                      color: Colors.blue.shade50,
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.check_circle,
                              color: Colors.blue,
                              size: 32,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'Clock Out',
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.blue,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    _clockOutTime ?? '-',
                                    style: const TextStyle(
                                      fontSize: 14,
                                      color: Colors.black87,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],
                  
                  // Action Buttons
                  if (!_hasClockIn)
                    ElevatedButton.icon(
                      onPressed: _clockIn,
                      icon: const Icon(Icons.login),
                      label: const Text('Clock In'),
                      style: ElevatedButton.styleFrom(
                        minimumSize: const Size.fromHeight(54),
                      ),
                    )
                  else if (_clockOutTime == null)
                    ElevatedButton.icon(
                      onPressed: _clockOut,
                      icon: const Icon(Icons.logout),
                      label: const Text('Clock Out'),
                      style: ElevatedButton.styleFrom(
                        minimumSize: const Size.fromHeight(54),
                      ),
                    )
                  else
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.green.shade100,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Center(
                        child: Text(
                          'Absensi hari ini sudah lengkap',
                          style: TextStyle(
                            color: Colors.green,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
    );
  }
}
