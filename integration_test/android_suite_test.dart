// Aggregate entry point to install a single integration APK in CI.
import 'connected_cache_test.dart' as cache;
import 'rental_flow_test.dart' as rentals;
import 'sqlite_store_test.dart' as sqlite;
import 'connected_sessions_test.dart' as sessions;

void main() {
  sqlite.main();
  rentals.main();
  cache.main();
  sessions.main();
}
