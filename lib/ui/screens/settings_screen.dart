import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:file_picker/file_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'dart:io';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_typography.dart';
import '../../data/services/campfire_service.dart';
import '../../domain/entities/app_settings.dart'
    show AppSettings, AppThemeMode, CampfireDestination;
import '../../domain/entities/llm_entities.dart' show LLMProvider;
import '../../providers/settings_provider.dart';

/// Padding around the forms inside the settings expansion tiles. The top
/// inset leaves room for the floating label, which straddles the top edge of
/// the field and would otherwise be clipped by the tile.
const EdgeInsets _kFormPadding = EdgeInsets.fromLTRB(16, 16, 16, 16);

/// Maximum number of lines a long single-value field (URLs, endpoints) grows to
/// before it starts scrolling.
const int _kMaxFieldLines = 4;

enum _StorageChoice { pick, reset }

/// Settings screen for app configuration.
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 96),
        children: [
          // Appearance section
          _buildSectionHeader('Appearance', theme),
          _buildThemeSelector(settings, ref, theme),

          // AI Providers section
          _buildSectionHeader('AI Providers', theme),
          _buildProviderSelector(settings, ref, theme),
          _buildAzureSettings(settings, ref, theme),
          _buildGeminiSettings(settings, ref, theme),

          // Notifications section
          _buildSectionHeader('Notifications', theme),
          _buildTelegramSettings(settings, ref, theme),
          _buildCampfireSettings(settings, theme),

          // Processing section
          _buildSectionHeader('Processing', theme),
          _buildSimplificationStrength(settings, ref, theme),
          _buildAutoSimplifyToggle(settings, ref),

          // Recording section
          _buildSectionHeader('Recording', theme),
          _buildStoragePath(settings, ref, theme),
          _buildHighQualityAudioToggle(settings, ref),
          _buildKeepScreenAwakeToggle(settings, ref),
          _buildDeleteOldRecordings(ref, theme),

          // Feedback section
          _buildSectionHeader('Feedback', theme),
          _buildHapticFeedbackToggle(settings, ref),

          // About section
          _buildSectionHeader('About', theme),
          _buildAboutTile(theme),
          _buildPrivacyTile(theme),
          _buildVersionTile(theme),

          const SizedBox(height: 32),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(String title, ThemeData theme) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 24, 16, 8),
      child: Text(
        title.toUpperCase(),
        style: AppTypography.labelSmall.copyWith(
          color: AppColors.primaryLight,
          letterSpacing: 1.2,
        ),
      ),
    );
  }

  Widget _buildThemeSelector(
    AppSettings settings,
    WidgetRef ref,
    ThemeData theme,
  ) {
    return ListTile(
      leading: const Icon(Icons.palette_outlined),
      title: const Text('Theme'),
      subtitle: Text(settings.themeMode.displayName),
      trailing: const Icon(Icons.chevron_right),
      onTap: () => _showThemeDialog(ref, settings.themeMode),
    );
  }

  void _showThemeDialog(WidgetRef ref, AppThemeMode currentMode) {
    showDialog(
      context: ref.context,
      builder: (context) => AlertDialog(
        title: const Text('Select Theme'),
        content: RadioGroup<AppThemeMode>(
          groupValue: currentMode,
          onChanged: (value) {
            if (value != null) {
              ref.read(settingsProvider.notifier).updateTheme(value);
              Navigator.pop(context);
            }
          },
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: AppThemeMode.values
                .map(
                  (mode) => RadioListTile<AppThemeMode>(
                    title: Text(mode.displayName),
                    value: mode,
                  ),
                )
                .toList(),
          ),
        ),
      ),
    );
  }

  Widget _buildProviderSelector(
    AppSettings settings,
    WidgetRef ref,
    ThemeData theme,
  ) {
    return ListTile(
      leading: const Icon(Icons.smart_toy_outlined),
      title: const Text('Default AI Provider'),
      subtitle: Text(
        LLMProvider.fromKey(settings.selectedProvider).displayName,
      ),
      trailing: const Icon(Icons.chevron_right),
      onTap: () => _showProviderDialog(ref, settings.selectedProvider),
    );
  }

  void _showProviderDialog(WidgetRef ref, String currentProvider) {
    showDialog(
      context: ref.context,
      builder: (context) => AlertDialog(
        title: const Text('Select Provider'),
        content: RadioGroup<String>(
          groupValue: currentProvider,
          onChanged: (value) {
            if (value != null) {
              ref.read(settingsProvider.notifier).updateProvider(value);
              Navigator.pop(context);
            }
          },
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: LLMProvider.values
                .map(
                  (provider) => RadioListTile<String>(
                    title: Text(provider.displayName),
                    value: provider.key,
                  ),
                )
                .toList(),
          ),
        ),
      ),
    );
  }

  Widget _buildAzureSettings(
    AppSettings settings,
    WidgetRef ref,
    ThemeData theme,
  ) {
    return ExpansionTile(
      leading: const Icon(Icons.cloud_outlined),
      title: const Text('Azure OpenAI'),
      subtitle: Text(
        settings.isAzureConfigured ? 'Configured' : 'Not configured',
        style: TextStyle(
          color: settings.isAzureConfigured
              ? AppColors.success
              : AppColors.warning,
        ),
      ),
      children: [_AzureConfigForm(settings: settings)],
    );
  }

  Widget _buildGeminiSettings(
    AppSettings settings,
    WidgetRef ref,
    ThemeData theme,
  ) {
    return ExpansionTile(
      leading: const Icon(Icons.auto_awesome),
      title: const Text('Google Gemini'),
      subtitle: Text(
        settings.isGeminiConfigured ? 'Configured' : 'Not configured',
        style: TextStyle(
          color: settings.isGeminiConfigured
              ? AppColors.success
              : AppColors.warning,
        ),
      ),
      children: [_GeminiConfigForm(settings: settings)],
    );
  }

  Widget _buildSimplificationStrength(
    AppSettings settings,
    WidgetRef ref,
    ThemeData theme,
  ) {
    return ListTile(
      leading: const Icon(Icons.tune),
      title: const Text('Simplification Strength'),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 8),
          Slider(
            value: settings.simplificationStrength.level.toDouble(),
            min: 1,
            max: 3,
            divisions: 2,
            label: settings.simplificationStrength.displayName,
            onChanged: (value) {
              ref
                  .read(settingsProvider.notifier)
                  .updateSimplificationStrength(value.toInt());
            },
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Light', style: AppTypography.labelSmall),
              Text('Moderate', style: AppTypography.labelSmall),
              Text('Strong', style: AppTypography.labelSmall),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStoragePath(
    AppSettings settings,
    WidgetRef ref,
    ThemeData theme,
  ) {
    return ListTile(
      leading: const Icon(Icons.folder_outlined),
      title: const Text('Storage Location'),
      subtitle: Text(
        settings.storagePath ?? 'Using default location',
        style: TextStyle(
          fontSize: 12,
          color: theme.colorScheme.onSurfaceVariant,
        ),
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
      ),
      trailing: const Icon(Icons.chevron_right),
      onTap: () => _selectStoragePath(ref),
    );
  }

  Future<void> _selectStoragePath(WidgetRef ref) async {
    final settings = ref.read(settingsProvider);
    final choice = await showDialog<_StorageChoice>(
      context: ref.context,
      builder: (ctx) => SimpleDialog(
        title: const Text('Storage Location'),
        children: [
          SimpleDialogOption(
            onPressed: () => Navigator.pop(ctx, _StorageChoice.pick),
            child: const ListTile(
              leading: Icon(Icons.folder_open),
              title: Text('Choose folder…'),
              contentPadding: EdgeInsets.zero,
            ),
          ),
          if (settings.storagePath != null)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(ctx, _StorageChoice.reset),
              child: const ListTile(
                leading: Icon(Icons.restore),
                title: Text('Use default location'),
                contentPadding: EdgeInsets.zero,
              ),
            ),
        ],
      ),
    );

    switch (choice) {
      case _StorageChoice.pick:
        await _pickStorageFolder(ref);
      case _StorageChoice.reset:
        await _useDefaultStoragePath(ref);
      case null:
        break;
    }
  }

  Future<void> _useDefaultStoragePath(WidgetRef ref) async {
    try {
      final Directory? directory = Platform.isAndroid
          ? await getExternalStorageDirectory()
          : await getApplicationDocumentsDirectory();
      if (directory == null) return;

      // The app-specific directory needs no extra permissions on Android.
      final defaultPath = '${directory.path}/Hiragana';
      ref.read(settingsProvider.notifier).updateStoragePath(defaultPath);
      _showSnack(ref, 'Storage location set to: $defaultPath');
    } catch (e) {
      _showSnack(ref, 'Error setting storage path: $e', isError: true);
    }
  }

  Future<void> _pickStorageFolder(WidgetRef ref) async {
    try {
      // The path variant is what dart:io needs; the Uri variant is read-only
      // through the system and unusable for our file writes.
      // ignore: deprecated_member_use
      final picked = await FilePicker.getDirectoryPath(
        dialogTitle: 'Choose storage folder',
      );
      if (picked == null) return; // cancelled

      var writable = await _isWritableDirectory(picked);

      // Android 11+ only lets us write outside the app directory with the
      // "All files access" permission, so ask for it when needed.
      if (!writable && Platform.isAndroid) {
        final status = await Permission.manageExternalStorage.request();
        if (status.isGranted) {
          writable = await _isWritableDirectory(picked);
        }
      }

      if (!writable) {
        _showSnack(
          ref,
          'Cannot write to this folder. Grant "All files access" to '
          'Hiragana in system settings or choose another folder.',
          isError: true,
        );
        return;
      }

      ref.read(settingsProvider.notifier).updateStoragePath(picked);
      _showSnack(ref, 'Storage location set to: $picked');
    } catch (e) {
      _showSnack(ref, 'Error setting storage path: $e', isError: true);
    }
  }

  /// Whether files can actually be created inside [path].
  Future<bool> _isWritableDirectory(String path) async {
    try {
      final dir = Directory(path);
      if (!await dir.exists()) await dir.create(recursive: true);
      final probe = File('$path/.hiragana_write_test');
      await probe.writeAsString('ok');
      await probe.delete();
      return true;
    } catch (_) {
      return false;
    }
  }

  void _showSnack(WidgetRef ref, String message, {bool isError = false}) {
    if (!ref.context.mounted) return;
    ScaffoldMessenger.of(ref.context).showSnackBar(
      SnackBar(
        content: Text(message),
        duration: Duration(seconds: isError ? 4 : 2),
        backgroundColor: isError ? AppColors.error : null,
      ),
    );
  }

  Widget _buildAutoSimplifyToggle(AppSettings settings, WidgetRef ref) {
    return SwitchListTile(
      secondary: const Icon(Icons.auto_fix_high),
      title: const Text('Auto-simplify'),
      subtitle: const Text('Automatically simplify after transcription'),
      value: settings.autoSimplify,
      onChanged: (value) {
        ref.read(settingsProvider.notifier).updateAutoSimplify(value);
      },
    );
  }

  Widget _buildHighQualityAudioToggle(AppSettings settings, WidgetRef ref) {
    return SwitchListTile(
      secondary: const Icon(Icons.high_quality),
      title: const Text('High Quality Audio'),
      subtitle: const Text('Better transcription, larger files'),
      value: settings.highQualityAudio,
      onChanged: (value) {
        ref.read(settingsProvider.notifier).updateHighQualityAudio(value);
      },
    );
  }

  Widget _buildKeepScreenAwakeToggle(AppSettings settings, WidgetRef ref) {
    return SwitchListTile(
      secondary: const Icon(Icons.screen_lock_portrait),
      title: const Text('Keep Screen Awake'),
      subtitle: const Text('Prevent screen timeout during recording'),
      value: settings.keepScreenAwake,
      onChanged: (value) {
        ref.read(settingsProvider.notifier).updateKeepScreenAwake(value);
      },
    );
  }

  Widget _buildDeleteOldRecordings(WidgetRef ref, ThemeData theme) {
    return ListTile(
      leading: Icon(Icons.delete_sweep_outlined, color: AppColors.warning),
      title: const Text('Delete Old Recordings'),
      subtitle: const Text('Remove audio files older than a chosen period'),
      trailing: const Icon(Icons.chevron_right),
      onTap: () => _showDeleteOldRecordingsDialog(ref),
    );
  }

  Future<void> _showDeleteOldRecordingsDialog(WidgetRef ref) async {
    final context = ref.context;
    int selectedDays = 30;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setDialogState) {
            return AlertDialog(
              title: const Text('Delete Old Recordings'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Delete audio recording files older than:'),
                  const SizedBox(height: 16),
                  RadioGroup<int>(
                    groupValue: selectedDays,
                    onChanged: (value) {
                      if (value != null) {
                        setDialogState(() => selectedDays = value);
                      }
                    },
                    child: Column(
                      children: [30, 60, 90]
                          .map(
                            (days) => RadioListTile<int>(
                              title: Text('$days days'),
                              value: days,
                              dense: true,
                              contentPadding: EdgeInsets.zero,
                            ),
                          )
                          .toList(),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Only .m4a audio files will be deleted.\n'
                    'Transcripts, sessions, and statistics are kept.',
                    style: AppTypography.bodySmall.copyWith(
                      color: Theme.of(ctx).colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx, false),
                  child: const Text('Cancel'),
                ),
                FilledButton(
                  onPressed: () => Navigator.pop(ctx, true),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.error,
                  ),
                  child: const Text('Delete'),
                ),
              ],
            );
          },
        );
      },
    );

    if (confirmed != true || !context.mounted) return;

    try {
      final settings = ref.read(settingsProvider);
      final storagePath = settings.storagePath;
      if (storagePath == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('No storage path configured')),
        );
        return;
      }

      final recordingsDir = Directory('$storagePath/recordings');
      if (!await recordingsDir.exists()) {
        if (!context.mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('No recordings folder found')),
        );
        return;
      }

      final cutoff = DateTime.now().subtract(Duration(days: selectedDays));
      int deletedCount = 0;
      int freedBytes = 0;

      await for (final entity in recordingsDir.list()) {
        if (entity is File && entity.path.toLowerCase().endsWith('.m4a')) {
          final stat = await entity.stat();
          if (stat.modified.isBefore(cutoff)) {
            freedBytes += stat.size;
            await entity.delete();
            deletedCount++;
          }
        }
      }

      if (!context.mounted) return;
      final freedMB = (freedBytes / (1024 * 1024)).toStringAsFixed(1);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            deletedCount > 0
                ? 'Deleted $deletedCount file${deletedCount > 1 ? 's' : ''} ($freedMB MB freed)'
                : 'No recordings older than $selectedDays days found',
          ),
        ),
      );
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error deleting recordings: $e'),
          backgroundColor: AppColors.error,
        ),
      );
    }
  }

  Widget _buildHapticFeedbackToggle(AppSettings settings, WidgetRef ref) {
    return SwitchListTile(
      secondary: const Icon(Icons.vibration),
      title: const Text('Haptic Feedback'),
      subtitle: const Text('Vibrate on button presses'),
      value: settings.hapticFeedbackEnabled,
      onChanged: (value) {
        ref.read(settingsProvider.notifier).updateHapticFeedback(value);
      },
    );
  }

  Widget _buildTelegramSettings(
    AppSettings settings,
    WidgetRef ref,
    ThemeData theme,
  ) {
    return ExpansionTile(
      leading: const Icon(Icons.send_rounded),
      title: const Text('Telegram'),
      subtitle: Text(
        settings.telegramChatId?.isNotEmpty == true
            ? 'Chat ID configured'
            : 'Not configured',
        style: TextStyle(
          color: settings.telegramChatId?.isNotEmpty == true
              ? AppColors.success
              : theme.colorScheme.onSurfaceVariant,
        ),
      ),
      children: [_TelegramConfigForm(settings: settings)],
    );
  }

  Widget _buildCampfireSettings(AppSettings settings, ThemeData theme) {
    final configured = settings.campfireDestinations
        .where((d) => CampfireService.isSendUrl(d.sendUrl))
        .length;
    return ExpansionTile(
      leading: const Icon(Icons.local_fire_department_outlined),
      title: const Text('Campfire Notes'),
      subtitle: Text(
        configured > 0 ? '$configured computer configured' : 'Not configured',
        style: TextStyle(
          color: configured > 0
              ? AppColors.success
              : theme.colorScheme.onSurfaceVariant,
        ),
      ),
      children: [_CampfireConfigForm(settings: settings)],
    );
  }

  Widget _buildAboutTile(ThemeData theme) {
    return ListTile(
      leading: const Icon(Icons.info_outline),
      title: const Text('About Hiragana'),
      trailing: const Icon(Icons.chevron_right),
      onTap: () {
        // Show about dialog
      },
    );
  }

  Widget _buildPrivacyTile(ThemeData theme) {
    return ListTile(
      leading: const Icon(Icons.privacy_tip_outlined),
      title: const Text('Privacy Policy'),
      trailing: const Icon(Icons.chevron_right),
      onTap: () {
        // Show privacy policy
      },
    );
  }

  Widget _buildVersionTile(ThemeData theme) {
    return FutureBuilder<PackageInfo>(
      future: PackageInfo.fromPlatform(),
      builder: (context, snapshot) {
        final info = snapshot.data;
        final display = info?.version ?? '...';
        return ListTile(
          leading: const Icon(Icons.code),
          title: const Text('Version'),
          subtitle: Text(display),
        );
      },
    );
  }
}

