import 'package:flutter/material.dart';
import 'package:youscribe_sdk/youscribe_sdk.dart';
import 'package:youscribe_sdk_example/src/app/demo_controller.dart';
import 'package:youscribe_sdk_example/src/app/demo_models.dart';

class DemoPage extends StatefulWidget {
  const DemoPage({required this.controller, super.key});

  final DemoController controller;

  @override
  State<DemoPage> createState() => _DemoPageState();
}

class _DemoPageState extends State<DemoPage> {
  late final TextEditingController _identifierController;
  late final TextEditingController _passwordController;
  late final TextEditingController _productIdController;

  @override
  void initState() {
    super.initState();
    _identifierController = TextEditingController();
    _passwordController = TextEditingController();
    _productIdController = TextEditingController(
      text: widget.controller.currentProductId,
    );
  }

  @override
  void dispose() {
    _identifierController.dispose();
    _passwordController.dispose();
    _productIdController.dispose();
    widget.controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final controller = widget.controller;

        return Scaffold(
          appBar: AppBar(
            title: const Text('YouScribe SDK Example'),
            actions: <Widget>[
              IconButton(
                tooltip: 'Refresh downloaded files',
                onPressed:
                    controller.isOperationRunning(
                      DemoController.refreshFilesOperation,
                    )
                    ? null
                    : () => controller.refreshDownloadedFiles(),
                icon: const Icon(Icons.refresh_rounded),
              ),
            ],
          ),
          body: SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final cardWidth = constraints.maxWidth >= 1180
                    ? (constraints.maxWidth - 48) / 2
                    : constraints.maxWidth;

                return SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      _HeroHeader(controller: controller),
                      const SizedBox(height: 16),
                      Wrap(
                        spacing: 16,
                        runSpacing: 16,
                        children: <Widget>[
                          SizedBox(
                            width: cardWidth,
                            child: _OverviewSection(controller: controller),
                          ),
                          SizedBox(
                            width: cardWidth,
                            child: _AuthenticationSection(
                              controller: controller,
                              identifierController: _identifierController,
                              passwordController: _passwordController,
                            ),
                          ),
                          SizedBox(
                            width: cardWidth,
                            child: _ReaderJourneySection(
                              controller: controller,
                              productIdController: _productIdController,
                              onOpenReader: _openReader,
                            ),
                          ),
                          SizedBox(
                            width: cardWidth,
                            child: _ReaderThemingSection(controller: controller),
                          ),
                          SizedBox(
                            width: cardWidth,
                            child: _LoadingScreensSection(controller: controller),
                          ),
                          SizedBox(
                            width: cardWidth,
                            child: _ProgrammaticActionsSection(
                              controller: controller,
                            ),
                          ),
                          SizedBox(
                            width: cardWidth,
                            child: _TrackedDownloadSection(
                              controller: controller,
                              onTrackActiveDownload: _trackActiveDownload,
                            ),
                          ),
                          SizedBox(
                            width: cardWidth,
                            child: _DownloadedFilesSection(
                              controller: controller,
                              onOpenReader: _openReaderForProduct,
                            ),
                          ),
                          SizedBox(
                            width: cardWidth,
                            child: _TimeCreditSection(controller: controller),
                          ),
                          SizedBox(
                            width: cardWidth,
                            child: _EventLogSection(controller: controller),
                          ),
                        ],
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        );
      },
    );
  }

  Future<void> _openReader() async {
    final productId = _productIdController.text.trim();
    widget.controller.setCurrentProductId(productId);

    if (productId.isEmpty) {
      await widget.controller.checkAvailability(productId);
      return;
    }

    final controller = widget.controller;

    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => YouScribeReader(
          productId: productId,
          pdfReadingHooks: controller.pdfReadingHooks,
          epubReadingHooks: controller.epubReadingHooks,
          audioReadingHooks: controller.audioReadingHooks,
          theme: controller.readerTheme,
          audioReaderTheme: controller.audioReaderTheme,
          productLoadingBuilder: controller.productLoadingBuilder,
          readerLoadingBuilder: controller.readerLoadingBuilder,
          audioReaderConfiguration: controller.audioReaderConfiguration,
          audioReaderCallbacks: controller.audioReaderCallbacks,
        ),
      ),
    );

    if (!mounted) {
      return;
    }

    await widget.controller.checkAvailability(productId);
  }

  Future<void> _openReaderForProduct(String productId) async {
    _productIdController.text = productId;
    await _openReader();
  }

  Future<void> _trackActiveDownload(String productId) async {
    _productIdController.text = productId;
    widget.controller.setCurrentProductId(productId);
    await widget.controller.trackDownload(productId);
  }
}

