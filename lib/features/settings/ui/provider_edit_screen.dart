import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:quantum_ide/app/theme/glass_tokens.dart';
import 'package:quantum_ide/core/models/chat_models.dart';
import 'package:quantum_ide/features/ai_assistant/roxum/ai_brand_icon.dart';
import 'package:quantum_ide/features/ai_assistant/roxum/roxum_ai_client.dart';
import 'package:quantum_ide/shared/widgets/app_icons.dart';
import 'package:quantum_ide/shared/widgets/glass_button.dart';
import 'package:quantum_ide/features/providers/application/providers_controller.dart';
import 'package:quantum_ide/features/providers/data/provider_registry.dart';
import 'package:quantum_ide/features/providers/domain/provider_types.dart';
import 'package:quantum_ide/core/db/app_database.dart';
import 'package:quantum_ide/l10n/app_localizations.dart';

class ProviderEditScreen extends ConsumerStatefulWidget {
  const ProviderEditScreen({super.key, this.configId});

  final String? configId;

  @override
  ConsumerState<ProviderEditScreen> createState() => _ProviderEditScreenState();
}

class _ProviderEditScreenState extends ConsumerState<ProviderEditScreen> {
  late ProviderType _selectedType = ProviderType.openai;
  final _nameController = TextEditingController();
  final _urlController = TextEditingController();
  final _keyController = TextEditingController();
  final _modelController = TextEditingController();
  bool _makeDefault = false;
  bool _testing = false;
  bool _fetchingModels = false;
  String? _testResult;
  bool _testSuccess = false;

  @override
  void initState() {
    super.initState();
    _loadExisting();
  }

