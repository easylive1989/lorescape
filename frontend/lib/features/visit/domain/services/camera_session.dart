import 'package:flutter/widgets.dart';

enum CameraProblem { permissionDenied, unavailable }

class CameraProblemException implements Exception {
  const CameraProblemException(this.problem);

  final CameraProblem problem;
}

/// 相機的一次使用，從打開到關閉。
abstract class CameraSession {
  /// 打不開時拋 [CameraProblemException]。
  Future<void> open();

  Widget buildPreview();

  /// 拍一張，回傳暫存檔的路徑。
  Future<String> takePhoto();

  Future<void> close();
}
