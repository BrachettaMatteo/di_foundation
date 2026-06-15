import 'package:di_foundation/di_foundation.dart';
import 'core/service/i_greeter_service.dart';

import 'di/get_it_resolver.dart';
import 'di/registrars/core_registrar.dart';
import 'di/registrars/service_registrar.dart';

Future<void> main() async {
  InjectorEnvironment.production(
    resolver: GetItResolver(),
    registrars: [CoreRegistrar(), ServiceRegistrar()],
    observer: ConsoleObserver(),
  );

  await InjectorEnvironment.instance.di.init();

  final greeter = InjectorEnvironment.instance.di.resolver
      .get<IGreeterService>();

  print(greeter.greet('Alice'));

  await InjectorEnvironment.reset();

  InjectorEnvironment.production(
    resolver: GetItResolver(),
    registrars: [CoreRegistrar(), ServiceRegistrar()],
    observer: ConsoleObserver(),
  );
  await InjectorEnvironment.instance.di.init();

  final greeter1 = InjectorEnvironment.instance.di.resolver
      .get<IGreeterService>();

  print(greeter1.greet('Roberto'));
}
