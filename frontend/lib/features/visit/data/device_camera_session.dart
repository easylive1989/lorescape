import 'package:camera/camera.dart';
import 'package:context_app/features/visit/domain/services/camera_session.dart';
import 'package:flutter/widgets.dart';

class DeviceCameraSession implements CameraSession {
  CameraController? _controller;

  @override
  Future<void> open() async {
    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) {
        throw const CameraProblemException(CameraProblem.unavailable);
      }
      final back = cameras.firstWhere(
        (camera) => camera.lensDirection == CameraLensDirection.back,
        orElse: () => cameras.first,
      );
      final controller = CameraController(
        back,
        ResolutionPreset.max,
        enableAudio: false,
      );
      _controller = controller;
      await controller.initialize();
    } on CameraException catch (e) {
      await close();
      throw CameraProblemException(
        e.code.startsWith('CameraAccess')
            ? CameraProblem.permissionDenied
            : CameraProblem.unavailable,
      );
    }
  }

  @override
  Widget buildPreview() {
    final controller = _controller;
    if (controller == null || !controller.value.isInitialized) {
      return const SizedBox.expand();
    }
    // previewSize 是橫向的；直向畫面要把長寬對調，再裁滿整個區塊。
    final size = controller.value.previewSize!;
    return ClipRect(
      child: FittedBox(
        fit: BoxFit.cover,
        child: SizedBox(
          width: size.shortestSide,
          height: size.longestSide,
          child: CameraPreview(controller),
        ),
      ),
    );
  }

  @override
  Future<String> takePhoto() async => (await _controller!.takePicture()).path;

  @override
  Future<void> close() async {
    final controller = _controller;
    _controller = null;
    await controller?.dispose();
  }
}
