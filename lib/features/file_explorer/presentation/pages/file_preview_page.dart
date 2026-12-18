import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:gpt_markdown/gpt_markdown.dart';
import 'package:photo_view/photo_view.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:quantum_ide/l10n/app_localizations.dart';
import 'package:path/path.dart' as p;
import 'package:quantum_ide/features/editor/presentation/notifiers/editor_notifier.dart';

class FilePreviewPage extends ConsumerWidget {
  final String filePath;

  const FilePreviewPage({
    super.key,
    required this.filePath,
  });

  bool _isImage(String path) {
    final ext = p.extension(path).toLowerCase();
    return ext == '.png' ||
        ext == '.jpg' ||
        ext == '.jpeg' ||
        ext == '.gif' ||
        ext == '.webp' ||
        ext == '.bmp';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final fileName = p.basename(filePath);
    final isImg = _isImage(filePath);

    return Scaffold(
      backgroundColor: const Color(0xFF0D0F14),
      appBar: AppBar(
        backgroundColor: const Color(0xFF090B0F),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(LucideIcons.arrow_left, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              fileName,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.white),
            ),
            Text(
              filePath,
              maxLines: 1,
              style: GoogleFonts.inter(fontSize: 9.5, color: Colors.white38),
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
        actions: [
          if (!isImg)
            IconButton(
              icon: const Icon(LucideIcons.pencil, color: Colors.cyanAccent, size: 16),
              tooltip: 'Редактировать',
              onPressed: () async {
                await ref.read(editorProvider.notifier).openFile(filePath);
                if (context.mounted) {
                  Navigator.pop(context);
                }
              },
            ),
          Padding(
            padding: const EdgeInsets.only(right: 12.0),
            child: Chip(
              backgroundColor: const Color(0xFFFF3C3C).withValues(alpha: 0.15),
              side: const BorderSide(color: Color(0x3FFF3C3C)),
              label: Text(
                isImg ? l10n.image : l10n.document,
                style: const TextStyle(color: Color(0xFFFF3C3C), fontSize: 9, fontWeight: FontWeight.bold),
              ),
            ),
          ),
        ],
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFF0D0F14),
              Color(0xFF0A0B0E),
            ],
          ),
        ),
        child: isImg 
            ? _buildImagePreview(l10n) 
            : _buildMarkdownPreview(l10n),
      ),
    );
  }

  Widget _buildImagePreview(AppLocalizations l10n) {
    return Center(
      child: ClipRRect(
        child: PhotoView(
          imageProvider: FileImage(File(filePath)),
          backgroundDecoration: const BoxDecoration(color: Colors.transparent),
          minScale: PhotoViewComputedScale.contained * 0.8,
          maxScale: PhotoViewComputedScale.covered * 2.5,
          loadingBuilder: (context, event) => const Center(
            child: CircularProgressIndicator(color: Colors.redAccent),
          ),
          errorBuilder: (context, error, stackTrace) => Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(LucideIcons.image_off, size: 48, color: Colors.redAccent),
                const SizedBox(height: 12),
                Text(l10n.failedToLoadImage, style: GoogleFonts.inter(color: Colors.white38, fontSize: 13)),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildMarkdownPreview(AppLocalizations l10n) {
    return FutureBuilder<String>(
      future: File(filePath).readAsString(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator(color: Colors.redAccent));
        }

        if (snapshot.hasError) {
          return Center(
            child: Text(l10n.failedToReadFile(snapshot.error.toString()), style: const TextStyle(color: Colors.white30)),
          );
        }

        final data = snapshot.data ?? '';

        return SelectionArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: GptMarkdownTheme(
              gptThemeData: GptMarkdownThemeData(
                brightness: Brightness.dark,
                highlightColor: Colors.white.withValues(alpha: 0.06),
                h1: GoogleFonts.outfit(
                  color: Colors.white,
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                ),
                h2: GoogleFonts.outfit(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
                h3: GoogleFonts.outfit(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
                hrLineColor: Colors.white.withValues(alpha: 0.1),
                linkColor: const Color(0xFFFF3C3C),
                inlineCode: InlineCodeStyle(
                  color: const Color(0xFFFF3C3C),
                  backgroundColor: Colors.white.withValues(alpha: 0.05),
                  fontFamily: GoogleFonts.firaCode().fontFamily,
                  fontSizeFactor: 0.9,
                ),
                styleSheet: GptMarkdownStyleSheet(
                  codeBlock: CodeBlockStyle(
                    backgroundColor: Colors.white.withValues(alpha: 0.03),
                    borderColor: Colors.white.withValues(alpha: 0.05),
                    borderWidth: 0.8,
                    textColor: Colors.white70,
                    showCopyButton: true,
                    fontFamily: GoogleFonts.firaCode().fontFamily,
                    fontSize: 11.5,
                  ),
                  blockQuote: BlockQuoteStyle(
                    barColor: const Color(0xFFFF3C3C),
                    barWidth: 3.5,
                  ),
                  table: TableStyle(
                    borderColor: Colors.white.withValues(alpha: 0.1),
                    headerBackground: Colors.white.withValues(alpha: 0.05),
                    headerTextStyle: GoogleFonts.inter(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                  ),
                ),
              ),
              child: GptMarkdown(
                data,
                style: GoogleFonts.inter(
                  color: Colors.white70,
                  fontSize: 13,
                  height: 1.5,
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
