import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

// bentuk resep yang dipakai semua layar. bisa dari data contoh (offline) atau dari server
class Resep {
  const Resep({
    required this.judul,
    this.id,
    this.foto,
    this.menit,
    this.tingkat,
    this.rating,
    this.ulasan,
    this.loves,
    this.porsi = 2,
    this.kategori = '',
    this.fotoBesar,
    this.bahan = const [],
    this.langkah = const [],
    this.tips = const [],
    this.jumlahBahan,
    this.jumlahLangkah,
    this.url,
    this.favorit = false,
  });

  final String? id;            // id di server (R00000), null kalau data contoh
  final String judul;
  final String? foto;          // asset lokal, server ga punya foto jadi null
  final int? menit;
  final String? tingkat;
  final double? rating;
  final int? ulasan;
  final int? loves;            // jumlah suka dari cookpad (data server)
  final int porsi;
  final String kategori;
  final String? fotoBesar;
  final List<String> bahan;
  final List<String> langkah;
  final List<String> tips;
  final int? jumlahBahan;      // dari ringkasan server, sebelum detailnya diambil
  final int? jumlahLangkah;
  final String? url;
  final bool favorit;          // udah di-bookmark di server

  factory Resep.dariServer(Map<String, dynamic> j) => Resep(
        id: j['id'] as String,
        judul: j['judul'] as String,
        kategori: (j['kategori'] ?? '') as String,
        loves: (j['loves'] as num?)?.toInt(),
        porsi: (j['porsi'] as num?)?.toInt() ?? 2,
        bahan: [for (final b in (j['bahan'] as List? ?? const [])) '$b'],
        langkah: [for (final l in (j['langkah'] as List? ?? const [])) '$l'],
        jumlahBahan: (j['jumlah_bahan'] as num?)?.toInt(),
        jumlahLangkah: (j['jumlah_langkah'] as num?)?.toInt(),
        url: j['url'] as String?,
        favorit: j['favorit'] == true,
      );

  int get nBahan => bahan.isNotEmpty ? bahan.length : (jumlahBahan ?? 0);
  int get nLangkah => langkah.isNotEmpty ? langkah.length : (jumlahLangkah ?? 0);

  // data server ga ada fotonya, jadi kartunya pakai ikon sesuai kategori
  IconData get ikon => switch (kategori) {
        'ayam' => LucideIcons.drumstick,
        'sapi' || 'kambing' => LucideIcons.beef,
        'ikan' || 'udang' => LucideIcons.fish,
        'telur' => LucideIcons.egg,
        'sayur' => LucideIcons.salad,
        _ => LucideIcons.cookingPot,
      };

  String? tipLangkah(int i) => i < tips.length ? tips[i] : null;

  // baris kecil di kartu, contoh "20 menit · Mudah" atau "14 bahan · 6 langkah"
  String get meta => menit != null ? '$menit menit · ${tingkat ?? 'Mudah'}' : '$nBahan bahan · $nLangkah langkah';

  // baris kecil di kartu panjang, contoh "20 menit · 2 porsi"
  String get info => menit != null ? '$menit menit · $porsi porsi' : '$nBahan bahan · $nLangkah langkah';

  // baris merah di kartu, contoh "★ 4,9 · Resep teruji" atau "♥ 71 suka"
  String get sorotan {
    if (rating != null) return '★ ${rating.toString().replaceAll('.', ',')}  ·  Resep teruji';
    if (loves != null) return '♥ $loves suka  ·  Cookpad';
    return 'Resep teruji';
  }

  String get ratingText {
    if (rating != null) return '★ ${rating.toString().replaceAll('.', ',')}${ulasan != null ? ' ($ulasan)' : ''}';
    return '♥ ${loves ?? 0} suka';
  }

  Resep salinDengan({List<String>? bahan, List<String>? langkah, int? porsi}) => Resep(
        id: id, judul: judul, foto: foto, menit: menit, tingkat: tingkat, rating: rating,
        ulasan: ulasan, loves: loves, porsi: porsi ?? this.porsi, kategori: kategori,
        fotoBesar: fotoBesar, bahan: bahan ?? this.bahan, langkah: langkah ?? this.langkah,
        tips: tips, jumlahBahan: jumlahBahan, jumlahLangkah: jumlahLangkah, url: url,
        favorit: favorit,
      );
}

