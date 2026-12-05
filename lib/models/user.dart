class User {
  const User({
    required this.id,
    required this.name,
    required this.email,
    this.phone,
    this.role = 'customer',
    this.avatar,
    this.isActive = true,
    this.createdAt,
  });

  final int id;
  final String name;
  final String email;
  final String? phone;
  final String role;
  final String? avatar;
  final bool isActive;
  final String? createdAt;

  factory User.fromJson(Map<String, dynamic> json) {
    return User(
      id: (json['id'] as num?)?.toInt() ?? 0,
      name: (json['name'] ?? '').toString(),
      email: (json['email'] ?? '').toString(),
      phone: json['phone']?.toString(),
      role: (json['role'] ?? 'customer').toString(),
      avatar: json['avatar']?.toString(),
      isActive: json['is_active'] == null
          ? true
          : (json['is_active'] == true || json['is_active'] == 1),
      createdAt: json['created_at']?.toString(),
    );
  }
}

class Address {
  const Address({
    required this.id,
    this.userId,
    this.label,
    required this.fullName,
    required this.phone,
    required this.addressLine1,
    this.addressLine2,
    this.village,
    this.commune,
    this.district,
    this.province,
    this.city,
    this.postalCode,
    this.country = 'Cambodia',
    this.deliveryNotes,
    this.isDefault = false,
  });

  final int id;
  final int? userId;
  final String? label;
  final String fullName;
  final String phone;
  final String addressLine1;
  final String? addressLine2;
  final String? village;
  final String? commune;
  final String? district;
  final String? province;
  final String? city;
  final String? postalCode;
  final String country;
  final String? deliveryNotes;
  final bool isDefault;

  String get formattedSummary {
    final parts = [
      addressLine1,
      if (addressLine2 != null && addressLine2!.isNotEmpty) addressLine2!,
      if (commune != null && commune!.isNotEmpty) commune!,
      if (district != null && district!.isNotEmpty) district!,
      if (province != null && province!.isNotEmpty) province!,
      country,
    ];
    return parts.where((p) => p.trim().isNotEmpty).join(', ');
  }

  factory Address.fromJson(Map<String, dynamic> json) {
    return Address(
      id: (json['id'] as num?)?.toInt() ?? 0,
      userId: (json['user_id'] as num?)?.toInt(),
      label: json['label']?.toString(),
      fullName: (json['full_name'] ?? '').toString(),
      phone: (json['phone'] ?? '').toString(),
      addressLine1: (json['address_line_1'] ?? '').toString(),
      addressLine2: json['address_line_2']?.toString(),
      village: json['village']?.toString(),
      commune: json['commune']?.toString(),
      district: json['district']?.toString(),
      province: json['province']?.toString(),
      city: json['city']?.toString(),
      postalCode: json['postal_code']?.toString(),
      country: (json['country'] ?? 'Cambodia').toString(),
      deliveryNotes: json['delivery_notes']?.toString(),
      isDefault: json['is_default'] == true || json['is_default'] == 1,
    );
  }

  Map<String, dynamic> toPayload() {
    return {
      if (label != null && label!.isNotEmpty) 'label': label,
      'full_name': fullName,
      'phone': phone,
      'address_line_1': addressLine1,
      if (addressLine2 != null && addressLine2!.isNotEmpty)
        'address_line_2': addressLine2,
      if (village != null && village!.isNotEmpty) 'village': village,
      if (commune != null && commune!.isNotEmpty) 'commune': commune,
      if (district != null && district!.isNotEmpty) 'district': district,
      if (province != null && province!.isNotEmpty) 'province': province,
      if (city != null && city!.isNotEmpty) 'city': city,
      if (postalCode != null && postalCode!.isNotEmpty)
        'postal_code': postalCode,
      'country': country,
      if (deliveryNotes != null && deliveryNotes!.isNotEmpty)
        'delivery_notes': deliveryNotes,
      'is_default': isDefault,
    };
  }
}
