import 'package:di_foundation/di_foundation.dart';

import '../../core/app_config.dart';
import '../../core/service/greeter_service.dart';
import '../../core/service/i_greeter_service.dart';

class ServiceRegistrar extends DiRegistrar {
  @override
  List<DiAction> get elements => [
    syncAction<IGreeterService>(
      DiPriority.service,
      () => GreeterService(
        config: InjectorEnvironment.instance.di.resolver.get<AppConfig>(),
      ),
    ),
  ];
}