  Future<void> _loadExisting() async {
    if (widget.configId == null) {
      _nameController.text = _selectedType.displayName;
      _urlController.text = _selectedType.defaultBaseUrl;
      if (_selectedType.suggestedModels.isNotEmpty) {
        _modelController.text = _selectedType.suggestedModels.first;
      }
      return;
    }
    final configs = await ref.read(providerConfigsProvider.future);
    final config = configs.where((c) => c.id == widget.configId).firstOrNull;
    if (config != null) {
      setState(() {
        _selectedType = ProviderTypeX.fromId(config.type);
        _nameController.text = config.name;
        _urlController.text = config.baseUrl;
        _modelController.text = config.defaultModel;
        _makeDefault = config.isDefault;
      });
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _urlController.dispose();
    _keyController.dispose();
    _modelController.dispose();
    super.dispose();
  }

  Future<void> _fetchModels() async {
    setState(() => _fetchingModels = true);
    final baseUrl = _urlController.text.trim().isNotEmpty
        ? _urlController.text.trim()
        : _selectedType.defaultBaseUrl;
    final apiKey = _keyController.text.trim();
    final kind = switch (_selectedType) {
      ProviderType.gemini => 'gemini',
      ProviderType.anthropic => 'anthropic',
      _ => 'openai',
    };

    try {
      await ModelMetadataCatalog.instance.ensureLoaded().timeout(
        const Duration(seconds: 5),
        onTimeout: () => false,
      );
      var catalog = await RoxumAiClient.fetchEndpointCatalog(
        kind: kind,
        baseUrl: baseUrl,
        apiKey: apiKey,
        providerHint: _selectedType.displayName,
      );

      if (catalog.isEmpty) {
        catalog = _selectedType.suggestedModels
            .map(
              (id) => (
                id: id,
                metadata:
                    ModelMetadataCatalog.instance.lookup(
                      id,
                      provider: _selectedType.displayName,
                    ) ??
                    RoxumModelMetadata.fallbackHeuristics(
                      id,
                      provider: _selectedType.displayName,
                    ),
              ),
            )
            .toList();
      }

      if (mounted) {
        _showModelsSheet(catalog);
      }
    } catch (e) {
      final fallback = _selectedType.suggestedModels;
      final list = (fallback.isNotEmpty ? fallback : ['gpt-4o'])
          .map(
            (id) => (
              id: id,
              metadata:
                  ModelMetadataCatalog.instance.lookup(
                    id,
                    provider: _selectedType.displayName,
                  ) ??
                  RoxumModelMetadata.fallbackHeuristics(
                    id,
                    provider: _selectedType.displayName,
                  ),
            ),
          )
          .toList();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
                'Could not fetch remote models: ${e.toString().split("\n").first}'),
            backgroundColor: Colors.orangeAccent,
          ),
        );
        _showModelsSheet(list);
      }
    } finally {
      if (mounted) setState(() => _fetchingModels = false);
    }
  }

  void _showModelsSheet(
    List<({String id, RoxumModelMetadata metadata})> models,
  ) {
    final tokens = context.glass;
    var query = '';
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            final q = query.trim().toLowerCase();
            final filtered = q.isEmpty
                ? models
                : models
                      .where(
                        (e) =>
                            e.id.toLowerCase().contains(q) ||
                            (e.metadata.displayName
                                    ?.toLowerCase()
                                    .contains(q) ??
                                false),
                      )
                      .toList();
            return Container(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.of(context).size.height * 0.75,
              ),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surface,
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(16)),
                border: Border(top: BorderSide(color: tokens.glassBorder)),
              ),
              padding: const EdgeInsets.all(16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      AiProviderIcon(
                        provider: _selectedType.displayName,
                        url: _urlController.text.trim().isNotEmpty
                            ? _urlController.text.trim()
                            : _selectedType.defaultBaseUrl,
                        kind: _selectedType.id,
                        size: 24,
                      ),
                      const SizedBox(width: 10),
                      Text(
                        'Available Models (${filtered.length})',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    decoration: InputDecoration(
                      isDense: true,
                      hintText: 'Search models...',
                      prefixIcon: const Icon(Icons.search, size: 18),
                      filled: true,
                      fillColor: tokens.glassColor,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(tokens.radiusSm),
                        borderSide: BorderSide(color: tokens.glassBorder),
                      ),
                    ),
                    onChanged: (v) => setModalState(() => query = v),
                  ),
                  const SizedBox(height: 10),
                  Expanded(
                    child: ListView.builder(
                      itemCount: filtered.length,
                      itemBuilder: (context, index) {
                        final entry = filtered[index];
                        final model = entry.id;
                        final meta = entry.metadata.mergeWith(
                          RoxumModelMetadata.fallbackHeuristics(
                            model,
                            provider: _selectedType.displayName,
                          ),
                        );
                        final isSelected =
                            _modelController.text.trim() == model;
                        final spec = AiBrandResolver.resolveModel(
                          modelId: model,
                          name: meta.displayName ?? model,
                          provider: _selectedType.displayName,
                          url: _urlController.text.trim(),
                        );
                        final subtitleParts = <String>[
                          RoxumModelOption.formatTokenCount(
                            meta.contextLength ?? 131072,
                          ),
                          if (meta.supportsCoding == true) 'Code',
                          if (meta.supportsVision == true) 'Vision',
                          if (meta.supportsReasoning == true) 'Thinking',
                          if (meta.supportsTools == true) 'Tools',
                          if (meta.isFree == true) 'Free',
                        ];
                        return Container(
                          margin: const EdgeInsets.only(bottom: 6),
                          decoration: BoxDecoration(
                            color: isSelected
                                ? tokens.accent.withValues(alpha: 0.15)
                                : tokens.glassColor,
                            borderRadius:
                                BorderRadius.circular(tokens.radiusSm),
                            border: Border.all(
                              color: isSelected
                                  ? tokens.accent
                                  : tokens.glassBorder,
                            ),
                          ),
                          child: ListTile(
                            leading: AiBrandLogo(spec: spec, size: 28),
                            title: Text(
                              meta.displayName ?? model,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: isSelected
                                    ? FontWeight.bold
                                    : FontWeight.normal,
                                color: isSelected ? tokens.accent : null,
                              ),
                            ),
                            subtitle: Text(
                              subtitleParts.join(' · '),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 11,
                                color: tokens.textSecondary,
                              ),
                            ),
                            trailing: isSelected
                                ? Icon(AppIcons.checkCircle2,
                                    color: tokens.accent, size: 18)
                                : const Icon(AppIcons.chevronRight, size: 16),
                            onTap: () {
                              setState(() {
                                _modelController.text = model;
                              });
                              Navigator.of(context).pop();
                            },
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _test() async {
    setState(() {
      _testing = true;
      _testResult = null;
    });

    try {
      final baseUrl = _urlController.text.trim();
      final apiKey = _keyController.text.trim();

      final tempConfig = ProviderConfig(
        id: widget.configId ?? 'temp',
        type: _selectedType.id,
        name: _nameController.text.trim(),
        baseUrl: baseUrl.isNotEmpty ? baseUrl : _selectedType.defaultBaseUrl,
        defaultModel: _modelController.text.trim(),
        isDefault: false,
        hasKey: apiKey.isNotEmpty,
        paramsJson: '{}',
        createdAt: DateTime.now(),
      );

      final provider = ProviderRegistry.build(
          tempConfig, apiKey.isNotEmpty ? apiKey : null);
      final error =
          await ref.read(providerActionsProvider).testConnection(provider);

      setState(() {
        _testSuccess = error == null;
        _testResult =
            error ?? 'Connection successful! Provider is ready to chat.';
      });
    } catch (e) {
      setState(() {
        _testSuccess = false;
        _testResult = e.toString().replaceFirst('Exception: ', '');
      });
    } finally {
      setState(() => _testing = false);
    }
  }

  Future<void> _save() async {
    final name = _nameController.text.trim();
    if (name.isEmpty) return;

    await ref.read(providerActionsProvider).saveProvider(
          id: widget.configId,
          type: _selectedType,
          name: name,
          baseUrl: _urlController.text.trim(),
          defaultModel: _modelController.text.trim(),
          params: const GenerationParams(),
          apiKey: _keyController.text.trim(),
          makeDefault: _makeDefault,
        );

    if (mounted) context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.glass;
    final isEditing = widget.configId != null;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          isEditing ? 'Edit Provider' : 'Add AI Provider',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: Theme.of(context).textTheme.titleMedium,
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Provider Type Selection Dropdown
          DropdownButtonFormField<ProviderType>(
            initialValue: _selectedType,
            decoration: InputDecoration(
              labelText: AppLocalizations.of(context)!.scrProviderTyped67c82,
              filled: true,
              fillColor: tokens.glassColor,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(tokens.radiusSm),
                borderSide: BorderSide(color: tokens.glassBorder),
              ),
            ),
            items: ProviderType.values
                .where((t) => t != ProviderType.mock)
                .map((t) => DropdownMenuItem(
                      value: t,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          AiProviderIcon(
                            provider: t.displayName,
                            url: t.defaultBaseUrl,
                            kind: t.id,
                            size: 20,
                          ),
                          const SizedBox(width: 10),
                          Text(t.displayName),
                        ],
                      ),
                    ))
                .toList(),
            onChanged: (val) {
              if (val != null) {
                setState(() {
                  _selectedType = val;
                  _nameController.text = val.displayName;
                  _urlController.text = val.defaultBaseUrl;
                  if (val.suggestedModels.isNotEmpty) {
                    _modelController.text = val.suggestedModels.first;
                  }
                });
              }
            },
          ),
          const SizedBox(height: 14),

          // Provider Name
          TextField(
            controller: _nameController,
            decoration: InputDecoration(
              labelText: AppLocalizations.of(context)!.scrDisplayName8d6b34,
              filled: true,
              fillColor: tokens.glassColor,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(tokens.radiusSm),
                borderSide: BorderSide(color: tokens.glassBorder),
              ),
            ),
          ),
          const SizedBox(height: 14),

          // API Key
          TextField(
            controller: _keyController,
            obscureText: true,
            decoration: InputDecoration(
              labelText: _selectedType.keyOptional
                  ? 'API Key (optional for ${_selectedType.displayName})'
                  : 'API Key (stored securely)',
              hintText: isEditing ? '••••••••••••••••' : 'Enter API Key',
              filled: true,
              fillColor: tokens.glassColor,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(tokens.radiusSm),
                borderSide: BorderSide(color: tokens.glassBorder),
              ),
            ),
          ),
          const SizedBox(height: 14),

          // Custom Base URL
          TextField(
            controller: _urlController,
            decoration: InputDecoration(
              labelText: AppLocalizations.of(context)!.scrBaseUrl1dbd61,
              hintText: _selectedType.defaultBaseUrl,
              filled: true,
              fillColor: tokens.glassColor,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(tokens.radiusSm),
                borderSide: BorderSide(color: tokens.glassBorder),
              ),
            ),
          ),
          const SizedBox(height: 14),

          // Default Model TextField + Fetch Models Button
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: TextField(
                  controller: _modelController,
                  decoration: InputDecoration(
                    labelText: AppLocalizations.of(context)!.scrModelNameId66e1ea,
                    hintText: AppLocalizations.of(context)!.scrEGGpt4oOpencodeZenbf7902,
                    filled: true,
                    fillColor: tokens.glassColor,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(tokens.radiusSm),
                      borderSide: BorderSide(color: tokens.glassBorder),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              SizedBox(
                height: 56,
                child: OutlinedButton.icon(
                  icon: _fetchingModels
                      ? const SizedBox(
                          width: 14,
                          height: 14,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Icon(AppIcons.sparkles, size: 16, color: tokens.accent),
                  label: Text(_fetchingModels ? 'Fetching...' : 'Fetch'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: tokens.accent,
                    side: BorderSide(
                        color: tokens.accent.withValues(alpha: 0.4)),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(tokens.radiusSm),
                    ),
                  ),
                  onPressed: _fetchingModels ? null : _fetchModels,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          SwitchListTile(
            title: Text(AppLocalizations.of(context)!.scrMakeDefaultProvideraed357),
            value: _makeDefault,
            onChanged: (val) => setState(() => _makeDefault = val),
          ),
          const SizedBox(height: 14),

          if (_testResult != null) ...[
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: _testSuccess
                    ? tokens.accent.withValues(alpha: 0.15)
                    : Colors.redAccent.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(tokens.radiusSm),
                border: Border.all(
                    color: _testSuccess ? tokens.accent : Colors.redAccent),
              ),
              child: SelectableText(
                _testResult!,
                style: TextStyle(
                  color: _testSuccess ? tokens.accent : Colors.redAccent,
                  fontSize: 12.5,
                ),
              ),
            ),
            const SizedBox(height: 14),
          ],

          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  icon: _testing
                      ? const SizedBox(
                          width: 14,
                          height: 14,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Icon(AppIcons.zap, size: 16, color: tokens.accent),
                  label: Text(_testing ? 'Testing...' : 'Test Connection'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: tokens.accent,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    side: BorderSide(
                        color: tokens.accent.withValues(alpha: 0.4)),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(tokens.radiusSm),
                    ),
                  ),
                  onPressed: _testing ? null : _test,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: GlassButton(
                  label: 'Save Provider',
                  icon: AppIcons.save,
                  onPressed: _save,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
