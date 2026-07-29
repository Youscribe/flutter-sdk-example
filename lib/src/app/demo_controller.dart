import 'dart:async';

import 'package:flutter/material.dart';
// Direct import ONLY because youscribe_sdk's barrel does not export
// AudioReaderCallbacks. Remove once the SDK exports it directly.
import 'package:youscribe_audio_player/youscribe_audio_player.dart'
    show AudioReaderCallbacks;
import 'package:youscribe_sdk/youscribe_sdk.dart';
// Direct import into the SDK's implementation ONLY because youscribe_sdk's
// barrel does not export TimeCreditExhaustedError (nor any YouScribeError
// subclass). Remove once the SDK exports it directly.
// ignore: implementation_imports
import 'package:youscribe_sdk/src/core/errors/youscribe_error.dart';
import 'package:youscribe_sdk_example/src/api.dart';
import 'package:youscribe_sdk_example/src/app/demo_models.dart';

/// Central application state for the example app.
///
/// The controller keeps the host application responsibilities explicit:
/// authentication, SDK initialization, token refresh, product actions, cache
/// inspection, cleanup, and event logging.
class DemoController extends ChangeNotifier {
  static const String initializeOperation = 'initialize';
  static const String signInOperation = 'signIn';
  static const String signOutOperation = 'signOut';
  static const String readProductOperation = 'readProduct';
  static const String availabilityOperation = 'availability';
  static const String downloadOperation = 'download';
  static const String trackDownloadOperation = 'trackDownload';
  static const String stopDownloadOperation = 'stopDownload';
  static const String deleteFileOperation = 'deleteFile';
  static const String refreshFilesOperation = 'refreshFiles';

  static const int _maxLogEntries = 80;

  final Set<String> _busyOperations = <String>{};
  final List<DemoLogEntry> _logs = <DemoLogEntry>[];

  YouScribeSDK? _sdk;
  DemoSession? _session;
  StreamSubscription<YouScribeEvent>? _eventsSubscription;
  StreamSubscription<List<DownloadTaskSnapshot>>? _activeDownloadsSubscription;
  StreamSubscription<DownloadTaskSnapshot>? _trackedSnapshotSubscription;
  StreamSubscription<double>? _trackedProgressSubscription;
  DownloadTask? _trackedDownloadTask;

  String _currentProductId = '123456';
  String? _statusMessage;
  String? _errorMessage;
  bool? _isFileAvailable;
  bool _isRefreshingToken = false;
  ProductFile? _currentProductFile;
  DownloadTaskSnapshot? _trackedSnapshot;
  double? _trackedProgress;
  List<DownloadTaskSnapshot> _activeDownloads = const <DownloadTaskSnapshot>[];
  List<ProductFile> _downloadedFiles = const <ProductFile>[];

  DemoReaderThemePreset _themePreset = DemoReaderThemePreset.sdkDefault;
  bool _overrideAudioTheme = false;
  DemoLoadingMode _loadingMode = DemoLoadingMode.sdkDefault;
  DemoWarningMode _warningMode = DemoWarningMode.defaultThreshold;
  String? _lastTimeCreditEvent;

  bool get isSdkReady => _sdk != null;
  bool get isRefreshingToken => _isRefreshingToken;
  bool get isBusy => _busyOperations.isNotEmpty;
  bool isOperationRunning(String operation) =>
      _busyOperations.contains(operation);

  DemoSession? get session => _session;
  String get currentProductId => _currentProductId;
  String get localDataDiscriminator =>
      _sdk?.config.localDataDiscriminator ??
      const YouScribeConfig().localDataDiscriminator;
  String? get statusMessage => _statusMessage;
  String? get errorMessage => _errorMessage;
  bool? get isFileAvailable => _isFileAvailable;
  ProductFile? get currentProductFile => _currentProductFile;
  DownloadTaskSnapshot? get trackedSnapshot => _trackedSnapshot;
  double? get trackedProgress => _trackedProgress;
  List<DownloadTaskSnapshot> get activeDownloads =>
      List<DownloadTaskSnapshot>.unmodifiable(_activeDownloads);
  List<ProductFile> get downloadedFiles =>
      List<ProductFile>.unmodifiable(_downloadedFiles);
  List<DemoLogEntry> get logs => List<DemoLogEntry>.unmodifiable(_logs);
  YouScribeConfig? get sdkConfig => _sdk?.config;

