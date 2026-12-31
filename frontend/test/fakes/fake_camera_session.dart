import 'package:context_app/features/visit/domain/services/camera_session.dart';
import 'package:flutter/widgets.dart';

class FakeCameraSession implements CameraSession {
  FakeCameraSession({this.problem});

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
  Future<String> takePhoto() async => '/fake/shot-${++shots}.jpg';

  @override
  Future<void> close() async => isOpen = false;
}