class _HeroHeader extends StatelessWidget {
  const _HeroHeader({required this.controller});

  final DemoController controller;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(32),
        gradient: const LinearGradient(
          colors: <Color>[Color(0xFFDFF5F1), Color(0xFFFDEFD8)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        border: Border.all(color: const Color(0xFFC7D9D1)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            'Reader-first SDK demo',
            style: theme.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.w700,
              color: const Color(0xFF122023),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Start with the simplest host-app flow: authenticate, enter a product ID, and open YouScribeReader. The reader itself adapts to the product: PDF, EPUB, or audio. The lower sections then expose the programmatic APIs with enough context to understand when you would use them instead of the default reader flow.',
            style: theme.textTheme.bodyLarge?.copyWith(
              color: const Color(0xFF2E4347),
              height: 1.4,
            ),
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: <Widget>[
              _StatusPill(
                label: controller.isSdkReady ? 'SDK ready' : 'SDK not ready',
                icon: controller.isSdkReady
                    ? Icons.check_circle_outline_rounded
                    : Icons.error_outline_rounded,
              ),
              _StatusPill(
                label: controller.session == null
                    ? 'Host auth missing'
                    : 'Host auth active',
                icon: controller.session == null
                    ? Icons.lock_outline_rounded
                    : Icons.verified_user_outlined,
              ),
              _StatusPill(
                label: controller.isRefreshingToken
                    ? 'Refreshing token'
                    : 'Token refresh idle',
                icon: Icons.autorenew_rounded,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _OverviewSection extends StatelessWidget {
  const _OverviewSection({required this.controller});

  final DemoController controller;

  @override
  Widget build(BuildContext context) {
    final config = controller.sdkConfig;

    return _SectionCard(
      title: 'SDK status',
      subtitle:
          'A compact summary of the host auth state, the current SDK configuration, and the latest feedback emitted by the demo controller.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          _InfoLine(label: 'Auth token', value: controller.maskedAuthToken),
          _InfoLine(
            label: 'SDK scope',
            value: controller.localDataDiscriminator,
          ),
          _InfoLine(
            label: 'API base URL',
            value: config?.apiBaseUrl ?? 'SDK not initialized',
          ),
          _InfoLine(
            label: 'Audio base URL',
            value: config?.audioStreamingBaseUrl ?? 'SDK not initialized',
          ),
          _InfoLine(
            label: 'Event debug print',
            value: config == null
                ? 'Unavailable'
                : config.enableEventDebugPrint.toString(),
          ),
          const SizedBox(height: 16),
          if (controller.statusMessage != null)
            _FeedbackBanner(
              color: const Color(0xFFE6F6EC),
              icon: Icons.check_circle_outline_rounded,
              message: controller.statusMessage!,
            ),
          if (controller.statusMessage != null &&
              controller.errorMessage != null)
            const SizedBox(height: 12),
          if (controller.errorMessage != null)
            _FeedbackBanner(
              color: const Color(0xFFFBE6E5),
              icon: Icons.error_outline_rounded,
              message: controller.errorMessage!,
            ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: <Widget>[
              FilledButton.icon(
                onPressed:
                    controller.isOperationRunning(
                      DemoController.refreshFilesOperation,
                    )
                    ? null
                    : () => controller.refreshDownloadedFiles(),
                icon: const Icon(Icons.folder_open_outlined),
                label: const Text('Refresh cache'),
              ),
              OutlinedButton.icon(
                onPressed: controller.logs.isEmpty
                    ? null
                    : controller.clearLogs,
                icon: const Icon(Icons.delete_sweep_outlined),
                label: const Text('Clear log'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _AuthenticationSection extends StatelessWidget {
  const _AuthenticationSection({
    required this.controller,
    required this.identifierController,
    required this.passwordController,
  });

  final DemoController controller;
  final TextEditingController identifierController;
  final TextEditingController passwordController;

  @override
  Widget build(BuildContext context) {
    final session = controller.session;

    return _SectionCard(
      title: 'Authentication',
      subtitle:
          'The SDK does not own sign-in. This demo authenticates against the public API with api.dart, then only updates the SDK auth token. The local discriminator is intentionally left outside the login flow.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          TextField(
            controller: identifierController,
            decoration: const InputDecoration(
              labelText: 'Identifier',
              hintText: 'email, username, or account identifier',
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: passwordController,
            obscureText: true,
            autofillHints: const <String>[AutofillHints.password],
            decoration: const InputDecoration(labelText: 'Password'),
          ),
          const SizedBox(height: 12),
          Text(
            'For the demo, the password remains in memory so onTokenExpired can re-authenticate through the same host flow. Replace that with your own secure refresh-token strategy in production.',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: const Color(0xFF5B6C70),
              height: 1.4,
            ),
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: <Widget>[
              FilledButton.icon(
                onPressed:
                    controller.isOperationRunning(
                      DemoController.signInOperation,
                    )
                    ? null
                    : () => controller.signIn(
                        identifier: identifierController.text,
                        password: passwordController.text,
                      ),
                icon: const Icon(Icons.login_rounded),
                label: Text(
                  controller.isOperationRunning(DemoController.signInOperation)
                      ? 'Signing in...'
                      : 'Sign in',
                ),
              ),
              OutlinedButton.icon(
                onPressed:
                    session == null ||
                        controller.isOperationRunning(
                          DemoController.signOutOperation,
                        )
                    ? null
                    : () => controller.signOut(),
                icon: const Icon(Icons.logout_rounded),
                label: const Text('Sign out'),
              ),
            ],
          ),
          if (session != null) ...<Widget>[
            const SizedBox(height: 16),
            _InfoLine(label: 'Signed-in identifier', value: session.identifier),
            _InfoLine(label: 'User ID', value: session.userId),
          ],
        ],
      ),
    );
  }
}

class _ReaderJourneySection extends StatelessWidget {
  const _ReaderJourneySection({
    required this.controller,
    required this.productIdController,
    required this.onOpenReader,
  });

  final DemoController controller;
  final TextEditingController productIdController;
  final Future<void> Function() onOpenReader;

  @override
  Widget build(BuildContext context) {
    final file = controller.currentProductFile;
    final availability = switch (controller.isFileAvailable) {
      true => 'Available locally',
      false => 'Not available locally',
      null => 'Unknown',
    };

    return _SectionCard(
      title: 'Simple reader flow',
      subtitle:
          'This is the recommended integration path for most host apps: enter a product ID and open YouScribeReader. The SDK then decides whether it can reuse a local file, download temporarily, or stream before launching the reader.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          TextField(
            controller: productIdController,
            decoration: const InputDecoration(
              labelText: 'Product ID',
              hintText: '123456',
            ),
            onChanged: controller.setCurrentProductId,
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: onOpenReader,
            icon: const Icon(Icons.menu_book_outlined),
            label: const Text('Open with YouScribeReader'),
          ),
          const SizedBox(height: 16),
          const _ReaderStep(
            icon: Icons.looks_one_rounded,
            message:
                'Enter a product ID that the authenticated account can access.',
          ),
          const SizedBox(height: 10),
          const _ReaderStep(
            icon: Icons.looks_two_rounded,
            message: 'Navigate directly to YouScribeReader from the host app.',
          ),
          const SizedBox(height: 10),
          const _ReaderStep(
            icon: Icons.looks_3_rounded,
            message:
                'Let the SDK handle availability checks, temporary download or streaming, and the final reader launch.',
          ),
          const SizedBox(height: 20),
          Text(
            'Current SDK view of this product',
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 12),
          _InfoLine(label: 'Local availability', value: availability),
          if (file != null) ...<Widget>[
            _InfoLine(label: 'Resolved title', value: file.product.title),
            _InfoLine(label: 'File type', value: file.metadata.fileType.name),
            _InfoLine(
              label: 'Stored URI',
              value: file.metadata.uri?.toString() ?? 'No URI available',
            ),
            _InfoLine(
              label: 'Temporary',
              value: file.metadata.isTemporarily.toString(),
            ),
          ],
        ],
      ),
    );
  }
}

class _ReaderThemingSection extends StatelessWidget {
  const _ReaderThemingSection({required this.controller});

  final DemoController controller;

  @override
  Widget build(BuildContext context) {
    final theme = controller.readerTheme;
    final audioOverride = controller.audioReaderTheme;

    return _SectionCard(
      title: 'Reader theming',
      subtitle:
          'YouScribeReader accepts a shared theme for coherent defaults across the PDF, EPUB, and audio readers, plus optional per-reader overrides. Priority: reader-specific theme (e.g. audioReaderTheme) > shared theme > SDK default.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          SegmentedButton<DemoReaderThemePreset>(
            segments: DemoReaderThemePreset.values
                .map(
                  (preset) => ButtonSegment<DemoReaderThemePreset>(
                    value: preset,
                    label: Text(preset.label),
                  ),
                )
                .toList(),
            selected: <DemoReaderThemePreset>{controller.themePreset},
            onSelectionChanged: (selection) =>
                controller.setThemePreset(selection.first),
          ),
          const SizedBox(height: 12),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Override the audio reader theme'),
            subtitle: const Text(
              'Sets audioReaderTheme explicitly, so only the audio reader deviates from the shared theme.',
            ),
            value: controller.overrideAudioTheme,
            onChanged: controller.setOverrideAudioTheme,
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: <Widget>[
              _ColorSwatch(label: 'Background', color: theme.backgroundColor),
              _ColorSwatch(label: 'Accent', color: theme.accentColor),
              _ColorSwatch(label: 'Text', color: theme.textColor),
              if (audioOverride != null)
                _ColorSwatch(
                  label: 'Audio primary (override)',
                  color: audioOverride.primaryColor,
                ),
            ],
          ),
          const SizedBox(height: 8),
          _InfoLine(label: 'Back button label', value: theme.backButtonLabel),
        ],
      ),
    );
  }
}

class _ColorSwatch extends StatelessWidget {
  const _ColorSwatch({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Container(
          width: 18,
          height: 18,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
            border: Border.all(color: const Color(0xFFD8E0DD)),
          ),
        ),
        const SizedBox(width: 8),
        Text(label, style: Theme.of(context).textTheme.bodySmall),
      ],
    );
  }
}

class _LoadingScreensSection extends StatelessWidget {
  const _LoadingScreensSection({required this.controller});