  DemoReaderThemePreset get themePreset => _themePreset;
  bool get overrideAudioTheme => _overrideAudioTheme;
  DemoLoadingMode get loadingMode => _loadingMode;
  DemoWarningMode get warningMode => _warningMode;
  String? get lastTimeCreditEvent => _lastTimeCreditEvent;

  void setThemePreset(DemoReaderThemePreset preset) {
    _themePreset = preset;
    notifyListeners();
  }

  void setOverrideAudioTheme(bool value) {
    _overrideAudioTheme = value;
    notifyListeners();
  }

  void setLoadingMode(DemoLoadingMode mode) {
    _loadingMode = mode;
    notifyListeners();
  }

  void setWarningMode(DemoWarningMode mode) {
    _warningMode = mode;
    notifyListeners();
  }

  /// Shared theme used to derive coherent defaults for all embedded readers.
  YouScribeReaderTheme get readerTheme {
    return switch (_themePreset) {
      DemoReaderThemePreset.sdkDefault => YouScribeReaderTheme.defaultTheme(),
      DemoReaderThemePreset.youscribeTeal =>
        YouScribeReaderTheme.defaultTheme().copyWith(
          accentColor: const Color(0xFF0C6E78),
          backButtonLabel: 'Retour',
        ),
      DemoReaderThemePreset.nightMode =>
        YouScribeReaderTheme.defaultTheme().copyWith(
          backgroundColor: const Color(0xFF121417),
          surfaceColor: const Color(0xFF1C1F23),
          accentColor: const Color(0xFF5FB9C9),
          textColor: const Color(0xFFE7EBEE),
          mutedTextColor: const Color(0xFF9AA5AC),
          dividerColor: const Color(0xFF2C3136),
          backButtonLabel: 'Back',
        ),
    };
  }

  /// Targeted override for the embedded audio reader, takes precedence over
  /// [readerTheme] when set. `null` lets the audio reader derive its theme
  /// from [readerTheme] instead.
  AudioReaderTheme? get audioReaderTheme {
    if (!_overrideAudioTheme) {
      return null;
    }
    return readerTheme.toAudioReaderTheme().copyWith(
      primaryColor: const Color(0xFF7C3AED),
      previewColor: const Color(0xFFD97706),
    );
  }

  /// Custom builder for the SDK product loading phase (before a concrete
  /// reader widget is ready), or `null` to use the SDK default.
  WidgetBuilder? get productLoadingBuilder {
    return switch (_loadingMode) {
      DemoLoadingMode.sdkDefault => null,
      DemoLoadingMode.hidden => (_) => const SizedBox.shrink(),
      DemoLoadingMode.custom => (_) => const _DemoLoadingScreen(
        label: 'Loading product…',
      ),
    };
  }

  /// Custom builder forwarded to the PDF, EPUB, and audio readers for their
  /// own internal loading phase, or `null` to use the SDK default.
  WidgetBuilder? get readerLoadingBuilder {
    return switch (_loadingMode) {
      DemoLoadingMode.sdkDefault => null,
      DemoLoadingMode.hidden => (_) => const SizedBox.shrink(),
      DemoLoadingMode.custom => (_) => const _DemoLoadingScreen(
        label: 'Preparing reader…',
      ),
    };
  }

  AudioReaderConfiguration get audioReaderConfiguration {
    if (_warningMode == DemoWarningMode.defaultThreshold) {
      return const AudioReaderConfiguration();
    }
    return AudioReaderConfiguration(
      warningCalculator: (TimeCreditConsumption c) {
        return switch (_warningMode) {
          DemoWarningMode.disabled => false,
          DemoWarningMode.tenMinutesLeft =>
            c.remaining != null && c.remaining!.inMinutes < 10,
          DemoWarningMode.defaultThreshold => false,
        };
      },
    );
  }

