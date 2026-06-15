import 'package:di_foundation/di_foundation.dart';
import '../../core/app_config.dart';

class CoreRegistrar extends DiRegistrar {
  @override
  List<DiAction> get elements => [
    syncAction<AppConfig>(
      DiPriority.core,
      () => const AppConfig(appName: 'Greeter', version: '1.0.0'),
    ),
  ];
}
