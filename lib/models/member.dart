class Member {
  final int? id; // null sebelum disimpan, diisi otomatis oleh database
  final String name;
  final String address;
  final String phone;
  final bool isActive;

  const Member({
    this.id,
    required this.name,
    required this.address,
    required this.phone,
    this.isActive = true,
  });

  /// Object -> Map, untuk disimpan ke database.
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'address': address,
      'phone': phone,
      'is_active': isActive ? 1 : 0,
    };
  }

  /// Map -> Object, untuk membaca dari database.
  factory Member.fromMap(Map<String, dynamic> map) {
    return Member(
      id: map['id'] as int?,
      name: map['name'] as String,
      address: map['address'] as String,
      phone: map['phone'] as String,
      isActive: (map['is_active'] as int) == 1,
    );
  }

  /// Salinan dengan sebagian field diubah (dipakai saat edit data).
  Member copyWith({
    int? id,
    String? name,
    String? address,
    String? phone,
    bool? isActive,
  }) {
    return Member(
      id: id ?? this.id,
      name: name ?? this.name,
      address: address ?? this.address,
      phone: phone ?? this.phone,
      isActive: isActive ?? this.isActive,
    );
  }
}