/// Stateful widget to manage Azure configuration form with controllers
class _AzureConfigForm extends ConsumerStatefulWidget {
  const _AzureConfigForm({required this.settings});

  final AppSettings settings;

  @override
  ConsumerState<_AzureConfigForm> createState() => _AzureConfigFormState();
}

class _AzureConfigFormState extends ConsumerState<_AzureConfigForm> {
  late TextEditingController _endpointController;
  late TextEditingController _apiKeyController;
  late TextEditingController _apiVersionController;
  late TextEditingController _deploymentNameController;

  @override
  void initState() {
    super.initState();
    _endpointController = TextEditingController(
      text: widget.settings.azureEndpoint,
    );
    _apiKeyController = TextEditingController(
      text: widget.settings.azureApiKey,
    );
    _apiVersionController = TextEditingController(
      text: widget.settings.azureApiVersion,
    );
    _deploymentNameController = TextEditingController(
      text: widget.settings.azureDeploymentName,
    );
  }

  @override
  void didUpdateWidget(_AzureConfigForm oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Update controllers if settings change externally
    if (widget.settings.azureEndpoint != oldWidget.settings.azureEndpoint) {
      _endpointController.text = widget.settings.azureEndpoint ?? '';
    }
    if (widget.settings.azureApiKey != oldWidget.settings.azureApiKey) {
      _apiKeyController.text = widget.settings.azureApiKey ?? '';
    }
    if (widget.settings.azureApiVersion != oldWidget.settings.azureApiVersion) {
      _apiVersionController.text = widget.settings.azureApiVersion ?? '';
    }
    if (widget.settings.azureDeploymentName !=
        oldWidget.settings.azureDeploymentName) {
      _deploymentNameController.text =
          widget.settings.azureDeploymentName ?? '';
    }
  }

