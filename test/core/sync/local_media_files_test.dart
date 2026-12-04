import 'dart:io';

import 'package:cobrago_driver/core/sync/media_files.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('the local media store deletes a file that exists and ignores one that '
      'does not', () async {
    final directory = await Directory.systemTemp.createTemp('media-test');
    addTearDown(() => directory.delete(recursive: true));
    final file = File('${directory.path}/proof.jpg')..writeAsBytesSync([1]);
    final missing = '${directory.path}/missing.jpg';

    const media = LocalMediaFiles();
    await media.delete(file.path);
    await media.delete(missing);

    expect(file.existsSync(), isFalse);
    expect(File(missing).existsSync(), isFalse);
  });
}
