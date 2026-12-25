import 'dart:typed_data';

enum UserRole { artist, studio, admin }

class AppUser {
  final String id;
  final String name;
  final String email;
  final UserRole role;
  final String phone;

  /// Asset path or web address of the profile photo, or the photo the user picked.
  final String? photo;
  final Uint8List? pickedPhoto;

  const AppUser({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
    this.phone = '',
    this.photo,
    this.pickedPhoto,
  });

  String get firstName => name.split(' ').first;

  AppUser copyWith({
    String? name,
    String? email,
    String? phone,
    Uint8List? pickedPhoto,
  }) => AppUser(
    id: id,
    name: name ?? this.name,
    email: email ?? this.email,
    role: role,
    phone: phone ?? this.phone,
    photo: photo,
    pickedPhoto: pickedPhoto ?? this.pickedPhoto,
  );
}
