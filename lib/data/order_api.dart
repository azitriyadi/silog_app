import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../model/order.dart';

class GagalApi implements Exception {
  final String pesan;
  final int? kode;

  GagalApi(this.pesan, {this.kode});

  @override
  String toString() => pesan;
}

class OrderApi {
  static const _basis = 'https://jsonplaceholder.typicode.com';
  static const _batasWaktu = Duration(seconds: 12);

  final http.Client _client;

  OrderApi({http.Client? client}) : _client = client ?? http.Client();

  Future<List<Order>> ambilDaftar({int limit = 10}) async {
    final url = Uri.parse('$_basis/posts?_limit=$limit');
    try {
      final res = await _client.get(url).timeout(_batasWaktu);

      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        if (data is! List) {
          throw const FormatException('Respons bukan berupa larik JSON');
        }
        return data
            .whereType<Map>()
            .map(
              (item) => Order.fromJson(Map<String, dynamic>.from(item)),
            )
            .toList();
      }
      _lemparStatus(res.statusCode);
    } on SocketException {
      throw GagalApi('Tidak ada koneksi internet');
    } on TimeoutException {
      throw GagalApi('Waktu tunggu habis, periksa jaringan Anda');
    } on FormatException {
      throw GagalApi('Format data dari server tidak sesuai');
    }
  }

  Future<Order> kirimOrder(Order order) async {
    final url = Uri.parse('$_basis/posts');
    try {
      final res = await _client
          .post(
            url,
            headers: {'Content-Type': 'application/json; charset=UTF-8'},
            body: jsonEncode(order.toJson()),
          )
          .timeout(_batasWaktu);

      if (res.statusCode == 201 || res.statusCode == 200) {
        final data = jsonDecode(res.body);
        if (data is! Map) {
          throw const FormatException('Respons tidak berupa objek JSON');
        }
        return Order.fromJson(Map<String, dynamic>.from(data));
      }
      _lemparStatus(res.statusCode);
    } on SocketException {
      throw GagalApi('Tidak ada koneksi internet');
    } on TimeoutException {
      throw GagalApi('Waktu tunggu habis saat mengirim order');
    } on FormatException {
      throw GagalApi('Format respons server tidak sesuai');
    }
  }

  Future<Order> perbaruiOrder(int id, Order order) async {
    final url = Uri.parse('$_basis/posts/$id');
    try {
      final res = await _client
          .put(
            url,
            headers: {'Content-Type': 'application/json; charset=UTF-8'},
            body: jsonEncode(order.toJson()),
          )
          .timeout(_batasWaktu);

      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        if (data is! Map) {
          throw const FormatException('Respons tidak berupa objek JSON');
        }
        return Order.fromJson(Map<String, dynamic>.from(data));
      }
      _lemparStatus(res.statusCode);
    } on SocketException {
      throw GagalApi('Tidak ada koneksi internet');
    } on TimeoutException {
      throw GagalApi('Waktu tunggu habis saat memperbarui order');
    } on FormatException {
      throw GagalApi('Format respons server tidak sesuai');
    }
  }

  Future<void> hapusOrder(int id) async {
    final url = Uri.parse('$_basis/posts/$id');
    try {
      final res = await _client.delete(url).timeout(_batasWaktu);
      if (res.statusCode == 200 || res.statusCode == 204) return;
      _lemparStatus(res.statusCode);
    } on SocketException {
      throw GagalApi('Tidak ada koneksi internet');
    } on TimeoutException {
      throw GagalApi('Waktu tunggu habis saat menghapus order');
    }
  }

  Never _lemparStatus(int kode) {
    if (kode == 400) {
      throw GagalApi('Permintaan tidak sah', kode: kode);
    }
    if (kode == 401) {
      throw GagalApi('Sesi tidak memiliki akses, masuk kembali', kode: kode);
    }
    if (kode == 404) {
      throw GagalApi('Data order tidak ditemukan', kode: kode);
    }
    if (kode >= 500) {
      throw GagalApi(
        'Server sedang bermasalah, coba beberapa saat lagi',
        kode: kode,
      );
    }
    throw GagalApi('Permintaan ditolak server', kode: kode);
  }

  void tutup() => _client.close();
}
