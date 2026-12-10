/// Public notification information. Device registration tokens stay in the adapter.
class PilotNotice {
  const PilotNotice({required this.id, required this.screen});
  final String id;
  final String screen;
}

abstract interface class PilotMessagingService {
  Future<bool> requestPermission();
  Future<String?> tokenForDeviceTest();
  Stream<PilotNotice> get foreground;
  Stream<PilotNotice> get opened;
  Future<PilotNotice?> initialNotice();
}