  AudioReaderCallbacks get audioReaderCallbacks {
    return AudioReaderCallbacks(
      onOpenProduct: (book) {
        _addLog(DemoLogKind.reader, 'Audio product navigation for $book.');
      },
      onOpenAuthor: (book, author) {
        _addLog(DemoLogKind.reader, 'Audio author navigation for $book.');
      },
      onPreviewEnded: (book) {
        _addLog(DemoLogKind.reader, 'Audio preview ended for $book.');
      },
      onTimeCreditExhausted: (book) {
        _lastTimeCreditEvent =
            'onTimeCreditExhausted for $book at ${DateTime.now()}';
        _setError('Audio time credit exhausted. Propose a subscription.');
      },
    );
  }

  String get maskedAuthToken {
    final token = _session?.authToken ?? _sdk?.config.authToken ?? '';
    if (token.isEmpty) {
      return 'Not authenticated';
    }
    if (token.length <= 16) {
      return token;
    }
    return '${token.substring(0, 8)}...${token.substring(token.length - 4)}';
  }

  PdfReadingHooks get pdfReadingHooks {
    return PdfReadingHooks(
      onInitialPageResolved: ({required pdf, pageIndex}) {
        _addLog(
          DemoLogKind.reader,
          'Initial page resolved for ${pdf.productId}: ${pageIndex ?? 0}',
        );
      },
      onOpenBook: ({required pdf, required pageCount, required pageIndex}) {
        _addLog(
          DemoLogKind.reader,
          'Opened PDF ${pdf.productId} at page $pageIndex of $pageCount.',
        );
      },
      onPageChanged:
          ({
            required pdf,
            required oldPageIndex,
            required newPageIndex,
            required pageCount,
          }) {
            _addLog(
              DemoLogKind.reader,
              'PDF ${pdf.productId} page changed: $oldPageIndex -> $newPageIndex of $pageCount.',
            );
          },
      onCloseBook: ({required pdf, pageIndex, pageCount}) {
        _addLog(
          DemoLogKind.reader,
          'Closed PDF ${pdf.productId} on page ${pageIndex ?? 0}${pageCount == null ? '' : ' of $pageCount'}.',
        );
      },
      onError: ({pdf, required errorMessage}) {
        _setError(
          pdf == null
              ? 'Reader error: $errorMessage'
              : 'Reader error for ${pdf.productId}: $errorMessage',
        );
      },
      onReaderBackground: ({required pdf}) {
        _addLog(
          DemoLogKind.reader,
          'App backgrounded while reading PDF ${pdf.productId}.',
        );
      },
      onReaderForeground: ({required pdf, required backgroundDuration}) {
        _addLog(
          DemoLogKind.reader,
          'App foregrounded after ${backgroundDuration.inSeconds}s away from PDF ${pdf.productId}.',
        );
      },
    );
  }

  EpubReadingHooks get epubReadingHooks {
    return EpubReadingHooks(
      onOpenBook: ({required book, required initialState, required settings}) {
        _addLog(DemoLogKind.reader, 'Opened EPUB ${book.productId}.');
      },
      onCloseBook: ({required book, lastReadingState}) {
        _addLog(DemoLogKind.reader, 'Closed EPUB ${book.productId}.');
      },
      onError: ({book, required errorMessage}) {
        _setError(
          book == null
              ? 'Reader error: $errorMessage'
              : 'Reader error for ${book.productId}: $errorMessage',
        );
      },
      onReaderBackground: ({required book}) {
        _addLog(
          DemoLogKind.reader,
          'App backgrounded while reading EPUB ${book.productId}.',
        );
      },
      onReaderForeground: ({required book, required backgroundDuration}) {
        _addLog(
          DemoLogKind.reader,
          'App foregrounded after ${backgroundDuration.inSeconds}s away from EPUB ${book.productId}.',
        );
      },
    );
  }

  AudioReadingHooks get audioReadingHooks {
    return AudioReadingHooks(
      onOpenBook: ({required book, required initialState, required settings}) {
        _addLog(DemoLogKind.reader, 'Opened audiobook ${book.productId}.');
      },
      onCloseBook: ({required book, lastReadingState}) {
        _addLog(DemoLogKind.reader, 'Closed audiobook ${book.productId}.');
      },
      onError: ({book, required errorMessage}) {
        _setError(
          book == null
              ? 'Reader error: $errorMessage'
              : 'Reader error for ${book.productId}: $errorMessage',
        );
      },
      onReaderBackground: ({required book}) {
        _addLog(
          DemoLogKind.reader,
          'App backgrounded while reading audiobook ${book.productId}.',
        );
      },
      onReaderForeground: ({required book, required backgroundDuration}) {
        _addLog(
          DemoLogKind.reader,
          'App foregrounded after ${backgroundDuration.inSeconds}s away from audiobook ${book.productId}.',
        );
      },
    );
  }

