import 'dart:typed_data';

import 'package:share_plus/share_plus.dart';

/// Opens the phone's share sheet (WhatsApp, SMS, email...). Faked in tests.
abstract class ShareService {
  Future<void> share({required String text, List<Uint8List> photos = const [], String? subject});
}

class SharePlusService implements ShareService {
  @override
  Future<void> share({required String text, List<Uint8List> photos = const [], String? subject}) async {
    await SharePlus.instance.share(ShareParams(
      text: text,
      subject: subject,
      files: [
        for (final (i, p) in photos.indexed) XFile.fromData(p, mimeType: 'image/jpeg', name: 'easy_farm_photo_${i + 1}.jpg'),
      ],
    ));
  }
}
