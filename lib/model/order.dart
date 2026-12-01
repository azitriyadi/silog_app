class Order {
  final int? id;
  final int idPelanggan;
  final String judul;
  final String keterangan;

  const Order({
    this.id,
    required this.idPelanggan,
    required this.judul,
    required this.keterangan,
  });

  factory Order.fromJson(Map<String, dynamic> json) => Order(
        id: json['id'] is int
            ? json['id'] as int
            : int.tryParse(json['id']?.toString() ?? ''),
        idPelanggan: json['userId'] is int
            ? json['userId'] as int
            : int.tryParse(json['userId']?.toString() ?? '') ?? 0,
        judul: (json['title'] as String?)?.trim().isNotEmpty == true
            ? json['title'] as String
            : '(tanpa judul)',
        keterangan: (json['body'] as String?) ?? '',
      );

  Map<String, dynamic> toJson() => {
        'userId': idPelanggan,
        'title': judul,
        'body': keterangan,
      };

  Map<String, dynamic> toMap() => {
        'id': id,
        ...toJson(),
      };

  factory Order.fromMap(Map<String, dynamic> map) => Order(
        id: map['id'] is int ? map['id'] as int : null,
        idPelanggan: map['userId'] is int
            ? map['userId'] as int
            : int.tryParse(map['userId']?.toString() ?? '') ?? 0,
        judul: (map['title'] as String?) ?? '(tanpa judul)',
        keterangan: (map['body'] as String?) ?? '',
      );

  @override
  String toString() => 'Order#$id $judul';
}