  Future<void> initialize() async {
    _beginOperation(initializeOperation);
    _clearFeedback(notify: false);

    try {
      if (YouScribeSDK.isInitialized) {
        _sdk = YouScribeSDK.instance;
        _addLog(
          DemoLogKind.lifecycle,
          'Reused an existing YouScribeSDK instance.',
          notify: false,
        );
      } else {
        _sdk = await YouScribeSDK.initialize(
          config: YouScribeConfig(
            authToken: Api.authToken ?? '',
            enableEventDebugPrint: true,
            locale: const Locale('en'),
            onTokenExpired: _handleTokenExpired,
          ),
        );
        _addLog(
          DemoLogKind.lifecycle,
          'Initialized the YouScribe SDK with the demo host configuration.',
          notify: false,
        );
      }

      await _bindSdkStreams();
      await refreshDownloadedFiles(silent: true);
      _statusMessage =
          'SDK ready. The main demo path is product ID -> YouScribeReader.';
    } catch (error) {
      _setError('Failed to initialize the SDK: $error');
    } finally {
      _endOperation(initializeOperation);
    }
  }

  void setCurrentProductId(String value) {
    _currentProductId = value.trim();
    notifyListeners();
  }

  Future<void> signIn({
    required String identifier,
    required String password,
  }) async {
    final trimmedIdentifier = identifier.trim();
    final trimmedPassword = password.trim();

    if (trimmedIdentifier.isEmpty || trimmedPassword.isEmpty) {
      _setError('Identifier and password are required to sign in.');
      return;
    }

    _beginOperation(signInOperation);
    _clearFeedback(notify: false);

    try {
      final token = await Api.signInWithIdentifierAndPassword(
        trimmedIdentifier,
        trimmedPassword,
      );

      _session = DemoSession(
        identifier: trimmedIdentifier,
        password: trimmedPassword,
        authToken: token,
        userId: Api.userId ?? trimmedIdentifier,
      );

      _sdkOrThrow.updateAuthToken(token);
      _statusMessage =
          'Signed in and updated the SDK auth token. The SDK kept its current local scope.';
      _addLog(
        DemoLogKind.auth,
        'Signed in as $trimmedIdentifier.',
        notify: false,
      );

      await refreshDownloadedFiles(silent: true);
    } catch (error) {
      _setError('Sign-in failed: $error');
    } finally {
      _endOperation(signInOperation);
    }
  }

  Future<void> signOut() async {
    _beginOperation(signOutOperation);
    _clearFeedback(notify: false);

    try {
      await Api.signOut();

      _sdkOrThrow.updateAuthToken('');
      _session = null;
      _isFileAvailable = null;
      _currentProductFile = null;
      _statusMessage =
          'Signed out. The SDK auth token was cleared and the local scope was left unchanged.';
      _addLog(
        DemoLogKind.auth,
        'Cleared the host session and removed the SDK auth token.',
        notify: false,
      );

      await refreshDownloadedFiles(silent: true);
    } catch (error) {
      _setError('Sign-out failed: $error');
    } finally {
      _endOperation(signOutOperation);
    }
  }

  Future<void> checkAvailability(String productId) async {
    final normalizedProductId = _requireProductId(productId);
    if (normalizedProductId == null) {
      return;
    }

    _beginOperation(availabilityOperation);
    _clearFeedback(notify: false);

    try {
      _currentProductId = normalizedProductId;
      _isFileAvailable = await _sdkOrThrow.isFileAvailable(
        productId: normalizedProductId,
      );
      _currentProductFile = await _sdkOrThrow.getProductFile(
        normalizedProductId,
      );
      _statusMessage = _isFileAvailable == true
          ? 'The product file is already available locally.'
          : 'The product file is not available locally yet.';
      _addLog(
        DemoLogKind.download,
        'isFileAvailable($normalizedProductId) -> $_isFileAvailable',
        notify: false,
      );
    } catch (error) {
      _setError('Failed to check file availability: $error');
    } finally {
      _endOperation(availabilityOperation);
    }
  }

