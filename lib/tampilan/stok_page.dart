import 'package:material_ui/material_ui.dart';

import '../data/preferensi.dart';
import '../data/stok_repository.dart';
import '../model/stok.dart';

class StokPage extends StatefulWidget {
  const StokPage({super.key});

  @override
  State<StokPage> createState() => _StokPageState();
}

class _StokPageState extends State<StokPage> {
  final _repo = StokRepository.instance;
  final _pref = Preferensi();
  final _pencarian = TextEditingController();

  List<Stok> _daftar = [];
  String _gudang = 'GD-BDG';
  bool _memuat = true;

  @override
  void initState() {
    super.initState();
    _muat();
  }

  @override
  void dispose() {
    _pencarian.dispose();
    super.dispose();
  }

  Future<void> _muat() async {
    setState(() => _memuat = true);
    _gudang = await _pref.ambilGudangTerakhir();
    final data = await _repo.ambilSemua(
      kodeGudang: _gudang,
      kataKunci: _pencarian.text,
    );
    if (!mounted) return;
    setState(() {
      _daftar = data;
      _memuat = false;
    });
  }

  Future<void> _tambahStok() async {
    final kode = TextEditingController();
    final nama = TextEditingController();
    final jumlah = TextEditingController();
    var gudangDipilih = _gudang;
    final formKey = GlobalKey<FormState>();

    final berhasil = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Tambah Stok'),
          content: SingleChildScrollView(
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    controller: kode,
                    decoration: const InputDecoration(
                      labelText: 'Kode barang',
                      hintText: 'Contoh: BRG-001',
                    ),
                    validator: (nilai) {
                      if (nilai == null || nilai.trim().isEmpty) {
                        return 'Kode barang wajib diisi';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: nama,
                    decoration: const InputDecoration(labelText: 'Nama barang'),
                    validator: (nilai) {
                      if (nilai == null || nilai.trim().isEmpty) {
                        return 'Nama barang wajib diisi';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: gudangDipilih,
                    decoration: const InputDecoration(labelText: 'Gudang'),
                    items: const [
                      DropdownMenuItem(value: 'GD-BDG', child: Text('GD-BDG')),
                      DropdownMenuItem(value: 'GD-JKT', child: Text('GD-JKT')),
                      DropdownMenuItem(value: 'GD-SBY', child: Text('GD-SBY')),
                    ],
                    onChanged: (nilai) {
                      if (nilai != null) {
                        setDialogState(() => gudangDipilih = nilai);
                      }
                    },
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: jumlah,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Jumlah'),
                    validator: (nilai) {
                      if (nilai == null || nilai.trim().isEmpty) {
                        return 'Jumlah wajib diisi';
                      }
                      final angka = int.tryParse(nilai);
                      if (angka == null || angka < 0) {
                        return 'Jumlah harus berupa angka tidak negatif';
                      }
                      return null;
                    },
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: () {
                if (formKey.currentState?.validate() == true) {
                  Navigator.pop(dialogContext, true);
                }
              },
              child: const Text('Simpan'),
            ),
          ],
        ),
      ),
    );

    if (berhasil == true) {
      await _pref.simpanGudangTerakhir(gudangDipilih);
      await _repo.simpan(
        Stok(
          kodeBarang: kode.text.trim(),
          namaBarang: nama.text.trim(),
          kodeGudang: gudangDipilih,
          jumlah: int.parse(jumlah.text),
          diperbaruiPada: DateTime.now(),
        ),
      );
      await _muat();
    }
    kode.dispose();
    nama.dispose();
    jumlah.dispose();
  }

  Future<void> _ubahJumlah(Stok stok, int delta) async {
    final baru = stok.jumlah + delta;
    if (baru < 0) return;
    await _repo.perbarui(stok.salinDengan(jumlah: baru));
    await _muat();
  }

  Future<void> _hapus(Stok stok) async {
    final ya = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Hapus data stok'),
        content: Text('Hapus ${stok.namaBarang} dari gudang $_gudang?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (ya == true && stok.id != null) {
      await _repo.hapus(stok.id!);
      await _muat();
    }
  }

  @override
  Widget build(BuildContext context) {
    final total = _daftar.fold<int>(0, (a, s) => a + s.jumlah);

    return Scaffold(
      appBar: AppBar(title: Text('Stok Gudang $_gudang')),
      body: _memuat
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
                  child: TextField(
                    controller: _pencarian,
                    decoration: InputDecoration(
                      labelText: 'Cari nama barang',
                      prefixIcon: const Icon(Icons.search),
                      suffixIcon: _pencarian.text.isEmpty
                          ? null
                          : IconButton(
                              icon: const Icon(Icons.clear),
                              onPressed: () {
                                _pencarian.clear();
                                _muat();
                              },
                            ),
                    ),
                    onChanged: (_) => _muat(),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: Text(
                    'Total stok: $total unit dari ${_daftar.length} jenis barang',
                  ),
                ),
                Expanded(
                  child: _daftar.isEmpty
                      ? const Center(child: Text('Belum ada data stok'))
                      : ListView.builder(
                          itemCount: _daftar.length,
                          itemBuilder: (context, i) {
                            final s = _daftar[i];
                            return ListTile(
                              title: Text(s.namaBarang),
                              subtitle: Text(
                                '${s.kodeBarang} - ${s.jumlah} unit',
                              ),
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  IconButton(
                                    icon: const Icon(
                                      Icons.remove_circle_outline,
                                    ),
                                    onPressed: () => _ubahJumlah(s, -1),
                                  ),
                                  IconButton(
                                    icon: const Icon(Icons.add_circle_outline),
                                    onPressed: () => _ubahJumlah(s, 1),
                                  ),
                                  IconButton(
                                    icon: const Icon(Icons.delete_outline),
                                    onPressed: () => _hapus(s),
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                ),
              ],
            ),
      floatingActionButton: FloatingActionButton(
        onPressed: _tambahStok,
        tooltip: 'Tambah stok',
        child: const Icon(Icons.add),
      ),
    );
  }
}
