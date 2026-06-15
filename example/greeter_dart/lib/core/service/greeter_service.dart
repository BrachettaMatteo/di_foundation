import '../app_config.dart';
import 'i_greeter_service.dart';

class GreeterService implements IGreeterService {
  final AppConfig config;

  const GreeterService({required this.config});

  @override
  String greet(String name) =>
      '[${config.appName} v${config.version}] Hello, $name!';
}