  Future<void> readProduct(String productId) async {
    final normalizedProductId = _requireProductId(productId);
    if (normalizedProductId == null) {
      return;
    }

    _beginOperation(readProductOperation);
    _clearFeedback(notify: false);

    try {
      _currentProductId = normalizedProductId;
      final isAvailable = await _sdkOrThrow.readProduct(normalizedProductId);
      _isFileAvailable = isAvailable;
      _currentProductFile = await _sdkOrThrow.getProductFile(
        normalizedProductId,
      );
      _statusMessage = isAvailable
          ? 'readProduct() resolved a locally available file.'
          : 'readProduct() reports that the file still needs to be downloaded.';
      _addLog(
        DemoLogKind.download,
        'readProduct($normalizedProductId) -> $isAvailable',
        notify: false,
      );
    } on TimeCreditExhaustedError catch (error) {
      _lastTimeCreditEvent =
          'readProduct() threw TimeCreditExhaustedError at ${DateTime.now()}';
      _setError(
        'Audio time credit exhausted for $normalizedProductId: ${error.message}',
      );
    } catch (error) {
      _setError('Failed to call readProduct(): $error');
    } finally {
      _endOperation(readProductOperation);
    }
  }

  Future<void> startDownload({
    required String productId,
    required bool temporary,
  }) async {
    final normalizedProductId = _requireProductId(productId);
    if (normalizedProductId == null) {
      return;
    }

    _beginOperation(downloadOperation);
    _clearFeedback(notify: false);

    try {
      _currentProductId = normalizedProductId;
      final task = await _sdkOrThrow.download(
        productId: normalizedProductId,
        temporary: temporary,
      );

      await _attachTrackedDownload(task);
      _statusMessage = temporary
          ? 'Started a temporary download for $normalizedProductId.'
          : 'Started a cached download for $normalizedProductId.';
      _addLog(
        DemoLogKind.download,
        'Started ${temporary ? 'temporary' : 'persistent'} download for $normalizedProductId.',
        notify: false,
      );

      unawaited(_watchTrackedCompletion(task));
    } catch (error) {
      _setError('Failed to start the download: $error');
    } finally {
      _endOperation(downloadOperation);
    }
  }

  Future<void> trackDownload(String productId) async {
    final normalizedProductId = _requireProductId(productId);
    if (normalizedProductId == null) {
      return;
    }

    _beginOperation(trackDownloadOperation);
    _clearFeedback(notify: false);

    try {
      _currentProductId = normalizedProductId;
      final task = await _sdkOrThrow.trackDownload(
        productId: normalizedProductId,
      );

      if (task == null) {
        _statusMessage =
            'No active download exists for product $normalizedProductId.';
        _trackedSnapshot = null;
        _trackedProgress = null;
        return;
      }

      await _attachTrackedDownload(task);
      _statusMessage =
          'Attached to the active download for $normalizedProductId.';
      _addLog(
        DemoLogKind.download,
        'Attached to an existing download for $normalizedProductId.',
        notify: false,
      );
      unawaited(_watchTrackedCompletion(task));
    } catch (error) {
      _setError('Failed to track the active download: $error');
    } finally {
      _endOperation(trackDownloadOperation);
    }
  }

  Future<void> cancelTrackedDownload() async {
    final task = _trackedDownloadTask;
    if (task == null) {
      _setError('There is no tracked download to cancel.');
      return;
    }

    _clearFeedback(notify: false);

    try {
      await task.cancel();
      _statusMessage = 'Cancelled the tracked download task.';
      _addLog(
        DemoLogKind.download,
        'Cancelled the tracked download task for ${task.productId}.',
      );
    } catch (error) {
      _setError('Failed to cancel the tracked download: $error');
    }
  }

  Future<void> stopDownload(String productId) async {
    final normalizedProductId = _requireProductId(productId);
    if (normalizedProductId == null) {
      return;
    }

    _beginOperation(stopDownloadOperation);
    _clearFeedback(notify: false);

    try {
      await _sdkOrThrow.stopDownload(normalizedProductId);
      _statusMessage =
          'Requested download cancellation for $normalizedProductId.';
      _addLog(
        DemoLogKind.download,
        'Called stopDownload($normalizedProductId).',
        notify: false,
      );
    } catch (error) {
      _setError('Failed to stop the download: $error');
    } finally {
      _endOperation(stopDownloadOperation);
    }
  }