  @override
  void dispose() {
    _endpointController.dispose();
    _apiKeyController.dispose();
    _apiVersionController.dispose();
    _deploymentNameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: _kFormPadding,
      child: Column(
        children: [
          TextField(
            controller: _endpointController,
            decoration: const InputDecoration(
              labelText: 'Azure OpenAI Endpoint',
              helperText: 'e.g., https://your-resource.openai.azure.com',
            ),
            keyboardType: TextInputType.url,
            minLines: 1,
            maxLines: _kMaxFieldLines,
            onChanged: (value) {
              ref
                  .read(settingsProvider.notifier)
                  .updateAzureConfig(endpoint: value);
            },
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _apiKeyController,
            decoration: const InputDecoration(
              labelText: 'Azure OpenAI API Key',
              helperText: 'Your Azure OpenAI API key',
            ),
            obscureText: true,
            onChanged: (value) {
              ref
                  .read(settingsProvider.notifier)
                  .updateAzureConfig(apiKey: value);
            },
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _apiVersionController,
            decoration: const InputDecoration(
              labelText: 'OpenAI API Version',
              helperText: 'e.g., 2025-03-01-preview',
            ),
            onChanged: (value) {
              ref
                  .read(settingsProvider.notifier)
                  .updateAzureConfig(apiVersion: value);
            },
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _deploymentNameController,
            decoration: const InputDecoration(
              labelText: 'Deployment Name',
              helperText: 'Your model deployment name',
            ),
            onChanged: (value) {
              ref
                  .read(settingsProvider.notifier)
                  .updateAzureConfig(deploymentName: value);
            },
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }
}

/// Stateful widget to manage Gemini configuration form with controllers
class _GeminiConfigForm extends ConsumerStatefulWidget {
  const _GeminiConfigForm({required this.settings});

  final AppSettings settings;

  @override
  ConsumerState<_GeminiConfigForm> createState() => _GeminiConfigFormState();
}

class _GeminiConfigFormState extends ConsumerState<_GeminiConfigForm> {
  late TextEditingController _apiKeyController;

  @override
  void initState() {
    super.initState();
    _apiKeyController = TextEditingController(
      text: widget.settings.geminiApiKey,
    );
  }

  @override
  void didUpdateWidget(_GeminiConfigForm oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Update controller if settings change externally
    if (widget.settings.geminiApiKey != oldWidget.settings.geminiApiKey) {
      _apiKeyController.text = widget.settings.geminiApiKey ?? '';
    }
  }

  @override
  void dispose() {
    _apiKeyController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: _kFormPadding,
      child: Column(
        children: [
          TextField(
            controller: _apiKeyController,
            decoration: const InputDecoration(
              labelText: 'API Key',
              helperText: 'Your Google AI Studio API key',
            ),
            obscureText: true,
            onChanged: (value) {
              ref
                  .read(settingsProvider.notifier)
                  .updateGeminiConfig(apiKey: value);
            },
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }
}

// ── Campfire Notes configuration form ─────────────────────────────────────

/// One entry per computer, as each VS Code installation has its own send URL.
class _CampfireConfigForm extends ConsumerWidget {
  const _CampfireConfigForm({required this.settings});

  final AppSettings settings;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notifier = ref.read(settingsProvider.notifier);
    return Padding(
      padding: _kFormPadding,
      child: Column(
        children: [
          for (final destination in settings.campfireDestinations)
            _CampfireDestinationForm(
              key: ValueKey(destination.id),
              destination: destination,
            ),
          TextButton.icon(
            onPressed: notifier.addCampfireDestination,
            icon: const Icon(Icons.add),
            label: const Text('Aggiungi computer'),
          ),
        ],
      ),
    );
  }
}

class _CampfireDestinationForm extends ConsumerStatefulWidget {
  const _CampfireDestinationForm({super.key, required this.destination});

  final CampfireDestination destination;

  @override
  ConsumerState<_CampfireDestinationForm> createState() =>
      _CampfireDestinationFormState();
}

class _CampfireDestinationFormState
    extends ConsumerState<_CampfireDestinationForm> {
  late TextEditingController _aliasController;
  late TextEditingController _urlController;

  @override
  void initState() {
    super.initState();
    _aliasController = TextEditingController(text: widget.destination.alias);
    _urlController = TextEditingController(text: widget.destination.sendUrl);
  }

  @override
  void didUpdateWidget(_CampfireDestinationForm oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.destination.alias != _aliasController.text.trim()) {
      _aliasController.text = widget.destination.alias;
    }
    if (widget.destination.sendUrl != _urlController.text.trim()) {
      _urlController.text = widget.destination.sendUrl;
    }
  }

  @override
  void dispose() {
    _aliasController.dispose();
    _urlController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final id = widget.destination.id;
    final notifier = ref.read(settingsProvider.notifier);
    final url = widget.destination.sendUrl;
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: TextField(
                  controller: _aliasController,
                  decoration: const InputDecoration(
                    labelText: 'Nome del computer',
                    helperText: 'e.g., PC casa',
                    prefixIcon: Icon(Icons.computer),
                  ),
                  onChanged: (value) =>
                      notifier.updateCampfireDestination(id, alias: value),
                ),
              ),
              IconButton(
                tooltip: 'Rimuovi',
                icon: const Icon(Icons.delete_outline),
                onPressed: () => notifier.removeCampfireDestination(id),
              ),
            ],
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _urlController,
            decoration: InputDecoration(
              labelText: 'Send URL',
              helperText:
                  'In VS Code: Campfire Notes → Set Up Inbox… → Copy send URL',
              helperMaxLines: 2,
              errorText: url.isNotEmpty && !CampfireService.isSendUrl(url)
                  ? 'Non sembra un send URL di Campfire Notes'
                  : null,
              prefixIcon: const Icon(Icons.link),
            ),
            keyboardType: TextInputType.url,
            minLines: 1,
            maxLines: _kMaxFieldLines,
            autocorrect: false,
            enableSuggestions: false,
            onChanged: (value) =>
                notifier.updateCampfireDestination(id, sendUrl: value),
          ),
        ],
      ),
    );
  }
}

