import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../data/preferensi.dart';
import '../data/stok_repository.dart';

class PindaiPage extends StatefulWidget {
  const PindaiPage({super.key});

  @override
  State<PindaiPage> createState() => _PindaiPageState();
}

class _PindaiPageState extends State<PindaiPage> {
  final MobileScannerController _kontrol = MobileScannerController(
    detectionSpeed: DetectionSpeed.noDuplicates,
  );
  final List<String> _hasilPindai = [];
  final Set<String> _sedangDiproses = {};
  DateTime _terakhir = DateTime.fromMillisecondsSinceEpoch(0);
  String? _kodeGudang;

  @override
  void initState() {
    super.initState();
    _muatGudangAktif();
  }

  Future<void> _muatGudangAktif() async {
    final kodeGudang = await Preferensi().ambilGudangTerakhir();
    if (!mounted) return;
    setState(() => _kodeGudang = kodeGudang);
  }

  @override
  void dispose() {
    _kontrol.dispose();
    super.dispose();
  }

  void _onDeteksi(BarcodeCapture capture) {
    final sekarang = DateTime.now();
    if (sekarang.difference(_terakhir) < const Duration(milliseconds: 800)) {
      return;
    }
    _terakhir = sekarang;

    for (final barcode in capture.barcodes) {
      final nilai = barcode.rawValue?.trim();
      if (nilai == null ||
          nilai.isEmpty ||
          _hasilPindai.contains(nilai) ||
          !_sedangDiproses.add(nilai)) {
        continue;
      }
      unawaited(_catatKode(nilai));
    }
  }

  Future<void> _catatKode(String nilai) async {
    try {
      final bagian = nilai.split(';');
      final kodeBarang = bagian.first.trim();
      final namaBarang = bagian.length > 1 && bagian[1].trim().isNotEmpty
          ? bagian[1].trim()
          : kodeBarang;
      final kodeGudang = _kodeGudang;
      if (kodeGudang == null) {
        throw StateError('Gudang aktif belum berhasil dimuat.');
      }

      await StokRepository.instance.tambahSatu(
        kodeBarang: kodeBarang,
        namaBarang: namaBarang,
        kodeGudang: kodeGudang,
      );
      if (!mounted) return;
      setState(() => _hasilPindai.insert(0, nilai));
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Stok $kodeBarang di $kodeGudang bertambah 1 unit'),
        ),
      );
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal mencatat kode barang: $error')),
        );
      }
    } finally {
      _sedangDiproses.remove(nilai);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Pindai Kode Barang'),
        actions: [
          IconButton(
            tooltip: 'Nyalakan atau matikan lampu',
            icon: const Icon(Icons.flash_on),
            onPressed: () => _kontrol.toggleTorch(),
          ),
          IconButton(
            tooltip: 'Ganti kamera',
            icon: const Icon(Icons.cameraswitch),
            onPressed: () => _kontrol.switchCamera(),
          ),
        ],
      ),
      body: Column(
        children: [
          SizedBox(
            height: 280,
            child: MobileScanner(
              controller: _kontrol,
              onDetect: _onDeteksi,
              errorBuilder: (context, error) => Center(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(
                    'Kamera tidak dapat diakses. Periksa izin kamera browser '
                    'atau perangkat, lalu coba lagi.\n(${error.errorCode})',
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
            ),
          ),
          const Divider(height: 1),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Text(
              'Gudang aktif: ${_kodeGudang ?? 'Memuat...'}\n'
              'Barang terpindai: ${_hasilPindai.length}',
              textAlign: TextAlign.center,
            ),
          ),
          Expanded(
            child: _hasilPindai.isEmpty
                ? const Center(
                    child: Text('Arahkan kamera ke kode QR atau kode batang'),
                  )
                : ListView.builder(
                    itemCount: _hasilPindai.length,
                    itemBuilder: (context, i) => ListTile(
                      leading: const Icon(Icons.qr_code_2),
                      title: Text(_hasilPindai[i]),
                      subtitle: Text(
                        'Urutan bongkar muat ke-${_hasilPindai.length - i}',
                      ),
                    ),
                  ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.pop(context, _hasilPindai),
        icon: const Icon(Icons.check),
        label: const Text('Selesai'),
      ),
    );
  }
}
