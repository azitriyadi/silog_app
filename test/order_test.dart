import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:silog_app/data/order_api.dart';
import 'package:silog_app/model/order.dart';

void main() {
  group('Model Order', () {
    test('fromJson dan toJson melakukan serialisasi dengan benar', () {
      final order = Order.fromJson({
        'id': 11,
        'userId': 7,
        'title': 'Order Bandung',
        'body': '3 koli',
      });

      expect(order.id, 11);
      expect(order.idPelanggan, 7);
      expect(order.judul, 'Order Bandung');
      expect(order.keterangan, '3 koli');
      expect(order.toJson(), {
        'userId': 7,
        'title': 'Order Bandung',
        'body': '3 koli',
      });
    });

    test('fromJson memberi nilai bawaan untuk field kosong', () {
      final order = Order.fromJson({'id': null, 'userId': null});

      expect(order.id, isNull);
      expect(order.idPelanggan, 0);
      expect(order.judul, '(tanpa judul)');
      expect(order.keterangan, '');
    });
  });

  test('OrderApi menguraikan respons GET', () async {
    final api = OrderApi(
      client: MockClient((request) async {
        return http.Response(
          '[{"id":1,"userId":7,"title":"Order A","body":"Isi"}]',
          200,
        );
      }),
    );

    final daftar = await api.ambilDaftar();

    expect(daftar, hasLength(1));
    expect(daftar.first.judul, 'Order A');
  });

  test('OrderApi memberi pesan status 404', () async {
    final api = OrderApi(
      client: MockClient((request) async => http.Response('{}', 404)),
    );

    expect(
      api.ambilDaftar(),
      throwsA(
        isA<GagalApi>().having(
          (e) => e.pesan,
          'pesan',
          'Data order tidak ditemukan',
        ),
      ),
    );
  });
}
