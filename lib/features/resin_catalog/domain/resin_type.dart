class ResinType {
  const ResinType({
    required this.code,
    required this.abbreviation,
    required this.materialName,
    required this.nameInIndonesian,
    required this.description,
    required this.commonExamples,
    required this.recyclingNote,
  });

  final int code;
  final String abbreviation;
  final String materialName;
  final String nameInIndonesian;
  final String description;
  final List<String> commonExamples;
  final String recyclingNote;
}

const resinCatalog = <ResinType>[
  ResinType(
    code: 1,
    abbreviation: 'PET/PETE',
    materialName: 'Polyethylene Terephthalate',
    nameInIndonesian: 'Polietilena tereftalat',
    description: 'Plastik ringan dan jernih yang umum dipakai untuk kemasan minuman dan makanan.',
    commonExamples: [
      'Botol air minum',
      'Botol minuman ringan',
      'Wadah makanan',
    ],
    recyclingNote: 'Penerimaan bergantung pada kebersihan material dan fasilitas daur ulang setempat.',
  ),
  ResinType(
    code: 2,
    abbreviation: 'HDPE',
    materialName: 'High-Density Polyethylene',
    nameInIndonesian: 'Polietilena densitas tinggi',
    description:
        'Plastik kokoh yang tahan terhadap banyak bahan kimia rumah tangga.',
    commonExamples: ['Botol detergen', 'Botol sampo', 'Jeriken'],
    recyclingNote: 'Periksa panduan pemilahan dan penerimaan di wilayahmu.',
  ),
  ResinType(
    code: 3,
    abbreviation: 'PVC/V',
    materialName: 'Polyvinyl Chloride',
    nameInIndonesian: 'Polivinil klorida',
    description:
        'Material serbaguna yang digunakan pada produk kaku maupun lentur.',
    commonExamples: ['Pipa', 'Kabel', 'Beberapa kemasan'],
    recyclingNote: 'Tidak semua fasilitas menerima PVC; ikuti panduan lokal.',
  ),
  ResinType(
    code: 4,
    abbreviation: 'LDPE',
    materialName: 'Low-Density Polyethylene',
    nameInIndonesian: 'Polietilena densitas rendah',
    description:
        'Plastik lentur yang sering ditemukan sebagai film atau kantong.',
    commonExamples: ['Kantong belanja', 'Plastik pembungkus', 'Kantong roti'],
    recyclingNote: 'Film plastik sering memerlukan titik pengumpulan khusus.',
  ),
  ResinType(
    code: 5,
    abbreviation: 'PP',
    materialName: 'Polypropylene',
    nameInIndonesian: 'Polipropilena',
    description: 'Plastik ringan yang cukup tahan panas dan banyak digunakan untuk wadah.',
    commonExamples: ['Wadah makanan', 'Tutup botol', 'Gelas yoghurt'],
    recyclingNote: 'Penerimaan berbeda antar fasilitas dan wilayah.',
  ),
  ResinType(
    code: 6,
    abbreviation: 'PS',
    materialName: 'Polystyrene',
    nameInIndonesian: 'Polistirena',
    description: 'Material yang dapat berbentuk kaku atau busa ringan.',
    commonExamples: [
      'Wadah busa',
      'Alat makan sekali pakai',
      'Pelindung kemasan',
    ],
    recyclingNote:
        'Busa PS mungkin tidak diterima melalui program daur ulang biasa.',
  ),
  ResinType(
    code: 7,
    abbreviation: 'OTHER',
    materialName: 'Other / mixed resins',
    nameInIndonesian: 'Plastik lainnya atau campuran',
    description: 'Kategori untuk resin lain atau bahan campuran yang tidak termasuk kode 1–6.',
    commonExamples: [
      'Kemasan multilapis',
      'Polikarbonat',
      'Bioplastik tertentu',
    ],
    recyclingNote: 'Identifikasi kode 7 tidak menjelaskan komposisi spesifik; periksa panduan lokal.',
  ),
];