// ── Telegram configuration form ───────────────────────────────────────────

class _TelegramConfigForm extends ConsumerStatefulWidget {
  const _TelegramConfigForm({required this.settings});

  final AppSettings settings;

  @override
  ConsumerState<_TelegramConfigForm> createState() =>
      _TelegramConfigFormState();
}

class _TelegramConfigFormState extends ConsumerState<_TelegramConfigForm> {
  late TextEditingController _chatIdController;
  bool _showHelp = false;

  @override
  void initState() {
    super.initState();
    _chatIdController = TextEditingController(
      text: widget.settings.telegramChatId ?? '',
    );
  }

  @override
  void didUpdateWidget(_TelegramConfigForm oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.settings.telegramChatId != oldWidget.settings.telegramChatId) {
      _chatIdController.text = widget.settings.telegramChatId ?? '';
    }
  }

  @override
  void dispose() {
    _chatIdController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: _kFormPadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            controller: _chatIdController,
            decoration: const InputDecoration(
              labelText: 'Telegram Chat ID',
              helperText: 'Il tuo ID numerico Telegram personale',
              prefixIcon: Icon(Icons.tag),
            ),
            keyboardType: TextInputType.number,
            onChanged: (value) {
              ref.read(settingsProvider.notifier).updateTelegramChatId(value);
            },
          ),
          const SizedBox(height: 12),

          // Help toggle
          GestureDetector(
            onTap: () => setState(() => _showHelp = !_showHelp),
            child: Row(
              children: [
                Icon(
                  _showHelp
                      ? Icons.expand_less_rounded
                      : Icons.help_outline_rounded,
                  size: 18,
                  color: AppColors.primaryLight,
                ),
                const SizedBox(width: 6),
                Text(
                  'Come trovo il mio Chat ID?',
                  style: AppTypography.labelSmall.copyWith(
                    color: AppColors.primaryLight,
                  ),
                ),
              ],
            ),
          ),

          if (_showHelp) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: theme.colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: theme.colorScheme.outline.withValues(alpha: 0.2),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Come trovare il tuo Telegram Chat ID',
                    style: AppTypography.labelMedium.copyWith(
                      fontWeight: FontWeight.w600,
                      color: theme.colorScheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 8),
                  _helpStep('1', 'Apri Telegram e cerca il bot @userinfobot'),
                  _helpStep(
                    '2',
                    'Invia qualsiasi messaggio al bot (es. /start)',
                  ),
                  _helpStep(
                    '3',
                    'Il bot risponde con il tuo ID numerico nel campo "Id:"',
                  ),
                  _helpStep(
                    '4',
                    'Copia quel numero e incollalo nel campo qui sopra',
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Il tuo Chat ID è un numero, es. 123456789',
                    style: AppTypography.bodySmall.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _helpStep(String number, String text) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 20,
            height: 20,
            decoration: BoxDecoration(
              color: AppColors.primaryLight.withValues(alpha: 0.15),
              shape: BoxShape.circle,
            ),
            child: Center(
              child: Text(
                number,
                style: AppTypography.labelSmall.copyWith(
                  color: AppColors.primaryLight,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: AppTypography.bodySmall.copyWith(
                color: theme.colorScheme.onSurface,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