  Future<void> refreshDownloadedFiles({bool silent = false}) async {
    _beginOperation(refreshFilesOperation);
    if (!silent) {
      _clearFeedback(notify: false);
    }

    try {
      _downloadedFiles = await _loadDownloadedFilesForCurrentScope();

      if (_currentProductId.isNotEmpty) {
        _currentProductFile = await _sdkOrThrow.getProductFile(
          _currentProductId,
        );
      }

      if (!silent) {
        _statusMessage =
            'Loaded ${_downloadedFiles.length} downloaded file(s).';
      }
    } catch (error) {
      _setError('Failed to load downloaded files: $error');
    } finally {
      _endOperation(refreshFilesOperation);
    }
  }

  Future<void> refreshProductFile(String productId) async {
    final normalizedProductId = _requireProductId(productId);
    if (normalizedProductId == null) {
      return;
    }

    try {
      _currentProductId = normalizedProductId;
      _currentProductFile = await _sdkOrThrow.getProductFile(
        normalizedProductId,
      );
      notifyListeners();
    } catch (error) {
      _setError('Failed to resolve the local product file: $error');
    }
  }

  Future<void> deleteFile(String productId) async {
    _beginOperation(deleteFileOperation);
    _clearFeedback(notify: false);

    try {
      await _sdkOrThrow.deleteFile(productId: productId);
      if (_currentProductFile?.product.id == productId) {
        _currentProductFile = null;
      }
      _statusMessage = 'Deleted the local file for product $productId.';
      _addLog(
        DemoLogKind.download,
        'Deleted the cached file for $productId.',
        notify: false,
      );
      await refreshDownloadedFiles(silent: true);
    } catch (error) {
      _setError('Failed to delete the local file: $error');
    } finally {
      _endOperation(deleteFileOperation);
    }
  }

  void clearLogs() {
    _logs.clear();
    _statusMessage = 'Cleared the in-app event log.';
    _errorMessage = null;
    notifyListeners();
  }

  @override
  void dispose() {
    unawaited(_eventsSubscription?.cancel());
    unawaited(_activeDownloadsSubscription?.cancel());
    unawaited(_trackedSnapshotSubscription?.cancel());
    unawaited(_trackedProgressSubscription?.cancel());
    unawaited(_trackedDownloadTask?.dispose());
    unawaited(_sdk?.dispose());
    super.dispose();
  }

  Future<void> _bindSdkStreams() async {
    await _eventsSubscription?.cancel();
    await _activeDownloadsSubscription?.cancel();

    _eventsSubscription = _sdkOrThrow.events.listen((event) {
      final kind = switch (event) {
        SdkErrorEvent() => DemoLogKind.error,
        DownloadStartedEvent() ||
        DownloadProgressEvent() ||
        DownloadCompletedEvent() ||
        DownloadFailedEvent() => DemoLogKind.download,
        ReaderOpenedEvent() ||
        ReaderClosedEvent() ||
        ReaderBackgroundEvent() ||
        ReaderForegroundEvent() => DemoLogKind.reader,
        _ => DemoLogKind.sdk,
      };

      _addLog(kind, event.toString());
    });

    _activeDownloadsSubscription = _sdkOrThrow.watchActiveDownloads().listen((
      snapshots,
    ) {
      _activeDownloads = snapshots;
      notifyListeners();
    });
  }

  Future<void> _attachTrackedDownload(DownloadTask task) async {
    await _trackedSnapshotSubscription?.cancel();
    await _trackedProgressSubscription?.cancel();
    await _trackedDownloadTask?.dispose();

    _trackedDownloadTask = task;
    _trackedSnapshot = task.snapshot;
    _trackedProgress = task.snapshot.progress;

    _trackedSnapshotSubscription = task.snapshotStream.listen((snapshot) async {
      _trackedSnapshot = snapshot;
      _trackedProgress = snapshot.progress ?? _trackedProgress;
      if (snapshot.isTerminal) {
        await refreshDownloadedFiles(silent: true);
      }
      notifyListeners();
    });

    _trackedProgressSubscription = task.progressStream.listen((progress) {
      _trackedProgress = progress;
      notifyListeners();
    });

    notifyListeners();
  }

