import 'package:material_ui/material_ui.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';

import '../data/layanan_lokasi.dart';
import '../model/pengiriman.dart';

class PetaArmadaPage extends StatefulWidget {
  const PetaArmadaPage({super.key, this.pengiriman = const []});

  final List<Pengiriman> pengiriman;

  @override
  State<PetaArmadaPage> createState() => _PetaArmadaPageState();
}

class _PetaArmadaPageState extends State<PetaArmadaPage> {
  final _layanan = LayananLokasi();
  final _peta = MapController();

  static const _gudang = LatLng(-6.8842, 107.5731);

  LatLng? _posisiSaya;
  String? _pesanError;
  double? _ketelitian;
  bool _memuatLokasi = false;

  List<Pengiriman> get _pengirimanDenganLokasi => widget.pengiriman
      .where(
        (item) =>
            item.latitudePenerimaan != null && item.longitudePenerimaan != null,
      )
      .toList();

  Future<void> _bacaPosisi() async {
    setState(() {
      _pesanError = null;
      _memuatLokasi = true;
    });
    try {
      final Position posisi = await _layanan.posisiSekarang();
      if (!mounted) return;
      final titik = LatLng(posisi.latitude, posisi.longitude);
      setState(() {
        _posisiSaya = titik;
        _ketelitian = posisi.accuracy;
      });
      _peta.move(titik, 14);
    } on LokasiDitolak catch (error) {
      if (mounted) setState(() => _pesanError = error.pesan);
    } catch (error) {
      if (mounted) setState(() => _pesanError = 'Gagal membaca lokasi: $error');
    } finally {
      if (mounted) setState(() => _memuatLokasi = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final pengirimanDenganLokasi = _pengirimanDenganLokasi;
    final jarak = _posisiSaya == null
        ? null
        : _layanan.jarakMeter(
            _gudang.latitude,
            _gudang.longitude,
            _posisiSaya!.latitude,
            _posisiSaya!.longitude,
          );

    return Scaffold(
      appBar: AppBar(title: const Text('Posisi Armada')),
      body: Column(
        children: [
          if (_pesanError != null)
            MaterialBanner(
              content: Text(_pesanError!),
              leading: const Icon(Icons.location_off),
              actions: [
                TextButton(
                  onPressed: () => setState(() => _pesanError = null),
                  child: const Text('Tutup'),
                ),
              ],
            ),
          Expanded(
            child: FlutterMap(
              mapController: _peta,
              options: const MapOptions(
                initialCenter: _gudang,
                initialZoom: 12,
              ),
              children: [
                TileLayer(
                  urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                  userAgentPackageName: 'id.ac.ulbi.silog',
                ),
                MarkerLayer(
                  markers: [
                    const Marker(
                      point: _gudang,
                      width: 44,
                      height: 44,
                      child: Icon(
                        Icons.warehouse,
                        size: 36,
                        color: Colors.brown,
                      ),
                    ),
                    if (_posisiSaya != null)
                      Marker(
                        point: _posisiSaya!,
                        width: 44,
                        height: 44,
                        child: const Icon(
                          Icons.local_shipping,
                          size: 36,
                          color: Colors.indigo,
                        ),
                      ),
                    for (final item in pengirimanDenganLokasi)
                      Marker(
                        point: LatLng(
                          item.latitudePenerimaan!,
                          item.longitudePenerimaan!,
                        ),
                        width: 48,
                        height: 48,
                        child: Tooltip(
                          message: 'Pengiriman ${item.resi}',
                          child: const Icon(
                            Icons.location_pin,
                            size: 40,
                            color: Colors.red,
                          ),
                        ),
                      ),
                  ],
                ),
                if (_posisiSaya != null)
                  PolylineLayer(
                    polylines: [
                      Polyline(
                        points: [_gudang, _posisiSaya!],
                        strokeWidth: 3,
                        color: Colors.indigo,
                      ),
                    ],
                  ),
                SimpleAttributionLayer.singleLink(
                  text: 'OpenStreetMap contributors',
                  onTap: () {},
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              children: [
                if (_posisiSaya != null) ...[
                  Text(
                    'Posisi saat ini: ${_posisiSaya!.latitude.toStringAsFixed(6)}, '
                    '${_posisiSaya!.longitude.toStringAsFixed(6)}',
                  ),
                  Text('Ketelitian: ${_ketelitian?.toStringAsFixed(0)} meter'),
                  Text(
                    'Jarak dari gudang: '
                    '${(jarak! / 1000).toStringAsFixed(2)} km',
                  ),
                ],
                Text(
                  'Titik serah terima: ${pengirimanDenganLokasi.length}',
                ),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: _memuatLokasi ? null : _bacaPosisi,
                    icon: _memuatLokasi
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.my_location),
                    label: const Text('Baca Posisi Saya'),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
