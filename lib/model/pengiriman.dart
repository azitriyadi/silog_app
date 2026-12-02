import 'dart:typed_data';

import 'barang.dart';
import 'gudang.dart';
import 'pelanggan.dart';

class Pengiriman {
  final String resi;
  final Gudang asal;
  final String kotaTujuan;
  final Barang barang;
  final int jumlah;
  final Pelanggan? pelanggan;
  final DateTime tanggalKirim;
  String _status;
  double? latitudePenerimaan;
  double? longitudePenerimaan;
  double? ketelitianLokasiMeter;
  Uint8List? fotoBukti;

  static const List<String> _urutanStatus = [
    'Draft',
    'Menunggu Pickup',
    'Dalam Perjalanan',
    'Tiba di Kota Tujuan',
    'Diterima',
  ];

  Pengiriman({
    required this.resi,
    required this.asal,
    required this.kotaTujuan,
    required this.barang,
    required this.jumlah,
    this.pelanggan,
    DateTime? tanggalKirim,
    String status = 'Draft',
  })  : tanggalKirim = tanggalKirim ?? DateTime.now(),
        _status = status;

  /// Konstruktor bernama untuk membuat pengiriman baru dengan status awal 'Draft'.
  Pengiriman.baru({
    required this.resi,
    required this.asal,
    required this.kotaTujuan,
    required this.barang,
    required this.jumlah,
    this.pelanggan,
    DateTime? tanggalKirim,
  })  : tanggalKirim = tanggalKirim ?? DateTime.now(),
        _status = 'Draft';

  String get status => _status;

  String? get statusBerikutnya {
    final indeks = _urutanStatus.indexOf(_status);
    if (indeks < 0 || indeks == _urutanStatus.length - 1) return null;
    return _urutanStatus[indeks + 1];
  }

  double get nilaiBarang => barang.nilaiTotal(jumlah);

  void catatLokasiPenerimaan({
    required double latitude,
    required double longitude,
    required double ketelitianMeter,
  }) {
    if (_status != 'Diterima') {
      throw StateError('Lokasi penerimaan hanya dapat dicatat saat diterima');
    }
    if (latitude < -90 || latitude > 90) {
      throw ArgumentError.value(latitude, 'latitude', 'Di luar rentang');
    }
    if (longitude < -180 || longitude > 180) {
      throw ArgumentError.value(longitude, 'longitude', 'Di luar rentang');
    }
    if (ketelitianMeter < 0) {
      throw ArgumentError.value(
        ketelitianMeter,
        'ketelitianMeter',
        'Tidak boleh negatif',
      );
    }

    latitudePenerimaan = latitude;
    longitudePenerimaan = longitude;
    ketelitianLokasiMeter = ketelitianMeter;
  }

  void catatFotoBukti(Uint8List bytes) {
    if (bytes.isEmpty) {
      throw ArgumentError('Foto bukti tidak boleh kosong');
    }
    fotoBukti = bytes;
  }

  void ubahStatus(String statusBaru) {
    final indeksSekarang = _urutanStatus.indexOf(_status);
    final indeksBaru = _urutanStatus.indexOf(statusBaru);

    if (indeksBaru == -1) {
      throw ArgumentError('Status "$statusBaru" tidak dikenali');
    }

    if (indeksBaru <= indeksSekarang) {
      throw StateError(
        'Tidak dapat mengubah status dari "$_status" ke "$statusBaru"',
      );
    }

    _status = statusBaru;
  }

  @override
  String toString() {
    final penerima = pelanggan != null ? ' -> ${pelanggan!.nama}' : '';
    return '$resi [$_status] ${asal.kota} ke $kotaTujuan | ${barang.nama} ($jumlah)$penerima';
  }
}
