import 'package:shared_preferences/shared_preferences.dart';

// Penyimpanan pengaturan di HP (shared_preferences).
// Dipakai layar Pengaturan, dan nanti oleh hicook_service.dart untuk membaca alamat server.
class PengaturanStore {
  PengaturanStore._();

  static const kunciKecepatan = 'kecepatan_bicara';
  static const kunciPengingat = 'notif_pengingat';
  static const kunciKomunitas = 'notif_komunitas';
  static const kunciServer = 'alamat_server';

  // alamat laptop yang menjalankan server, format ip:port (ganti lewat layar Pengaturan)
  static const serverBawaan = '192.168.1.10:8000';

  static Future<SharedPreferences> get _prefs => SharedPreferences.getInstance();

  static Future<double> kecepatan() async => (await _prefs).getDouble(kunciKecepatan) ?? 1.0;
  static Future<void> setKecepatan(double v) async => (await _prefs).setDouble(kunciKecepatan, v);

  static Future<bool> pengingat() async => (await _prefs).getBool(kunciPengingat) ?? true;
  static Future<void> setPengingat(bool v) async => (await _prefs).setBool(kunciPengingat, v);

  static Future<bool> komunitas() async => (await _prefs).getBool(kunciKomunitas) ?? false;
  static Future<void> setKomunitas(bool v) async => (await _prefs).setBool(kunciKomunitas, v);

  static Future<String> alamatServer() async =>
      (await _prefs).getString(kunciServer) ?? serverBawaan;
  static Future<void> setAlamatServer(String v) async =>
      (await _prefs).setString(kunciServer, v.trim());

  // alamat siap pakai untuk hicook_service.dart
  static Future<Uri> wsUri() async => Uri.parse('ws://${await alamatServer()}/ws');
  static Future<String> restBase() async => 'http://${await alamatServer()}';
}
