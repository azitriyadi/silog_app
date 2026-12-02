import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../data/layanan_lokasi.dart';
import '../model/pengiriman.dart';

class DetailPengirimanPage extends StatefulWidget {
  final Pengiriman pengiriman;

  const DetailPengirimanPage({super.key, required this.pengiriman});

  @override
  State<DetailPengirimanPage> createState() => _DetailPengirimanPageState();
}

class _DetailPengirimanPageState extends State<DetailPengirimanPage> {
  final _layananLokasi = LayananLokasi();
  final _pemilihGambar = ImagePicker();
  bool _memprosesStatus = false;
  bool _memprosesFoto = false;

  Future<void> _ubahStatusBerikutnya() async {
    final statusBerikutnya = widget.pengiriman.statusBerikutnya;
    if (statusBerikutnya == null) return;

    setState(() => _memprosesStatus = true);
    try {
      Position? posisi;
      if (statusBerikutnya == 'Diterima') {
        posisi = await _layananLokasi.posisiSekarang();
      }

      widget.pengiriman.ubahStatus(statusBerikutnya);
      if (posisi != null) {
        widget.pengiriman.catatLokasiPenerimaan(
          latitude: posisi.latitude,
          longitude: posisi.longitude,
          ketelitianMeter: posisi.accuracy,
        );
      }
      if (mounted) setState(() {});
    } on LokasiDitolak catch (error) {
      _tampilkanPesan(error.pesan);
    } catch (error) {
      _tampilkanPesan('Status tidak dapat diperbarui: $error');
    } finally {
      if (mounted) setState(() => _memprosesStatus = false);
    }
  }

  Future<void> _ambilFotoBukti() async {
    setState(() => _memprosesFoto = true);
    try {
      final foto = await _pemilihGambar.pickImage(
        source: ImageSource.camera,
        imageQuality: 80,
      );
      if (foto == null) return;
      final bytes = await foto.readAsBytes();
      widget.pengiriman.catatFotoBukti(bytes);
      if (mounted) setState(() {});
    } on PlatformException catch (error) {
      _tampilkanPesan(
        'Kamera tidak dapat digunakan. Periksa izin kamera perangkat '
        'atau browser. (${error.message ?? error.code})',
      );
    } catch (error) {
      _tampilkanPesan('Gagal mengambil foto bukti: $error');
    } finally {
      if (mounted) setState(() => _memprosesFoto = false);
    }
  }

  void _tampilkanPesan(String pesan) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(pesan)),
    );
  }

  Widget _baris(String label, String nilai) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 130,
            child: Text(label, style: const TextStyle(color: Colors.grey)),
          ),
          const Text(': '),
          Expanded(child: Text(nilai)),
        ],
      ),
    );
  }

  // Tugas Praktikum E.3: Konfirmasi penghapusan data melalui AlertDialog
  Future<void> _konfirmasiHapus(BuildContext context) async {
    final setuju = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Konfirmasi Hapus'),
        content: Text(
          'Apakah Anda yakin ingin menghapus data pengiriman '
          '${widget.pengiriman.resi}?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(ctx).colorScheme.error,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (setuju == true && context.mounted) {
      Navigator.pop(context, 'hapus');
    }
  }

  @override
  Widget build(BuildContext context) {
    final pengiriman = widget.pengiriman;
    final tgl = pengiriman.tanggalKirim;

    return Scaffold(
      appBar: AppBar(
        title: Text(pengiriman.resi),
        actions: [
          IconButton(
            icon: const Icon(Icons.delete_outline),
            color: Colors.red,
            tooltip: 'Hapus pengiriman',
            onPressed: () => _konfirmasiHapus(context),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Informasi Pengiriman',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const Divider(height: 24),
            _baris('Nomor Resi', pengiriman.resi),
            _baris('Status', pengiriman.status),
            if (pengiriman.latitudePenerimaan != null &&
                pengiriman.longitudePenerimaan != null) ...[
              _baris(
                'Koordinat diterima',
                '${pengiriman.latitudePenerimaan!.toStringAsFixed(6)}, '
                    '${pengiriman.longitudePenerimaan!.toStringAsFixed(6)}',
              ),
              _baris(
                'Ketelitian lokasi',
                '${pengiriman.ketelitianLokasiMeter?.toStringAsFixed(0) ?? '-'} meter',
              ),
            ],
            _baris('Gudang Asal', pengiriman.asal.nama),
            _baris('Kota Tujuan', pengiriman.kotaTujuan),
            _baris(
              'Tanggal Kirim',
              '${tgl.day}/${tgl.month}/${tgl.year}',
            ),
            const SizedBox(height: 16),
            Text(
              'Rincian Barang',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const Divider(height: 24),
            _baris('Kode Barang', pengiriman.barang.kode),
            _baris('Nama Barang', pengiriman.barang.nama),
            _baris(
              'Berat Barang',
              '${pengiriman.barang.beratKg.toStringAsFixed(1)} kg',
            ),
            _baris(
                'Jumlah', '${pengiriman.jumlah} ${pengiriman.barang.satuan}'),
            _baris(
              'Nilai Barang',
              'Rp${pengiriman.nilaiBarang.toStringAsFixed(0)}',
            ),
            if (pengiriman.statusBerikutnya != null) ...[
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: _memprosesStatus ? null : _ubahStatusBerikutnya,
                  icon: _memprosesStatus
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.local_shipping_outlined),
                  label: Text(
                    'Ubah status ke ${pengiriman.statusBerikutnya}',
                  ),
                ),
              ),
              if (pengiriman.statusBerikutnya == 'Diterima')
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    'Izin lokasi diperlukan untuk mencatat titik serah terima.',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
            ],
            const SizedBox(height: 16),
            Text(
              'Foto Bukti Serah Terima',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const Divider(height: 24),
            if (pengiriman.fotoBukti != null)
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.memory(
                  pengiriman.fotoBukti!,
                  height: 220,
                  width: double.infinity,
                  fit: BoxFit.cover,
                ),
              )
            else
              const Text('Belum ada foto bukti serah terima.'),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: _memprosesFoto ? null : _ambilFotoBukti,
                icon: _memprosesFoto
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.camera_alt_outlined),
                label: Text(
                  pengiriman.fotoBukti == null
                      ? 'Ambil Foto Bukti'
                      : 'Ambil Ulang Foto Bukti',
                ),
              ),
            ),
            if (kIsWeb)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  'Browser akan meminta izin kamera untuk mengambil foto.',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: () => Navigator.pop(context),
                icon: const Icon(Icons.arrow_back),
                label: const Text('Kembali ke Daftar'),
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.red,
                  side: const BorderSide(color: Colors.red),
                ),
                onPressed: () => _konfirmasiHapus(context),
                icon: const Icon(Icons.delete),
                label: const Text('Hapus Pengiriman'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
