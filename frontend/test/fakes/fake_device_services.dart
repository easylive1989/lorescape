import 'dart:async';

import 'package:context_app/features/visit/domain/services/network_monitor.dart';
import 'package:context_app/features/visit/domain/services/photo_gallery.dart';
import 'package:context_app/features/visit/domain/services/photo_reminder.dart';

class FakeNetworkMonitor implements NetworkMonitor {
  FakeNetworkMonitor({bool onWifi = true}) : _onWifi = onWifi;

  final StreamController<bool> _changes = StreamController.broadcast();
  bool _onWifi;

  void change({required bool onWifi}) {
    _onWifi = onWifi;
    _changes.add(onWifi);
  }

  @override
  Stream<bool> get onWifi async* {
    yield _onWifi;
    yield* _changes.stream;
  }
}

class FakePhotoGallery implements PhotoGallery {
  FakePhotoGallery([this.photos = const []]);

  List<GalleryPhoto> photos;

  @override
  Future<List<GalleryPhoto>> pick() async => photos;
}

class FakePhotoReminder implements PhotoReminder {
  FakePhotoReminder({this.allowed = true});

  /// 使用者會不會允許通知。
  bool allowed;

  /// 現在排著的提醒時間。
  DateTime? scheduledAt;
  int scheduleCount = 0;

  final StreamController<void> _opened = StreamController.broadcast();

  void open() => _opened.add(null);

  @override
  Future<bool> requestPermission() async => allowed;

  @override
  Future<void> schedule(
    DateTime at, {
    required String title,
    required String body,
  }) async {
    scheduledAt = at;
    scheduleCount += 1;
  }

  @override
  Future<void> cancel() async => scheduledAt = null;

  @override
  Stream<void> get onOpened => _opened.stream;
}