  final DemoController controller;

  @override
  Widget build(BuildContext context) {
    return _SectionCard(
      title: 'Loading screens',
      subtitle:
          'YouScribeReader distinguishes two loading phases: productLoadingBuilder covers the SDK loading step before a concrete reader is ready, while readerLoadingBuilder is forwarded to the PDF, EPUB, and audio readers for their own internal loading step. Both can be replaced or hidden entirely.',
      child: SegmentedButton<DemoLoadingMode>(
        segments: DemoLoadingMode.values
            .map(
              (mode) => ButtonSegment<DemoLoadingMode>(
                value: mode,
                label: Text(mode.label),
              ),
            )
            .toList(),
        selected: <DemoLoadingMode>{controller.loadingMode},
        onSelectionChanged: (selection) =>
            controller.setLoadingMode(selection.first),
      ),
    );
  }
}

class _TimeCreditSection extends StatelessWidget {
  const _TimeCreditSection({required this.controller});

  final DemoController controller;

  @override
  Widget build(BuildContext context) {
    return _SectionCard(
      title: 'Audio time credit',
      subtitle:
          'For remote-streamed audiobooks, the SDK checks the time credit on reader open (blocking dialog if exhausted, non-blocking warning above the threshold below) and again on play after a pause of an hour or more. If the time-credit API is unreachable, the SDK fails open and playback stays allowed.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            'Warning threshold (AudioReaderConfiguration.warningCalculator)',
            style: Theme.of(
              context,
            ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 10),
          SegmentedButton<DemoWarningMode>(
            segments: DemoWarningMode.values
                .map(
                  (mode) => ButtonSegment<DemoWarningMode>(
                    value: mode,
                    label: Text(mode.label),
                  ),
                )
                .toList(),
            selected: <DemoWarningMode>{controller.warningMode},
            onSelectionChanged: (selection) =>
                controller.setWarningMode(selection.first),
          ),
          const SizedBox(height: 16),
          _InfoLine(
            label: 'Last credit event',
            value: controller.lastTimeCreditEvent ?? 'None observed yet.',
          ),
        ],
      ),
    );
  }
}

