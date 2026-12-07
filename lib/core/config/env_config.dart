enum Environment { dev, staging, prod }

class EnvConfig {
  final Environment environment;
  final String apiBaseUrl;
  final bool useMockData;

  const EnvConfig._({
    required this.environment,
    required this.apiBaseUrl,
    required this.useMockData,
  });

  static const dev = EnvConfig._(
    environment: Environment.dev,
    apiBaseUrl: 'http://localhost:3000/api/v1',
    useMockData: true,
  );

  static const staging = EnvConfig._(
    environment: Environment.staging,
    apiBaseUrl: 'https://staging-api.banca.co.mz/api/v1',
    useMockData: false,
  );

  static const prod = EnvConfig._(
    environment: Environment.prod,
    apiBaseUrl: 'https://api.banca.co.mz/api/v1',
    useMockData: false,
  );

  static EnvConfig current = dev;
}
