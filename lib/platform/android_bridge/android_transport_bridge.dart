/// Android platform bridge seam. The real implementation will own Bluetooth,
/// Wi-Fi, USB and BLE lifecycle/permission details and expose typed events to
/// the domain layer through Pigeon or an equivalent versioned channel.
abstract interface class AndroidTransportBridge {
  Future<List<Map<String, Object?>>> discoverDevices();
  Future<void> connect(String deviceId);
  Future<void> write(List<int> bytes);
  Future<void> disconnect();
}
