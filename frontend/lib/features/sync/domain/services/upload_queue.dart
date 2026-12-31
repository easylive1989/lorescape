import 'dart:async';

import 'package:context_app/core/utils/serial_queue.dart';
import 'package:context_app/features/sync/domain/services/sync_session.dart';

/// 在背景依序上傳，存檔的人不用等。
///
/// 旅途中常常沒訊號，等網路逾時會讓快門跟著卡住；依序送則是為了較舊的一份
/// 不會後到而蓋掉新的。沒傳成功的，下次 full sync 會補上。
class UploadQueue {
  UploadQueue(this._session);

  final SyncSession Function() _session;
  final SerialQueue _queue = SerialQueue();

  void add(Future<void> Function() upload) {
    final session = _session();
    if (!session.isActive) return;
    unawaited(
      _queue.run(() async {
        // 排隊期間換了帳號的話不能送，不然會變成下一個人的資料。
        if (_session() == session) await upload();
      }),
    );
  }
}