const resepContoh = [
  Resep(
    judul: 'Nasi Goreng Spesial',
    foto: 'assets/images/nasi_goreng.jpg',
    fotoBesar: 'assets/images/nasi_goreng_detail.jpg',
    menit: 20,
    tingkat: 'Mudah',
    rating: 4.9,
    ulasan: 128,
    kategori: 'nasi',
    bahan: [
      '2 piring nasi putih dingin',
      '2 butir telur, 100 g ayam potong',
      '3 bawang merah, 2 bawang putih',
      '2 sdm kecap manis, garam, merica',
    ],
    langkah: [
      'Cincang bawang dan siapkan bahan.',
      'Tumis bawang sampai harum, kira-kira 1 menit.',
      'Masukkan ayam, masak selama 3 menit.',
      'Masukkan nasi dan kecap. Aduk selama 2 menit.',
      'Goreng telur mata sapi, sajikan di atas nasi.',
    ],
    tips: [
      'Potong ayam kecil-kecil biar cepat matang.',
      'Pakai api sedang biar bawang ga gosong.',
      'Aduk sesekali sampai ayam berubah warna.',
      'Gunakan api sedang. Aduk sampai bumbu merata dan nasi terasa panas.',
      'Taburi bawang goreng kalau ada.',
    ],
  ),
  Resep(
    judul: 'Ayam Kecap Rumahan',
    foto: 'assets/images/ayam_kecap.jpg',
    menit: 30,
    tingkat: 'Mudah',
    rating: 4.9,
    porsi: 3,
    kategori: 'ayam',
    ulasan: 96,
    bahan: [
      '500 g ayam potong',
      '4 bawang merah, 3 bawang putih',
      '4 sdm kecap manis',
      '1 ruas jahe, garam, merica, air secukupnya',
    ],
    langkah: [
      'Cuci ayam lalu lumuri garam dan merica.',
      'Goreng ayam setengah matang, tiriskan.',
      'Tumis bawang dan jahe sampai harum.',
      'Masukkan ayam, kecap, dan sedikit air.',
      'Masak 10 menit sampai kuah menyusut dan bumbu meresap.',
    ],
  ),
  Resep(
    judul: 'Soto Ayam Bening',
    foto: 'assets/images/soto_ayam.jpg',
    menit: 30,
    tingkat: 'Mudah',
    rating: 4.9,
    kategori: 'ayam',
    ulasan: 74,
    bahan: [
      '300 g dada ayam',
      '1 liter air, 2 batang serai',
      '5 bawang merah, 3 bawang putih, kunyit',
      'Tauge, kol, soun, jeruk nipis',
    ],
    langkah: [
      'Rebus ayam dengan serai selama 20 menit.',
      'Haluskan bawang dan kunyit, lalu tumis.',
      'Masukkan bumbu ke rebusan ayam.',
      'Angkat ayam, suwir-suwir.',
      'Sajikan dengan tauge, kol, soun, dan jeruk nipis.',
    ],
  ),
  Resep(
    judul: 'Capcay Sayur Segar',
    foto: 'assets/images/capcay.jpg',
    menit: 15,
    tingkat: 'Mudah',
    rating: 4.9,
    kategori: 'sayur',
    ulasan: 52,
    bahan: [
      '1 wortel, 5 kuntum brokoli',
      'Sawi putih, jagung muda',
      '2 bawang putih, 1 sdm saus tiram',
      'Garam, merica, 100 ml air',
    ],
    langkah: [
      'Potong semua sayuran.',
      'Tumis bawang putih sampai harum.',
      'Masukkan wortel dan jagung muda dulu.',
      'Tambahkan sayuran lain, saus tiram, dan air.',
      'Masak 2 menit sampai sayur layu, angkat.',
    ],
  ),
  Resep(
    judul: 'Nasi Goreng Kampung',
    foto: 'assets/images/nasi_goreng_2.jpg',
    menit: 15,
    tingkat: 'Mudah',
    rating: 4.9,
    kategori: 'nasi',
    ulasan: 88,
    bahan: [
      '2 piring nasi putih',
      '2 cabai merah, 3 bawang merah, 1 bawang putih',
      '1 sdt terasi, 1 sdm kecap manis',
      'Timun dan kerupuk',
    ],
    langkah: [
      'Ulek cabai, bawang, dan terasi.',
      'Tumis bumbu ulek selama 2 menit.',
      'Masukkan nasi dan kecap, aduk rata.',
      'Cicipi, tambah garam kalau kurang.',
      'Sajikan dengan timun dan kerupuk.',
    ],
  ),
  Resep(
    judul: 'Nasi Goreng Sayur',
    foto: 'assets/images/nasi_goreng_3.jpg',
    menit: 20,
    tingkat: 'Mudah',
    rating: 4.9,
    kategori: 'nasi',
    ulasan: 61,
    bahan: [
      '2 piring nasi putih',
      '1 wortel, segenggam buncis',
      '2 bawang putih, 1 butir telur',
      'Kecap asin, garam, merica',
    ],
    langkah: [
      'Potong dadu wortel dan buncis.',
      'Tumis bawang putih, lalu orak-arik telur.',
      'Masukkan sayuran, masak 3 menit sampai empuk.',
      'Masukkan nasi dan bumbu, aduk rata.',
      'Sajikan selagi hangat.',
    ],
  ),
];

// pencarian bohongan: cocokin kata di perintah sama judul resep
// nanti diganti hasil dari server (NLU + pencarian resep)
List<Resep> cariResepContoh(String perintah) {
  final kata = perintah
      .toLowerCase()
      .replaceAll(RegExp(r'[^a-z ]'), ' ')
      .split(' ')
      .where((k) => k.length >= 4 && k != 'cari' && k != 'resep')
      .toList();
  final hasil = resepContoh
      .where((r) => kata.any((k) => r.judul.toLowerCase().contains(k)))
      .toList();
  return (hasil.isEmpty ? resepContoh : hasil).take(3).toList();
}

// ambil lama waktu dari teks langkah, contoh "aduk selama 2 menit" -> 120 detik
int? durasiLangkah(String langkah) {
  final m = RegExp(r'(\d+)\s*(menit|detik)').firstMatch(langkah.toLowerCase());
  if (m == null) return null;
  final angka = int.parse(m.group(1)!);
  return m.group(2) == 'menit' ? angka * 60 : angka;
}
