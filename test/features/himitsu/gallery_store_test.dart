import 'package:fl_clash/features/himitsu/gallery/gallery_store.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('normalizes AList addresses without changing explicit schemes', () {
    expect(
      normalizeAlistAddress('alist.example.com/'),
      'https://alist.example.com',
    );
    expect(
      normalizeAlistAddress('http://localhost:5244/'),
      'http://localhost:5244',
    );
  });

  test('round trips gallery profile metadata', () {
    const profile = GalleryProfile(
      id: 'profile-1',
      type: GalleryProfileType.ssh,
      name: 'Server',
      address: 'server.example.com',
      username: 'atrium',
      port: 22,
    );

    final restored = GalleryProfile.fromJson(profile.toJson());

    expect(restored.id, profile.id);
    expect(restored.type, profile.type);
    expect(restored.address, profile.address);
    expect(restored.port, profile.port);
  });
}
