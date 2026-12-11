// Data dummy layar 11 Komunitas.
// Komunitas belum punya endpoint di server, jadi isinya tetap dari sini.
// 'komentar' = jumlah total, 'daftar_komentar' = contoh yang tampil di panel komentar.
const dummyKomunitas = <Map<String, dynamic>>[
  {
    'id': 'K01',
    'nama': 'Ayu Putri',
    'inisial': 'AP',
    'peran': 'Juru masak rumahan',
    'menit_lalu': 12,
    'teks': 'Nasi goreng pertama bareng HiCook! Nggak panik lagi walau tangan lagi sibuk 🍳',
    'resep': 'Nasi Goreng Spesial',
    'foto': 'assets/images/komunitas_1.jpg',
    'suka': 128,
    'komentar': 12,
    'komentar_teratas': {'nama': 'Dina', 'teks': 'Wah, telurnya cantik! Jadi mau coba juga 😍'},
    'daftar_komentar': [
      {'nama': 'Dina', 'teks': 'Wah, telurnya cantik! Jadi mau coba juga 😍'},
      {'nama': 'Rizky', 'teks': 'Pakai nasi semalam ya kak? Biar nggak lembek.'},
      {'nama': 'Ayu Putri', 'teks': 'Iya, nasi dingin dari kulkas paling pas!'},
    ],
    'diikuti': true,
  },
  {
    'id': 'K02',
    'nama': 'Budi Santoso',
    'inisial': 'BS',
    'peran': 'Juru masak rumahan',
    'menit_lalu': 35,
    'teks': 'Menu favorit si kecil: ayam kecap manis. Piring langsung bersih!',
    'resep': 'Ayam Kecap Rumahan',
    'foto': 'assets/images/komunitas_2.jpg',
    'suka': 86,
    'komentar': 5,
    'komentar_teratas': {'nama': 'Rina', 'teks': 'Wajib coba buat bekal besok!'},
    'daftar_komentar': [
      {'nama': 'Rina', 'teks': 'Wajib coba buat bekal besok!'},
      {'nama': 'Tono', 'teks': 'Kecapnya merek apa, Pak?'},
    ],
    'diikuti': false,
  },
  {
    'id': 'K03',
    'nama': 'Sari Wulan',
    'inisial': 'SW',
    'peran': 'Pecinta sayur',
    'menit_lalu': 90,
    'teks': 'Capcay buat makan malam. Sayurnya masih renyah, pas banget.',
    'resep': 'Capcay Sayur Segar',
    'foto': 'assets/images/capcay.jpg',
    'suka': 54,
    'komentar': 3,
    'komentar_teratas': null,
    'daftar_komentar': [
      {'nama': 'Maya', 'teks': 'Warnanya segar banget!'},
    ],
    'diikuti': true,
  },
];