class _ProgrammaticActionsSection extends StatelessWidget {
  const _ProgrammaticActionsSection({required this.controller});

  final DemoController controller;

  @override
  Widget build(BuildContext context) {
    final effectiveProductId = controller.currentProductId.isEmpty
        ? 'Use the product ID field from the simple reader flow card.'
        : controller.currentProductId;

    return _SectionCard(
      title: 'Programmatic actions',
      subtitle:
          'These controls expose the lower-level SDK APIs. Keep them when your host app needs more orchestration than the default reader flow.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          _InfoLine(label: 'Current product ID', value: effectiveProductId),
          const SizedBox(height: 8),
          _ActionDocTile(
            title: 'Check local availability',
            description:
                'Calls isFileAvailable(productId: ...) and getProductFile(...) when the host app wants to inspect cache state before opening the reader.',
            child: OutlinedButton.icon(
              onPressed:
                  controller.isOperationRunning(
                    DemoController.availabilityOperation,
                  )
                  ? null
                  : () => controller.checkAvailability(
                      controller.currentProductId,
                    ),
              icon: const Icon(Icons.search_rounded),
              label: const Text('Check availability'),
            ),
          ),
          const SizedBox(height: 12),
          _ActionDocTile(
            title: 'Call readProduct()',
            description:
                'Calls readProduct(productId). This is useful when the host app wants to preflight a product state before deciding how to navigate.',
            child: OutlinedButton.icon(
              onPressed:
                  controller.isOperationRunning(
                    DemoController.readProductOperation,
                  )
                  ? null
                  : () => controller.readProduct(controller.currentProductId),
              icon: const Icon(Icons.auto_stories_outlined),
              label: const Text('Call readProduct()'),
            ),
          ),
          const SizedBox(height: 12),
          _ActionDocTile(
            title: 'Start a download explicitly',
            description:
                'Uses download(productId: ...) when the host app wants to pre-download content before opening the reader. The persistent variant keeps the file in cache; the temporary variant asks the SDK for an ephemeral file.',
            child: Wrap(
              spacing: 12,
              runSpacing: 12,
              children: <Widget>[
                OutlinedButton.icon(
                  onPressed:
                      controller.isOperationRunning(
                        DemoController.downloadOperation,
                      )
                      ? null
                      : () => controller.startDownload(
                          productId: controller.currentProductId,
                          temporary: false,
                        ),
                  icon: const Icon(Icons.download_for_offline_outlined),
                  label: const Text('Download'),
                ),
                OutlinedButton.icon(
                  onPressed:
                      controller.isOperationRunning(
                        DemoController.downloadOperation,
                      )
                      ? null
                      : () => controller.startDownload(
                          productId: controller.currentProductId,
                          temporary: true,
                        ),
                  icon: const Icon(Icons.bolt_rounded),
                  label: const Text('Temporary download'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          _ActionDocTile(
            title: 'Attach to or stop an existing task',
            description:
                'trackDownload(productId: ...) reconnects the host UI to a running task. DownloadTask.cancel() cancels the currently attached task, while stopDownload(productId) asks the SDK to stop a download by product ID.',
            child: Wrap(
              spacing: 12,
              runSpacing: 12,
              children: <Widget>[
                OutlinedButton.icon(
                  onPressed:
                      controller.isOperationRunning(
                        DemoController.trackDownloadOperation,
                      )
                      ? null
                      : () => controller.trackDownload(
                          controller.currentProductId,
                        ),
                  icon: const Icon(Icons.link_rounded),
                  label: const Text('Track existing download'),
                ),
                OutlinedButton.icon(
                  onPressed: controller.trackedSnapshot == null
                      ? null
                      : controller.cancelTrackedDownload,
                  icon: const Icon(Icons.cancel_outlined),
                  label: const Text('Cancel tracked task'),
                ),
                OutlinedButton.icon(
                  onPressed:
                      controller.isOperationRunning(
                        DemoController.stopDownloadOperation,
                      )
                      ? null
                      : () => controller.stopDownload(
                          controller.currentProductId,
                        ),
                  icon: const Icon(Icons.stop_circle_outlined),
                  label: const Text('Stop download'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _TrackedDownloadSection extends StatelessWidget {
  const _TrackedDownloadSection({
    required this.controller,
    required this.onTrackActiveDownload,
  });

  final DemoController controller;
  final Future<void> Function(String productId) onTrackActiveDownload;

  @override
  Widget build(BuildContext context) {
    final trackedSnapshot = controller.trackedSnapshot;
    final trackedProgress = controller.trackedProgress;

    return _SectionCard(
      title: 'Download monitoring',
      subtitle:
          'The upper block surfaces the currently attached DownloadTask using its snapshot and progress streams. The lower block mirrors watchActiveDownloads() so you can reconnect to any in-flight transfer.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          if (trackedSnapshot == null)
            const Text('No DownloadTask is currently attached.')
          else
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                _InfoLine(
                  label: 'Tracked product',
                  value: trackedSnapshot.productId,
                ),
                _InfoLine(label: 'Status', value: trackedSnapshot.status.name),
                _InfoLine(
                  label: 'Progress',
                  value: _formatProgress(
                    trackedProgress ?? trackedSnapshot.progress,
                  ),
                ),
                _InfoLine(
                  label: 'Temporary download',
                  value: trackedSnapshot.isTemporary.toString(),
                ),
                const SizedBox(height: 12),
                LinearProgressIndicator(
                  value: trackedSnapshot.isInProgress
                      ? trackedProgress ?? trackedSnapshot.progress
                      : trackedSnapshot.status.name == 'completed'
                      ? 1
                      : null,
                  minHeight: 8,
                  borderRadius: BorderRadius.circular(999),
                ),
              ],
            ),
          const SizedBox(height: 20),
          Text(
            'Active downloads',
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 12),
          if (controller.activeDownloads.isEmpty)
            const Text('watchActiveDownloads() has no active task right now.')
          else
            Column(
              children: controller.activeDownloads
                  .map(
                    (snapshot) => Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: _DownloadSnapshotTile(
                        snapshot: snapshot,
                        onTrack: () =>
                            onTrackActiveDownload(snapshot.productId),
                      ),
                    ),
                  )
                  .toList(),
            ),
        ],
      ),
    );
  }
}

class _DownloadedFilesSection extends StatelessWidget {
  const _DownloadedFilesSection({
    required this.controller,
    required this.onOpenReader,
  });

  final DemoController controller;
  final Future<void> Function(String productId) onOpenReader;

  @override
  Widget build(BuildContext context) {
    return _SectionCard(
      title: 'Downloaded files',
      subtitle:
          'This section shows getDownloadedFiles() in the current SDK scope and lets the host app open or delete the cached files it already owns.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            'Current SDK scope',
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          Text(
            'These files come from getDownloadedFiles() in the scope currently managed by the SDK.',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: const Color(0xFF5B6C70),
              height: 1.45,
            ),
          ),
          const SizedBox(height: 12),
          _InfoLine(
            label: 'Active SDK scope',
            value: controller.localDataDiscriminator,
          ),
          if (controller.downloadedFiles.isEmpty)
            const Padding(
              padding: EdgeInsets.only(top: 4),
              child: Text(
                'No local files were found in the current SDK scope.',
              ),
            )
          else
            Column(
              children: controller.downloadedFiles
                  .map(
                    (file) => Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: _DownloadedFileTile(
                        file: file,
                        onDelete:
                            controller.isOperationRunning(
                              DemoController.deleteFileOperation,
                            )
                            ? null
                            : () => controller.deleteFile(file.product.id),
                        onOpenReader: () => onOpenReader(file.product.id),
                      ),
                    ),
                  )
                  .toList(),
            ),
        ],
      ),
    );
  }
}

class _EventLogSection extends StatelessWidget {
  const _EventLogSection({required this.controller});

  final DemoController controller;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return _SectionCard(
      title: 'Event log',
      subtitle:
          'A merged host-side timeline. It contains authentication events, token refreshes, download states, reader hooks, and the SDK events stream.',
      child: controller.logs.isEmpty
          ? const Text(
              'Events will appear here as soon as you interact with the SDK.',
            )
          : Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFF111A1C),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: controller.logs
                    .map(
                      (entry) => Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: SelectableText(
                          '[${_formatTimestamp(entry.timestamp)}] ${entry.kind.name.toUpperCase()}  ${entry.message}',
                          style: textTheme.bodySmall?.copyWith(
                            color: const Color(0xFFE8F0EB),
                            height: 1.45,
                            fontFamily: 'monospace',
                          ),
                        ),
                      ),
                    )
                    .toList(),
              ),
            ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({
    required this.title,
    required this.subtitle,
    required this.child,
  });

  final String title;
  final String subtitle;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              title,
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              subtitle,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: const Color(0xFF5B6C70),
                height: 1.45,
              ),
            ),
            const SizedBox(height: 20),
            child,
          ],
        ),
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({required this.label, required this.icon});

  final String label;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.72),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(icon, size: 18, color: const Color(0xFF19444B)),
          const SizedBox(width: 8),
          Text(label),
        ],
      ),
    );
  }
}

