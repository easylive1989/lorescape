/// 一次只跑一件事，依加入的順序。
///
/// 前一件失敗不影響後一件；錯誤交還給各自的呼叫端。
class SerialQueue {
  Future<void> _tail = Future.value();

  Future<T> run<T>(Future<T> Function() action) {
    final result = _tail.then((_) => action());
    _tail = result.then((_) {}, onError: (_) {});
    return result;
  }
}
