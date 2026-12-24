import 'package:kanbanly/core/core.dart';

import 'app.dart';
import 'data/mock_seed.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final services = await AppServices.create(
    namespace: 'kanbanly',
    seed: mockSeed,
  );
  runApp(KanbanlyApp(services: services));
}
