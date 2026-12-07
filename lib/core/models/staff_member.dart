const staffRoles = <String>['Cashier', 'Supervisor', 'Manager'];

class StaffMember {
  const StaffMember({
    required this.id,
    required this.name,
    required this.role,
    required this.email,
    required this.phone,
    required this.isActive,
    required this.createdAt,
  });

  final String id;
  final String name;
  final String role;
  final String email;
  final String phone;
  final bool isActive;
  final DateTime createdAt;

  StaffMember copyWith({
    String? name,
    String? role,
    String? email,
    String? phone,
    bool? isActive,
  }) {
    return StaffMember(
      id: id,
      name: name ?? this.name,
      role: role ?? this.role,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt,
    );
  }

  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'id': id,
      'name': name,
      'role': role,
      'email': email,
      'phone': phone,
      'isActive': isActive,
      'createdAt': createdAt.toIso8601String(),
    };
  }

  factory StaffMember.fromMap(Map<String, dynamic> map) {
    return StaffMember(
      id: map['id'] as String? ?? '',
      name: map['name'] as String? ?? '',
      role: map['role'] as String? ?? 'Cashier',
      email: map['email'] as String? ?? '',
      phone: map['phone'] as String? ?? '',
      isActive: map['isActive'] as bool? ?? true,
      createdAt: DateTime.tryParse(map['createdAt'] as String? ?? '') ??
          DateTime.now(),
    );
  }
}
