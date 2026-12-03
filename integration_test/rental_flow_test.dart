import 'package:integration_test/integration_test.dart';

import '../test/demo_flow_test.dart' as rental_flow;

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  rental_flow.main();
}
