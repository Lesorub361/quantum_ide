import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:path/path.dart' as p;

import 'package:quantum_ide/core/services/asset_studio_service.dart';
import 'package:quantum_ide/core/services/workspace_service.dart';

class AssetStudioPage extends ConsumerStatefulWidget {
  const AssetStudioPage({super.key});

  @override
  ConsumerState<AssetStudioPage> createState() => _AssetStudioPageState();
}

class _AssetStudioPageState extends ConsumerState<AssetStudioPage>
    with SingleTickerProviderStateMixin {
  late final TabController _tabCtrl;

  List<String> _images = [];
  List<String> _svgs = [];
  String? _selectedImage;
  String? _selectedSvg;
  String? _svgSource;

  // Icons generator
  bool _androidMipmaps = true;
  bool _webFavicons = true;
  bool _generating = false;
  IconGenerationResult? _iconResult;

  // Optimizer
  double _jpegQuality = 82;
  int _maxDim = 1920;
  bool _optimizing = false;
  ImageOptimizeResult? _optResult;

  // Palette
  List<PaletteSwatch> _palette = [];

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: 3, vsync: this);
    WidgetsBinding.instance.addPostFrameCallback((_) => _scanWorkspaceAssets());
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
    super.dispose();
  }

  Future<void> _scanWorkspaceAssets() async {
    final ws = ref.read(workspaceProvider).currentPath;
    if (ws == null || kIsWeb) return;
    final imgs = <String>[];
    final svgs = <String>[];
    const skip = {'.git', 'build', '.gradle', 'node_modules', '.dart_tool', '.quantum'};
    Future<void> walk(Directory dir) async {
      await for (final entity in dir.list(followLinks: false)) {
        final name = p.basename(entity.path);
        if (entity is Directory) {
          if (skip.contains(name)) continue;
          await walk(entity);
        } else if (entity is File) {
          final ext = p.extension(name).toLowerCase();
          if (ext == '.png' || ext == '.jpg' || ext == '.jpeg') {
            imgs.add(entity.path);
          } else if (ext == '.svg') {
            svgs.add(entity.path);
          }
          if (imgs.length >= 60 && svgs.length >= 30) return;
        }
      }
    }
    try {
      await walk(Directory(ws));
    } catch (_) {}
    if (mounted) {
      setState(() {
        _images = imgs;
        _svgs = svgs;
        _selectedImage ??= imgs.isNotEmpty ? imgs.first : null;
      });
    }
  }

  Future<void> _pickImage() async {
    final picked = await FilePicker.pickFile(type: FileType.image);
    if (picked?.path != null && mounted) {
      setState(() {
        _selectedImage = picked!.path;
        _palette = [];
      });
    }
  }

  Future<void> _generateIcons() async {
    final ws = ref.read(workspaceProvider).currentPath;
    if (ws == null || _selectedImage == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Откройте проект и выберите исходное изображение.')),
      );
      return;
    }
    setState(() => _generating = true);
    try {
      final res = await AssetStudioService.generateAppIcons(
        sourceImagePath: _selectedImage!,
        workspacePath: ws,
        androidMipmaps: _androidMipmaps,
        webFavicons: _webFavicons,
      );
      if (mounted) setState(() => _iconResult = res);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Ошибка генерации: $e'), backgroundColor: Colors.redAccent),
        );
      }
    } finally {
      if (mounted) setState(() => _generating = false);
    }
  }

  Future<void> _runOptimize({required bool dryRun}) async {
    final ws = ref.read(workspaceProvider).currentPath;
    if (ws == null) return;
    setState(() => _optimizing = true);
    try {
      final res = await AssetStudioService.optimizeWorkspaceImages(
        workspacePath: ws,
        jpegQuality: _jpegQuality.round(),
        maxDimension: _maxDim,
        dryRun: dryRun,
      );
      if (mounted) setState(() => _optResult = res);
    } finally {
      if (mounted) setState(() => _optimizing = false);
    }
  }

  Future<void> _extractPalette(String imagePath) async {
    try {
      final swatches = await AssetStudioService.extractColorPalette(imagePath: imagePath);
      if (mounted) {
        setState(() {
          _selectedImage = imagePath;
          _palette = swatches;
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Ошибка анализа палитры: $e'), backgroundColor: Colors.redAccent),
        );
      }
    }
  }

  Future<void> _loadSvg(String path) async {
    if (kIsWeb) return;
    final src = await File(path).readAsString();
    if (mounted) {
      setState(() {
        _selectedSvg = path;
        _svgSource = src;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0D111A),
      appBar: AppBar(
        backgroundColor: const Color(0xFF131926),
        elevation: 0,
        title: Row(
          children: [
            const Icon(LucideIcons.palette, size: 17, color: Color(0xFFA78BFA)),
            const SizedBox(width: 8),
            Text(
              'Asset & Icon Studio',
              style: GoogleFonts.inter(fontSize: 15, fontWeight: FontWeight.bold, color: Colors.white),
            ),
          ],
        ),
        bottom: TabBar(
          controller: _tabCtrl,
          indicatorColor: const Color(0xFFA78BFA),
          labelColor: const Color(0xFFA78BFA),
          unselectedLabelColor: Colors.white54,
          labelStyle: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w700),
          tabs: const [
            Tab(icon: Icon(LucideIcons.image, size: 14), text: 'Иконки'),
            Tab(icon: Icon(LucideIcons.zap, size: 14), text: 'Оптимизатор'),
            Tab(icon: Icon(LucideIcons.palette, size: 14), text: 'Палитра & SVG'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabCtrl,
        children: [
          _buildIconsTab(),
          _buildOptimizerTab(),
          _buildPaletteSvgTab(),
        ],
      ),
    );
  }

  Widget _buildIconsTab() {
    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        Row(
          children: [
            if (_selectedImage != null && !kIsWeb)
              ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: Image.file(
                  File(_selectedImage!),
                  width: 72,
                  height: 72,
                  fit: BoxFit.cover,
                ),
              )
            else
              Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  color: const Color(0xFF1A2234),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(LucideIcons.image, color: Colors.white38, size: 28),
              ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _selectedImage != null ? p.basename(_selectedImage!) : 'Изображение не выбрано',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.inter(color: Colors.white, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 6),
                  OutlinedButton.icon(
                    onPressed: _pickImage,
                    icon: const Icon(LucideIcons.folder_open, size: 14),
                    label: const Text('Выбрать PNG/JPG'),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        SwitchListTile.adaptive(
          value: _androidMipmaps,
          onChanged: (v) => setState(() => _androidMipmaps = v),
          title: const Text('Android mipmaps (mdpi..xxxhdpi) + Play Store 512', style: TextStyle(color: Colors.white, fontSize: 12.5)),
        ),
        SwitchListTile.adaptive(
          value: _webFavicons,
          onChanged: (v) => setState(() => _webFavicons = v),
          title: const Text('Web favicon (32/180/192) + OG Image 1200×630', style: TextStyle(color: Colors.white, fontSize: 12.5)),
        ),
        const SizedBox(height: 8),
        FilledButton.icon(
          onPressed: _generating ? null : _generateIcons,
          icon: const Icon(LucideIcons.sparkles, size: 15),
          label: Text(_generating ? 'Генерация...' : 'Сгенерировать все иконки'),
          style: FilledButton.styleFrom(backgroundColor: const Color(0xFFA78BFA), foregroundColor: Colors.black),
        ),
        if (_iconResult != null) ...[
          const SizedBox(height: 12),
          Text(
            _iconResult!.summary,
            style: GoogleFonts.inter(color: const Color(0xFF34D399), fontWeight: FontWeight.w700, fontSize: 12.5),
          ),
          const SizedBox(height: 6),
          for (final g in _iconResult!.generated)
            ListTile(
              dense: true,
              title: Text(g.relativePath, style: GoogleFonts.jetBrainsMono(fontSize: 10.5, color: Colors.white70)),
              trailing: Text('${g.width}×${g.height} · ${(g.bytes / 1024).toStringAsFixed(1)} КБ', style: const TextStyle(fontSize: 10, color: Colors.white54)),
            ),
        ],
      ],
    );
  }

  Widget _buildOptimizerTab() {
    final res = _optResult;
    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        Text(
          'Качество JPEG: ${_jpegQuality.round()}%',
          style: GoogleFonts.inter(color: Colors.white, fontSize: 12.5),
        ),
        Slider(
          value: _jpegQuality,
          min: 60,
          max: 95,
          divisions: 7,
          onChanged: (v) => setState(() => _jpegQuality = v),
        ),
        const Text('Макс. сторона (px):', style: TextStyle(color: Colors.white70, fontSize: 12)),
        const SizedBox(height: 6),
        Wrap(
          spacing: 8,
          children: [
            for (final d in const [1080, 1440, 1920, 2560])
              ChoiceChip(
                label: Text('$d'),
                selected: _maxDim == d,
                onSelected: (_) => setState(() => _maxDim = d),
              ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: _optimizing ? null : () => _runOptimize(dryRun: true),
                child: const Text('Проверить (Dry-Run)'),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: FilledButton(
                onPressed: _optimizing ? null : () => _runOptimize(dryRun: false),
                style: FilledButton.styleFrom(backgroundColor: const Color(0xFF34D399), foregroundColor: Colors.black),
                child: Text(_optimizing ? 'Сжатие...' : 'Сжать файлы'),
              ),
            ),
          ],
        ),
        if (res != null) ...[
          const SizedBox(height: 12),
          Text(
            '${res.dryRun ? "Можно сэкономить" : "Сэкономлено"}: ${(res.totalSavedBytes / 1024).toStringAsFixed(1)} КБ (${res.items.length} файлов)',
            style: GoogleFonts.inter(color: const Color(0xFF34D399), fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 6),
          for (final item in res.items)
            ListTile(
              dense: true,
              title: Text(item.relativePath, style: GoogleFonts.jetBrainsMono(fontSize: 10.5, color: Colors.white70)),
              trailing: Text(
                '-${(item.savedBytes / 1024).toStringAsFixed(1)} КБ${item.resized ? " (resize)" : ""}',
                style: const TextStyle(color: Color(0xFF34D399), fontSize: 10.5),
              ),
            ),
        ],
      ],
    );
  }

  Widget _buildPaletteSvgTab() {
    final webSupported = !kIsWeb && (Platform.isAndroid || Platform.isIOS || Platform.isMacOS);
    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        Text(
          'Палитра доминирующих цветов',
          style: GoogleFonts.inter(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 13),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (final imgPath in _images.take(12))
              ActionChip(
                label: Text(p.basename(imgPath), style: const TextStyle(fontSize: 10.5)),
                onPressed: () => _extractPalette(imgPath),
              ),
          ],
        ),
        if (_palette.isNotEmpty) ...[
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final sw in _palette)
                InkWell(
                  onTap: () {
                    Clipboard.setData(ClipboardData(text: sw.hex));
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Скопирован ${sw.hex}')),
                    );
                  },
                  child: Column(
                    children: [
                      Container(
                        width: 52,
                        height: 36,
                        decoration: BoxDecoration(
                          color: Color.fromARGB(255, sw.r, sw.g, sw.b),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: Colors.white24),
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(sw.hex, style: GoogleFonts.jetBrainsMono(fontSize: 9.5, color: Colors.white70)),
                    ],
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: [
              OutlinedButton(
                onPressed: () {
                  final css = ':root {\n${_palette.asMap().entries.map((e) => '  ${e.value.cssVar(e.key + 1)}').join('\n')}\n}';
                  Clipboard.setData(ClipboardData(text: css));
                },
                child: const Text('Копировать CSS'),
              ),
              OutlinedButton(
                onPressed: () {
                  final dart = _palette.asMap().entries.map((e) => 'const c${e.key + 1} = ${e.value.flutterLiteral};').join('\n');
                  Clipboard.setData(ClipboardData(text: dart));
                },
                child: const Text('Копировать Flutter'),
              ),
            ],
          ),
        ],
        const SizedBox(height: 16),
        Text(
          'SVG-превью (${_svgs.length})',
          style: GoogleFonts.inter(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 13),
        ),
        const SizedBox(height: 6),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (final s in _svgs)
              ChoiceChip(
                label: Text(p.basename(s), style: const TextStyle(fontSize: 10.5)),
                selected: _selectedSvg == s,
                onSelected: (_) => _loadSvg(s),
              ),
          ],
        ),
        if (_svgSource != null) ...[
          const SizedBox(height: 10),
          if (webSupported)
            SizedBox(
              height: 180,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: InAppWebView(
                  initialData: InAppWebViewInitialData(
                    data: '<html><body style="margin:0;display:grid;place-items:center;height:100vh;background:#161b26">$_svgSource</body></html>',
                  ),
                ),
              ),
            ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: const Color(0xFF0A0D14),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: Colors.white12),
            ),
            child: SelectableText(
              _svgSource!.length > 2000 ? '${_svgSource!.substring(0, 2000)}...' : _svgSource!,
              style: GoogleFonts.jetBrainsMono(fontSize: 10, color: Colors.white70),
            ),
          ),
        ],
      ],
    );
  }
}
