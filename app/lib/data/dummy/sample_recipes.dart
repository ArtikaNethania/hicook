// data resep sementara buat tampilan, nanti diganti data dari server
class Resep {
  const Resep({
    required this.judul,
    required this.foto,
    required this.menit,
    required this.tingkat,
    this.rating = 4.9,
    this.ulasan = 128,
    this.porsi = 2,
    this.kategori = '',
    this.fotoBesar,
    this.bahan = const [],
    this.langkah = const [],
    this.tips = const [],
  });

  final String judul;
  final String foto;
  final int menit;
  final String tingkat;
  final double rating;
  final int ulasan;
  final int porsi;
  final String kategori; // nasi, ayam, sayur (buat filter di Discovery)
  final String? fotoBesar; // foto lebar buat Detail resep, kalau ada
  final List<String> bahan;
  final List<String> langkah;
  final List<String> tips; // keterangan kecil per langkah (boleh kosong)

  String? tipLangkah(int i) => i < tips.length ? tips[i] : null;

  String get meta => '$menit menit · $tingkat';
  String get ratingText => '★ ${rating.toString().replaceAll('.', ',')}';
}

const resepContoh = [
  Resep(
    judul: 'Nasi Goreng Spesial',
    foto: 'assets/images/nasi_goreng.jpg',
    fotoBesar: 'assets/images/nasi_goreng_detail.jpg',
    menit: 20,
    tingkat: 'Mudah',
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
