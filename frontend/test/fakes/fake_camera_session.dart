import 'package:context_app/features/visit/domain/services/camera_session.dart';
import 'package:flutter/widgets.dart';

class FakeCameraSession implements CameraSession {
  FakeCameraSession({this.problem, this.shutterDelay = 0});

  /// 按下快門到拿到照片要幾毫秒。
  final int shutterDelay;

  CameraProblem? problem;
  int shots = 0;
  int openCount = 0;
  bool isOpen = false;

  @override
  Future<void> open() async {
    openCount++;
    if (problem case final problem?) throw CameraProblemException(problem);
    isOpen = true;
  }

  @override
  Widget buildPreview() => const SizedBox.expand(key: Key('camera-preview'));

  @override
  Future<String> takePhoto() async {
    if (shutterDelay > 0) {
      await Future<void>.delayed(Duration(milliseconds: shutterDelay));
    }
    if (!isOpen) throw StateError('camera was closed');
    return '/fake/shot-${++shots}.jpg';
  }

  @override
  Future<void> close() async => isOpen = false;
}