  Future<void> _watchTrackedCompletion(DownloadTask task) async {
    try {
      final file = await task.completed;
      _currentProductFile = file;
      _statusMessage = 'Download completed for ${file.product.title}.';
      _addLog(
        DemoLogKind.download,
        'The download for ${file.product.id} completed and exposed ${file.metadata.fileType.name}.',
      );
      await refreshDownloadedFiles(silent: true);
    } catch (error) {
      _addLog(DemoLogKind.error, 'Tracked download completion failed: $error');
    }
  }

  Future<void> _handleTokenExpired() async {
    if (_isRefreshingToken) {
      return;
    }

    final session = _session;
    if (session == null) {
      _addLog(
        DemoLogKind.error,
        'Received an SDK token-expired callback with no host session to refresh.',
      );
      return;
    }

    _isRefreshingToken = true;
    notifyListeners();

    try {
      final refreshedToken = await Api.signInWithIdentifierAndPassword(
        session.identifier,
        session.password,
      );

      _session = session.copyWith(authToken: refreshedToken);
      _sdkOrThrow.updateAuthToken(refreshedToken);
      _statusMessage = 'Refreshed the authentication token from the host app.';
      _addLog(
        DemoLogKind.auth,
        'The SDK requested a token refresh and the host app provided a new token.',
        notify: false,
      );
    } catch (error) {
      _setError('Token refresh failed: $error');
    } finally {
      _isRefreshingToken = false;
      notifyListeners();
    }
  }

  YouScribeSDK get _sdkOrThrow {
    final sdk = _sdk;
    if (sdk == null) {
      throw StateError('The YouScribe SDK is not initialized yet.');
    }
    return sdk;
  }

  String? _requireProductId(String productId) {
    final normalizedProductId = productId.trim();
    if (normalizedProductId.isEmpty) {
      _setError('Enter a product ID before calling the SDK.');
      return null;
    }
    return normalizedProductId;
  }

  Future<List<ProductFile>> _loadDownloadedFilesForCurrentScope() async {
    return _sortDownloadedFiles(await _sdkOrThrow.getDownloadedFiles());
  }

  List<ProductFile> _sortDownloadedFiles(List<ProductFile> files) {
    final sortedFiles = List<ProductFile>.of(files);
    sortedFiles.sort((left, right) {
      final leftDate =
          left.metadata.downloadedAt ?? DateTime.fromMillisecondsSinceEpoch(0);
      final rightDate =
          right.metadata.downloadedAt ?? DateTime.fromMillisecondsSinceEpoch(0);
      return rightDate.compareTo(leftDate);
    });
    return sortedFiles;
  }

  void _beginOperation(String operation) {
    _busyOperations.add(operation);
    notifyListeners();
  }

  void _endOperation(String operation) {
    _busyOperations.remove(operation);
    notifyListeners();
  }

  void _clearFeedback({bool notify = true}) {
    _statusMessage = null;
    _errorMessage = null;
    if (notify) {
      notifyListeners();
    }
  }

  void _setError(String message) {
    _statusMessage = null;
    _errorMessage = message;
    _addLog(DemoLogKind.error, message, notify: false);
    notifyListeners();
  }

  void _addLog(DemoLogKind kind, String message, {bool notify = true}) {
    _logs.insert(
      0,
      DemoLogEntry(timestamp: DateTime.now(), kind: kind, message: message),
    );

    if (_logs.length > _maxLogEntries) {
      _logs.removeRange(_maxLogEntries, _logs.length);
    }

    if (notify) {
      notifyListeners();
    }
  }
}

/// Identifiable placeholder used by [DemoController.productLoadingBuilder]
/// and [DemoController.readerLoadingBuilder] when the "Custom builder"
/// loading mode is selected, so the two loading phases stay visually
/// distinguishable during the demo.
class _DemoLoadingScreen extends StatelessWidget {
  const _DemoLoadingScreen({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: const Color(0xFF0C6E78),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            const CircularProgressIndicator(color: Colors.white),
            const SizedBox(height: 16),
            Text(
              label,
              style: const TextStyle(color: Colors.white, fontSize: 16),
            ),
          ],
        ),
      ),
    );
  }
}
