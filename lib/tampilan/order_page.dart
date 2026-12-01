import 'package:material_ui/material_ui.dart';

import '../data/order_api.dart';
import '../data/order_repository.dart';
import '../model/order.dart';

class OrderPage extends StatefulWidget {
  const OrderPage({super.key});

  @override
  State<OrderPage> createState() => _OrderPageState();
}

class _OrderPageState extends State<OrderPage> {
  final _api = OrderApi();
  final _cache = OrderRepository.instance;
  late Future<List<Order>> _future;
  String _kataKunci = '';
  String? _peringatan;

  @override
  void initState() {
    super.initState();
    _future = _ambilDenganCadangan();
  }

  @override
  void dispose() {
    _api.tutup();
    super.dispose();
  }

  Future<List<Order>> _ambilDenganCadangan() async {
    try {
      final daring = await _api.ambilDaftar();
      await _cache.simpanSemua(daring);
      if (mounted) setState(() => _peringatan = null);
      return daring;
    } on GagalApi catch (e) {
      final lokal = await _cache.ambilSemua();
      if (lokal.isEmpty) rethrow;
      if (mounted) {
        setState(() => _peringatan = 'Menampilkan data tersimpan. $e');
      }
      return lokal;
    }
  }

  Future<void> _muatUlang() async {
    setState(() {
      _peringatan = null;
      _future = _ambilDenganCadangan();
    });
  }

  Future<void> _kirimContoh() async {
    try {
      final hasil = await _api.kirimOrder(
        const Order(
          idPelanggan: 7,
          judul: 'Order pengiriman Bandung - Surabaya',
          keterangan: '3 koli, berat total 42 kg, layanan reguler',
        ),
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Order terkirim dengan id ${hasil.id}')),
      );
    } on GagalApi catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal: $e')),
      );
    }
  }

  Future<void> _perbaruiContoh(Order order) async {
    try {
      final hasil = await _api.perbaruiOrder(
        order.id ?? 1,
        Order(
          idPelanggan: order.idPelanggan,
          judul: '${order.judul} (diperbarui)',
          keterangan: order.keterangan,
        ),
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Order ${hasil.id} berhasil diperbarui')),
      );
      await _muatUlang();
    } on GagalApi catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal: $e')),
      );
    }
  }

  Future<void> _hapusOrder(Order order) async {
    final id = order.id;
    if (id == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Order ini tidak memiliki id')),
      );
      return;
    }
    try {
      await _api.hapusOrder(id);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Order $id berhasil dihapus')),
      );
      await _muatUlang();
    } on GagalApi catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Order dari Layanan Web'),
        actions: [
          IconButton(
            tooltip: 'Muat ulang',
            icon: const Icon(Icons.refresh),
            onPressed: _muatUlang,
          ),
        ],
      ),
      body: Column(
        children: [
          if (_peringatan != null)
            MaterialBanner(
              content: Text(_peringatan!),
              actions: [
                TextButton(
                  onPressed: _muatUlang,
                  child: const Text('COBA LAGI'),
                ),
              ],
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: TextField(
              decoration: const InputDecoration(
                hintText: 'Cari berdasarkan judul',
                prefixIcon: Icon(Icons.search),
                border: OutlineInputBorder(),
              ),
              onChanged: (nilai) =>
                  setState(() => _kataKunci = nilai.trim().toLowerCase()),
            ),
          ),
          Expanded(
            child: FutureBuilder<List<Order>>(
              future: _future,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (snapshot.hasError) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(
                            Icons.cloud_off,
                            size: 56,
                            color: Colors.grey,
                          ),
                          const SizedBox(height: 12),
                          Text(
                            '${snapshot.error}',
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 12),
                          FilledButton.icon(
                            onPressed: _muatUlang,
                            icon: const Icon(Icons.refresh),
                            label: const Text('Coba Lagi'),
                          ),
                        ],
                      ),
                    ),
                  );
                }

                final data = snapshot.data ?? [];
                final hasil = _kataKunci.isEmpty
                    ? data
                    : data
                        .where(
                          (order) =>
                              order.judul.toLowerCase().contains(_kataKunci),
                        )
                        .toList();

                if (data.isEmpty) {
                  return const Center(
                    child: Text('Belum ada order yang tercatat'),
                  );
                }
                if (hasil.isEmpty) {
                  return const Center(
                    child: Text('Tidak ada order yang cocok'),
                  );
                }

                return RefreshIndicator(
                  onRefresh: _muatUlang,
                  child: ListView.separated(
                    itemCount: hasil.length,
                    separatorBuilder: (_, __) => const Divider(height: 1),
                    itemBuilder: (context, i) {
                      final order = hasil[i];
                      return ListTile(
                        leading: CircleAvatar(
                          child: Text('${order.id ?? '-'}'),
                        ),
                        title: Text(
                          order.judul,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        subtitle: Text(
                          order.keterangan,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        trailing: PopupMenuButton<String>(
                          onSelected: (aksi) {
                            if (aksi == 'ubah') {
                              _perbaruiContoh(order);
                            } else if (aksi == 'hapus') {
                              _hapusOrder(order);
                            }
                          },
                          itemBuilder: (_) => const [
                            PopupMenuItem(
                              value: 'ubah',
                              child: Text('Perbarui'),
                            ),
                            PopupMenuItem(
                              value: 'hapus',
                              child: Text('Hapus'),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                );
              },
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _kirimContoh,
        icon: const Icon(Icons.cloud_upload),
        label: const Text('Kirim Order'),
      ),
    );
  }
}
