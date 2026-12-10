// data resep sementara buat tampilan, nanti diganti data dari server
class Resep {
  const Resep({
    required this.judul,
    required this.foto,
    required this.menit,
    required this.tingkat,
    this.rating = 4.9,
    this.porsi = 2,
  });

  final String judul;
  final String foto;
  final int menit;
  final String tingkat;
  final double rating;
  final int porsi;

  String get meta => '$menit menit · $tingkat';
  String get ratingText => '★ ${rating.toString().replaceAll('.', ',')}';
}

const resepContoh = [
  Resep(
    judul: 'Nasi Goreng Spesial',
    foto: 'assets/images/nasi_goreng.jpg',
    menit: 20,
    tingkat: 'Mudah',
  ),
  Resep(
    judul: 'Ayam Kecap Rumahan',
    foto: 'assets/images/ayam_kecap.jpg',
    menit: 30,
    tingkat: 'Mudah',
    porsi: 3,
  ),
  Resep(
    judul: 'Soto Ayam Bening',
    foto: 'assets/images/soto_ayam.jpg',
    menit: 30,
    tingkat: 'Mudah',
  ),
  Resep(
    judul: 'Capcay Sayur Segar',
    foto: 'assets/images/capcay.jpg',
    menit: 15,
    tingkat: 'Mudah',
  ),
  Resep(
    judul: 'Nasi Goreng Kampung',
    foto: 'assets/images/nasi_goreng_2.jpg',
    menit: 15,
    tingkat: 'Mudah',
  ),
  Resep(
    judul: 'Nasi Goreng Sayur',
    foto: 'assets/images/nasi_goreng_3.jpg',
    menit: 20,
    tingkat: 'Mudah',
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
