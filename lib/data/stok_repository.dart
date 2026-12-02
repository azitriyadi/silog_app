import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:path_provider/path_provider.dart';
import 'package:sembast/sembast_io.dart';
import 'package:sembast_web/sembast_web.dart';

import '../model/stok.dart';

class StokRepository {
  static final StokRepository instance = StokRepository._();
  StokRepository._();

  Database? _db;
  final _store = intMapStoreFactory.store('stok');

  Future<Database> get _database async {
    if (_db != null) return _db!;
    if (kIsWeb) {
      _db = await databaseFactoryWeb.openDatabase('silog.db');
    } else {
      final dir = await getApplicationDocumentsDirectory();
      _db = await databaseFactoryIo.openDatabase('${dir.path}/silog.db');
    }
    return _db!;
  }

  Future<int> simpan(Stok stok) async {
    final db = await _database;
    return _store.add(db, stok.toMap());
  }

  Future<void> tambahSatu({
    required String kodeBarang,
    required String namaBarang,
    required String kodeGudang,
  }) async {
    final kode = kodeBarang.trim();
    final nama = namaBarang.trim();
    if (kode.isEmpty || nama.isEmpty || kodeGudang.trim().isEmpty) {
      throw ArgumentError('Kode, nama barang, dan gudang wajib diisi');
    }

    final db = await _database;
    await db.transaction((txn) async {
      final stok = await _store.findFirst(
        txn,
        finder: Finder(
          filter: Filter.and([
            Filter.equals('kodeBarang', kode),
            Filter.equals('kodeGudang', kodeGudang),
          ]),
        ),
      );
      if (stok == null) {
        await _store.add(
          txn,
          Stok(
            kodeBarang: kode,
            namaBarang: nama,
            kodeGudang: kodeGudang,
            jumlah: 1,
            diperbaruiPada: DateTime.now(),
          ).toMap(),
        );
        return;
      }

      final nilai = Stok.fromMap(stok.key, stok.value);
      await _store.record(stok.key).update(
            txn,
            nilai.salinDengan(jumlah: nilai.jumlah + 1).toMap(),
          );
    });
  }

  Future<List<Stok>> ambilSemua({String? kodeGudang, String? kataKunci}) async {
    final db = await _database;
    final gudangFilter =
        kodeGudang == null ? null : Filter.equals('kodeGudang', kodeGudang);
    final pencarianFilter = kataKunci == null || kataKunci.trim().isEmpty
        ? null
        : Filter.matchesRegExp(
            'namaBarang',
            RegExp(kataKunci.trim(), caseSensitive: false),
          );
    final filter = _gabungkanFilter(gudangFilter, pencarianFilter);
    final finder = Finder(
      filter: filter,
      sortOrders: [SortOrder('namaBarang')],
    );
    final rekaman = await _store.find(db, finder: finder);
    return rekaman.map((r) => Stok.fromMap(r.key, r.value)).toList();
  }

  Filter? _gabungkanFilter(Filter? pertama, Filter? kedua) {
    if (pertama == null) return kedua;
    if (kedua == null) return pertama;
    return Filter.and([pertama, kedua]);
  }

  Future<Stok?> ambilSatu(int id) async {
    final db = await _database;
    final nilai = await _store.record(id).get(db);
    return nilai == null ? null : Stok.fromMap(id, nilai);
  }

  Future<void> perbarui(Stok stok) async {
    if (stok.id == null) {
      throw ArgumentError('Data tanpa id tidak dapat diperbarui');
    }
    final db = await _database;
    await _store.record(stok.id!).update(db, stok.toMap());
  }

  Future<void> hapus(int id) async {
    final db = await _database;
    await _store.record(id).delete(db);
  }

  Future<int> totalStokGudang(String kodeGudang) async {
    final daftar = await ambilSemua(kodeGudang: kodeGudang);
    return daftar.fold<int>(0, (a, s) => a + s.jumlah);
  }

  Future<void> kosongkan() async {
    final db = await _database;
    await _store.delete(db);
  }
}
