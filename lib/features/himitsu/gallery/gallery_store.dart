import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum GalleryProfileType { ssh, alist }

class GalleryProfile {
  const GalleryProfile({
    required this.id,
    required this.type,
    required this.name,
    required this.address,
    required this.username,
    this.port,
  });

  final String id;
  final GalleryProfileType type;
  final String name;
  final String address;
  final String username;
  final int? port;

  factory GalleryProfile.fromJson(Map<String, dynamic> json) {
    return GalleryProfile(
      id: json['id'] as String,
      type: GalleryProfileType.values.byName(json['type'] as String),
      name: json['name'] as String,
      address: json['address'] as String,
      username: json['username'] as String,
      port: json['port'] as int?,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'type': type.name,
    'name': name,
    'address': address,
    'username': username,
    'port': port,
  };
}

class GalleryStore {
  static const _profilesKey = 'atrium_public_gallery_profiles';
  static const _secureStorage = FlutterSecureStorage(
    aOptions: AndroidOptions(),
  );

  Future<List<GalleryProfile>> load(GalleryProfileType type) async {
    final preferences = await SharedPreferences.getInstance();
    final value = preferences.getString(_profilesKey);
    if (value == null) return [];
    final items = jsonDecode(value) as List<dynamic>;
    return items
        .map((item) => GalleryProfile.fromJson(item as Map<String, dynamic>))
        .where((profile) => profile.type == type)
        .toList();
  }

  Future<void> save(GalleryProfile profile, String password) async {
    final preferences = await SharedPreferences.getInstance();
    final value = preferences.getString(_profilesKey);
    final profiles = value == null
        ? <GalleryProfile>[]
        : (jsonDecode(value) as List<dynamic>)
              .map(
                (item) => GalleryProfile.fromJson(item as Map<String, dynamic>),
              )
              .toList();
    final index = profiles.indexWhere((item) => item.id == profile.id);
    if (index == -1) {
      profiles.add(profile);
    } else {
      profiles[index] = profile;
    }
    await preferences.setString(
      _profilesKey,
      jsonEncode(profiles.map((item) => item.toJson()).toList()),
    );
    await _secureStorage.write(key: _passwordKey(profile.id), value: password);
  }

  Future<void> delete(GalleryProfile profile) async {
    final preferences = await SharedPreferences.getInstance();
    final value = preferences.getString(_profilesKey);
    if (value != null) {
      final profiles = (jsonDecode(value) as List<dynamic>)
          .map((item) => GalleryProfile.fromJson(item as Map<String, dynamic>))
          .where((item) => item.id != profile.id)
          .toList();
      await preferences.setString(
        _profilesKey,
        jsonEncode(profiles.map((item) => item.toJson()).toList()),
      );
    }
    await _secureStorage.delete(key: _passwordKey(profile.id));
    await _secureStorage.delete(key: _fingerprintKey(profile.id));
  }

  Future<String> password(String id) async {
    return await _secureStorage.read(key: _passwordKey(id)) ?? '';
  }

  Future<String?> fingerprint(String id) {
    return _secureStorage.read(key: _fingerprintKey(id));
  }

  Future<void> saveFingerprint(String id, String fingerprint) {
    return _secureStorage.write(key: _fingerprintKey(id), value: fingerprint);
  }

  static String _passwordKey(String id) => 'gallery.$id.password';
  static String _fingerprintKey(String id) => 'gallery.$id.fingerprint';
}

String normalizeAlistAddress(String value) {
  final trimmed = value.trim();
  final withScheme =
      trimmed.startsWith('http://') || trimmed.startsWith('https://')
      ? trimmed
      : 'https://$trimmed';
  return withScheme.endsWith('/')
      ? withScheme.substring(0, withScheme.length - 1)
      : withScheme;
}
