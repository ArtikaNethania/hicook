import 'package:url_launcher/url_launcher.dart';

/// buka hasil pencarian YouTube buat satu resep.
/// dipakai tombol "Tonton cara masaknya" di Detail resep
/// dan perintah suara "putar video" (aksi `putar_video` dari dialog manager).
/// balikin false kalau gagal dibuka.
Future<bool> bukaVideoResep(String kueri) async {
  final url = Uri.https('www.youtube.com', '/results', {'search_query': kueri});
  try {
    return await launchUrl(url, mode: LaunchMode.externalApplication);
  } catch (_) {
    return false;
  }
}