class _InfoLine extends StatelessWidget {
  const _InfoLine({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          SizedBox(
            width: 140,
            child: Text(
              label,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: const Color(0xFF5B6C70),
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Expanded(
            child: SelectableText(
              value,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ),
        ],
      ),
    );
  }
}

class _FeedbackBanner extends StatelessWidget {
  const _FeedbackBanner({
    required this.color,
    required this.icon,
    required this.message,
  });

  final Color color;
  final IconData icon;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(icon, color: const Color(0xFF17343A)),
          const SizedBox(width: 12),
          Expanded(child: Text(message)),
        ],
      ),
    );
  }
}

class _DownloadSnapshotTile extends StatelessWidget {
  const _DownloadSnapshotTile({required this.snapshot, required this.onTrack});

  final DownloadTaskSnapshot snapshot;
  final VoidCallback onTrack;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAF8),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFD8E0DD)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  'Product ${snapshot.productId}',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              OutlinedButton(onPressed: onTrack, child: const Text('Track')),
            ],
          ),
          const SizedBox(height: 8),
          Text('Status: ${snapshot.status.name}'),
          Text('Progress: ${_formatProgress(snapshot.progress)}'),
          Text('Temporary: ${snapshot.isTemporary}'),
          if (snapshot.error != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                'Error: ${snapshot.error}',
                style: const TextStyle(color: Color(0xFF8A2622)),
              ),
            ),
        ],
      ),
    );
  }
}

