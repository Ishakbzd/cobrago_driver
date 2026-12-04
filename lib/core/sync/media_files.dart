import 'dart:io';

/// Deletes files the outbox owns, such as the proof photo
/// (`OFFLINE_AND_SYNC.md` section 10).
// ignore: one_member_abstracts
abstract interface class MediaFiles {
  Future<void> delete(String path);
}

class LocalMediaFiles implements MediaFiles {
  const LocalMediaFiles();

  @override
  Future<void> delete(String path) async {
    try {
      await File(path).delete();
    } on FileSystemException {
      // A missing file is already deleted; nothing to do.
    }
  }
}
