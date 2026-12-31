/// 現在連的是不是 Wi-Fi（或有線網路），也就是不用擔心流量。
abstract class NetworkMonitor {
  /// 一訂閱就給目前的狀態，之後每次變動再給一次。
  Stream<bool> get onWifi;
}
