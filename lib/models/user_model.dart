class UserModel {
  final String uid;
  final String nama;
  final String nim;
  final String role;
  final String? layananId; // lama (satu loket), tetap dibaca sebagai cadangan
  final List<String> layananIds; // baru: daftar loket yang boleh ditangani

  const UserModel({
    required this.uid,
    required this.nama,
    required this.nim,
    required this.role,
    this.layananId,
    this.layananIds = const [],
  });

  factory UserModel.fromMap(String uid, Map<String, dynamic> data) {
    return UserModel(
      uid: uid,
      nama: data['nama'] ?? '',
      nim: data['nim'] ?? '',
      role: data['role'] ?? '',
      layananId: data['layananId'],
      layananIds: _readLayananIds(data),
    );
  }

  // Menggabungkan field baru layananIds dan field lama layananId.
  static List<String> _readLayananIds(Map<String, dynamic> data) {
    final ids = <String>[];

    final raw = data['layananIds'];
    if (raw is Iterable) {
      for (final item in raw) {
        final id = item?.toString().trim() ?? '';
        if (id.isNotEmpty && !ids.contains(id)) ids.add(id);
      }
    }

    final single = data['layananId'];
    if (single is String && single.isNotEmpty && !ids.contains(single)) {
      ids.add(single);
    }

    return ids;
  }

  Map<String, dynamic> toMap() {
    return {
      'nama': nama,
      'nim': nim,
      'role': role,
      if (layananId != null) 'layananId': layananId,
      if (layananIds.isNotEmpty) 'layananIds': layananIds,
    };
  }
}