class _ActionDocTile extends StatelessWidget {
  const _ActionDocTile({
    required this.title,
    required this.description,
    required this.child,
  });

  final String title;
  final String description;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAF8),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFD8E0DD)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            title,
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 6),
          Text(
            description,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: const Color(0xFF5B6C70),
              height: 1.45,
            ),
          ),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }
}

class _ReaderStep extends StatelessWidget {
  const _ReaderStep({required this.icon, required this.message});

  final IconData icon;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Icon(icon, color: const Color(0xFF0C6E78)),
        const SizedBox(width: 12),
        Expanded(child: Text(message)),
      ],
    );
  }
}

class _DownloadedFileTile extends StatelessWidget {
  const _DownloadedFileTile({
    required this.file,
    required this.onDelete,
    required this.onOpenReader,
  });

  final ProductFile file;
  final VoidCallback? onDelete;
  final VoidCallback? onOpenReader;

  @override
  Widget build(BuildContext context) {
    final downloadedAt = file.metadata.downloadedAt;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAF8),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFD8E0DD)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            file.product.title,
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 6),
          Text('Product ID: ${file.product.id}'),
          Text('File type: ${file.metadata.fileType.name}'),
          Text(
            'Downloaded at: ${downloadedAt == null ? 'Unknown' : _formatTimestamp(downloadedAt)}',
          ),
          Text('Temporary: ${file.metadata.isTemporarily}'),
          Text('URI: ${file.metadata.uri ?? 'Unavailable'}'),
          const SizedBox(height: 12),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: <Widget>[
              if (onOpenReader != null)
                FilledButton.icon(
                  onPressed: onOpenReader,
                  icon: const Icon(Icons.menu_book_outlined),
                  label: const Text('Open reader'),
                ),
              OutlinedButton.icon(
                onPressed: onDelete,
                icon: const Icon(Icons.delete_outline_rounded),
                label: const Text('Delete file'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

String _formatProgress(double? value) {
  if (value == null) {
    return 'Unknown';
  }
  return '${(value * 100).toStringAsFixed(1)}%';
}

String _formatTimestamp(DateTime timestamp) {
  String twoDigits(int value) => value.toString().padLeft(2, '0');

  return '${timestamp.year}-${twoDigits(timestamp.month)}-${twoDigits(timestamp.day)} ${twoDigits(timestamp.hour)}:${twoDigits(timestamp.minute)}:${twoDigits(timestamp.second)}';
}
