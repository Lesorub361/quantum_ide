/// Authoritative catalog and resolver for bundled monospace fonts in `pubspec.yaml`.
///
/// Offline builds disable runtime GoogleFonts downloading (`allowRuntimeFetching = false`),
/// so every font picker (Editor, Conduit Terminal, Run/Build panels) MUST pick from
/// this list and resolve exact `pubspec.yaml` family names.
class BundledMonoFont {
  const BundledMonoFont({
    required this.id,
    required this.label,
    required this.assetFamily,
    required this.description,
    this.isNerdFont = false,
  });

  /// Canonical preference value saved in SharedPreferences.
  final String id;

  /// Human-readable display label.
  final String label;

  /// Exact `family:` string registered in `pubspec.yaml` (or `'monospace'`).
  final String assetFamily;

  /// Short subtitle shown in pickers.
  final String description;

  /// True if the font ships with Powerline / Nerd Font glyphs natively.
  final bool isNerdFont;
}

/// All monospace fonts guaranteed to work 100% offline in QuantumIDE.
const List<BundledMonoFont> kBundledMonoFonts = [
  BundledMonoFont(
    id: 'JetBrains Mono',
    label: 'JetBrains Mono',
    assetFamily: 'JetBrainsMono',
    description: 'Чёткий шрифт с лигатурами для кода и терминала',
  ),
  BundledMonoFont(
    id: 'Fira Code',
    label: 'Fira Code',
    assetFamily: 'FiraCode',
    description: 'Популярный шрифт с выразительными лигатурами',
  ),
  BundledMonoFont(
    id: 'AtkynsonMonoNerdFontMono',
    label: 'Atkynson Nerd Font',
    assetFamily: 'AtkynsonMonoNerdFontMono',
    description: 'Встроенный Nerd Font со значками Powerline / Starship',
    isNerdFont: true,
  ),
  BundledMonoFont(
    id: 'Cascadia Code',
    label: 'Cascadia Code PL',
    assetFamily: 'cascadia',
    description: 'Шрифт Windows Terminal с поддержкой Powerline',
    isNerdFont: true,
  ),
  BundledMonoFont(
    id: 'Hack',
    label: 'Hack',
    assetFamily: 'hack',
    description: 'Высокая читаемость на малых размерах',
  ),
  BundledMonoFont(
    id: 'Source Code Pro',
    label: 'Source Code Pro',
    assetFamily: 'sourceCodePro',
    description: 'Классический сбалансированный шрифт от Adobe',
  ),
  BundledMonoFont(
    id: 'Inconsolata',
    label: 'Inconsolata',
    assetFamily: 'inconsolata',
    description: 'Компактный и строгий моноширинный шрифт',
  ),
  BundledMonoFont(
    id: 'DejaVu Sans Mono',
    label: 'DejaVu Sans Mono',
    assetFamily: 'dejaVuSansMono',
    description: 'Широкое покрытие Unicode и кириллицы',
  ),
  BundledMonoFont(
    id: 'Monospace',
    label: 'Системный Monospace',
    assetFamily: 'monospace',
    description: 'Стандартный моноширинный шрифт ОС',
  ),
];

/// Fallback chain ensuring Nerd Font glyphs, Cyrillic, and symbols never turn into tofu.
const List<String> kBundledMonoFallbacks = [
  'SymbolsNerdFont',
  'AtkynsonMonoNerdFontMono',
  'JetBrainsMono',
  'FiraCode',
  'dejaVuSansMono',
  'monospace',
];

/// Resolves any saved preference (including legacy / unbundled names) into an
/// exact `pubspec.yaml` family string that renders offline without crashing.
String resolveBundledMonoFont(
  String? raw, {
  String fallback = 'JetBrainsMono',
}) {
  final value = (raw ?? '').trim();
  if (value.isEmpty) return fallback;
  final lower = value.toLowerCase();
  return switch (lower) {
    'jetbrains mono' || 'jetbrainsmono' || 'kdeglobalsmono' => 'JetBrainsMono',
    'fira code' || 'firacode' => 'FiraCode',
    'atkynsonmononerdfontmono' ||
    'atkynson nerd font' ||
    'nerd font' ||
    'nerd font (conduit)' ||
    'symbolsnerdfont' =>
      'AtkynsonMonoNerdFontMono',
    'cascadia code' || 'cascadia code pl' || 'cascadia' => 'cascadia',
    'hack' => 'hack',
    'source code pro' || 'sourcecodepro' => 'sourceCodePro',
    'inconsolata' => 'inconsolata',
    'dejavu sans mono' || 'dejavusansmono' => 'dejaVuSansMono',
    'monospace' || 'system' || 'system monospace' => 'monospace',
    // Legacy unbundled fonts gracefully map to clean bundled equivalents.
    'ibm plex mono' || 'roboto mono' || 'ubuntu mono' => 'JetBrainsMono',
    'space mono' || 'anonymous pro' => 'FiraCode',
    _ => fallback,
  };
}

/// Returns the canonical display label for a saved font preference.
String bundledMonoFontLabel(String? raw) {
  final resolved = resolveBundledMonoFont(raw);
  for (final font in kBundledMonoFonts) {
    if (font.assetFamily == resolved) return font.label;
  }
  return 'JetBrains Mono';
}
