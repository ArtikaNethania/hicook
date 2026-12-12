// Data dummy resep tersimpan. Bentuknya mengikuti hasil GET /favorit (disederhanakan).
// Nanti diganti pemanggilan HiCookService tanpa mengubah tampilan.
//
// 'foto' berisi alamat aset di assets/images/. Kalau null, tampil ikon topi koki sebagai pengganti.
const List<Map<String, dynamic>> dummyFavorit = [
  {
    'id': 'R01234',
    'judul': 'Nasi Goreng Spesial',
    'waktu': '20 menit',
    'porsi': 2,
    'rating': 4.9,
    'tingkat': 'Mudah',
    'foto': 'assets/images/nasi_goreng.jpg',
    'favorit': true,
  },
  {
    'id': 'R02345',
    'judul': 'Ayam Kecap Rumahan',
    'waktu': '30 menit',
    'porsi': 3,
    'rating': 4.9,
    'tingkat': 'Mudah',
    'foto': 'assets/images/ayam_kecap.jpg',
    'favorit': true,
  },
  {
    'id': 'R03456',
    'judul': 'Capcay Sayur Segar',
    'waktu': '15 menit',
    'porsi': 2,
    'rating': 4.9,
    'tingkat': 'Mudah',
    'foto': 'assets/images/capcay.jpg',
    'favorit': false,
  },
];
