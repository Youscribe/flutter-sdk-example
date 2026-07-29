enum DemoLogKind { lifecycle, auth, reader, download, sdk, error }

enum DemoReaderThemePreset {
  sdkDefault('SDK default'),
  youscribeTeal('YouScribe teal'),
  nightMode('Night mode');

  const DemoReaderThemePreset(this.label);

  final String label;
}

enum DemoLoadingMode {
  sdkDefault('SDK default'),
  custom('Custom builder'),
  hidden('Hidden');

  const DemoLoadingMode(this.label);

  final String label;
}

enum DemoWarningMode {
  defaultThreshold('80% consumed (default)'),
  tenMinutesLeft('< 10 minutes left'),
  disabled('Disabled');

  const DemoWarningMode(this.label);

  final String label;
}

class DemoLogEntry {
  const DemoLogEntry({
    required this.timestamp,
    required this.kind,
    required this.message,
  });

  final DateTime timestamp;
  final DemoLogKind kind;
  final String message;
}

class DemoSession {
  const DemoSession({
    required this.identifier,
    required this.password,
    required this.authToken,
    required this.userId,
  });

  final String identifier;
  final String password;
  final String authToken;
  final String userId;

  DemoSession copyWith({
    String? identifier,
    String? password,
    String? authToken,
    String? userId,
  }) {
    return DemoSession(
      identifier: identifier ?? this.identifier,
      password: password ?? this.password,
      authToken: authToken ?? this.authToken,
      userId: userId ?? this.userId,
    );
  }
}
