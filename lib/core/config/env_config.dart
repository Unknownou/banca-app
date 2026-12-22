enum Environment { dev, staging, prod }

class EnvConfig {
  final Environment environment;
  final String apiBaseUrl;
  final bool useMockData;
  final String supabaseUrl;
  final String supabaseAnonKey;

  // Iguais nos três ambientes. Quando um deles precisar de apontar para outro
  // sítio, voltam a ser parâmetros do construtor.
  final String paysuiteApiUrl = 'https://api.paysuite.co.mz';
  final String mozesmsApiUrl = 'https://api.mozesms.com';

  const EnvConfig._({
    required this.environment,
    required this.apiBaseUrl,
    required this.useMockData,
    required this.supabaseUrl,
    required this.supabaseAnonKey,
  });

  static const dev = EnvConfig._(
    environment: Environment.dev,
    apiBaseUrl: 'http://localhost:3000/api/v1',
    useMockData: true,
    supabaseUrl: 'https://vriizaonpvwbhhhypcac.supabase.co',
    supabaseAnonKey: 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6InZyaWl6YW9ucHZ3YmhoaHlwY2FjIiwicm9sZSI6ImFub24iLCJpYXQiOjE3OTYwNjMwNzcsImV4cCI6MjExMTYzOTA3N30.fHHcftCWp3QGz4oECEvkPmhOV5u01qpDercvlWHXbk4',
  );

  static const staging = EnvConfig._(
    environment: Environment.staging,
    apiBaseUrl: 'https://staging-api.banca.co.mz/api/v1',
    useMockData: false,
    supabaseUrl: 'https://vriizaonpvwbhhhypcac.supabase.co',
    supabaseAnonKey: 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6InZyaWl6YW9ucHZ3YmhoaHlwY2FjIiwicm9sZSI6ImFub24iLCJpYXQiOjE3OTYwNjMwNzcsImV4cCI6MjExMTYzOTA3N30.fHHcftCWp3QGz4oECEvkPmhOV5u01qpDercvlWHXbk4',
  );

  static const prod = EnvConfig._(
    environment: Environment.prod,
    apiBaseUrl: 'https://api.banca.co.mz/api/v1',
    useMockData: false,
    supabaseUrl: 'https://vriizaonpvwbhhhypcac.supabase.co',
    supabaseAnonKey: 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6InZyaWl6YW9ucHZ3YmhoaHlwY2FjIiwicm9sZSI6ImFub24iLCJpYXQiOjE3OTYwNjMwNzcsImV4cCI6MjExMTYzOTA3N30.fHHcftCWp3QGz4oECEvkPmhOV5u01qpDercvlWHXbk4',
  );

  static EnvConfig current = staging;
}
