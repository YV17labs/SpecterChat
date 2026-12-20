import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import 'package:material_ui/material_ui.dart';

/// Color palette extracted from the Zed editor "One Dark" theme.
///
/// These constants are kept private to the theme layer. UI code should
/// reach for `Theme.of(context).colorScheme` rather than referencing them
/// directly, so swapping themes later only requires editing this file.
class _OneDark {
  // Backgrounds (from darkest to lightest)
  static const titleBar = Color(0xFF1D2025);
  static const panel = Color(0xFF21252B);
  static const editor = Color(0xFF282C34);
  static const elevated = Color(0xFF2C313A);
  static const elevatedHigh = Color(0xFF323842);
  static const border = Color(0xFF3E4451);

  // Foregrounds
  static const text = Color(0xFFABB2BF);
  static const textMuted = Color(0xFF828997);
  static const textDim = Color(0xFF5C6370);

  // Syntax accents
  static const purple = Color(0xFFC678DD); // keywords
  static const blue = Color(0xFF61AFEF); // functions
  static const yellow = Color(0xFFE5C07B); // strings
  static const red = Color(0xFFE06C75); // error
}

/// App-specific styles that don't fit into Material's `ColorScheme`.
///
/// Centralised so widgets never hard-code colors or decorations.
/// Access via `context.specterStyles`.
@immutable
class SpecterStyles extends ThemeExtension<SpecterStyles> {
  final BoxDecoration toolResultGroupDecoration;
  final BoxDecoration expandableBlockDecoration;
  final BoxDecoration thinkingBlockDecoration;
  final BoxDecoration blockquoteDecoration;
  final TextStyle blockquoteTextStyle;
  final EdgeInsetsGeometry blockquotePadding;
  final BorderSide sidebarBorderSide;
  final MarkdownStyleSheet markdownStyleSheet;

  /// Secondary text (labels, subtitles): `onSurface` at 60 %.
  final Color textMuted;

  /// Tertiary text (hints, previews, stats): `onSurface` at 40 %.
  final Color textFaint;

  /// In-between (icons on hover, secondary buttons): `onSurface` at 50 %.
  final Color textSubtle;

  /// 11 px, muted. Timestamps, token stats, tooltips.
  final TextStyle caption;

  /// 12 px, default foreground. Dense list rows, form fields.
  final TextStyle small;

  /// 12 px, muted. Field labels, descriptions.
  final TextStyle smallMuted;

  /// 12 px monospace for JSON payloads and URIs.
  final TextStyle monospace;

  /// 10 px uppercase tracked label for section headings inside cards.
  final TextStyle sectionLabel;

  const SpecterStyles({
    required this.toolResultGroupDecoration,
    required this.expandableBlockDecoration,
    required this.thinkingBlockDecoration,
    required this.blockquoteDecoration,
    required this.blockquoteTextStyle,
    required this.blockquotePadding,
    required this.sidebarBorderSide,
    required this.markdownStyleSheet,
    required this.textMuted,
    required this.textFaint,
    required this.textSubtle,
    required this.caption,
    required this.small,
    required this.smallMuted,
    required this.monospace,
    required this.sectionLabel,
  });

  @override
  SpecterStyles copyWith({
    BoxDecoration? toolResultGroupDecoration,
    BoxDecoration? expandableBlockDecoration,
    BoxDecoration? thinkingBlockDecoration,
    BoxDecoration? blockquoteDecoration,
    TextStyle? blockquoteTextStyle,
    EdgeInsetsGeometry? blockquotePadding,
    BorderSide? sidebarBorderSide,
    MarkdownStyleSheet? markdownStyleSheet,
    Color? textMuted,
    Color? textFaint,
    Color? textSubtle,
    TextStyle? caption,
    TextStyle? small,
    TextStyle? smallMuted,
    TextStyle? monospace,
    TextStyle? sectionLabel,
  }) {
    return SpecterStyles(
      toolResultGroupDecoration:
          toolResultGroupDecoration ?? this.toolResultGroupDecoration,
      expandableBlockDecoration:
          expandableBlockDecoration ?? this.expandableBlockDecoration,
      thinkingBlockDecoration:
          thinkingBlockDecoration ?? this.thinkingBlockDecoration,
      blockquoteDecoration: blockquoteDecoration ?? this.blockquoteDecoration,
      blockquoteTextStyle: blockquoteTextStyle ?? this.blockquoteTextStyle,
      blockquotePadding: blockquotePadding ?? this.blockquotePadding,
      sidebarBorderSide: sidebarBorderSide ?? this.sidebarBorderSide,
      markdownStyleSheet: markdownStyleSheet ?? this.markdownStyleSheet,
      textMuted: textMuted ?? this.textMuted,
      textFaint: textFaint ?? this.textFaint,
      textSubtle: textSubtle ?? this.textSubtle,
      caption: caption ?? this.caption,
      small: small ?? this.small,
      smallMuted: smallMuted ?? this.smallMuted,
      monospace: monospace ?? this.monospace,
      sectionLabel: sectionLabel ?? this.sectionLabel,
    );
  }

  @override
  SpecterStyles lerp(ThemeExtension<SpecterStyles>? other, double t) {
    if (other is! SpecterStyles) return this;
    return SpecterStyles(
      toolResultGroupDecoration:
          BoxDecoration.lerp(
            toolResultGroupDecoration,
            other.toolResultGroupDecoration,
            t,
          ) ??
          toolResultGroupDecoration,
      expandableBlockDecoration:
          BoxDecoration.lerp(
            expandableBlockDecoration,
            other.expandableBlockDecoration,
            t,
          ) ??
          expandableBlockDecoration,
      thinkingBlockDecoration:
          BoxDecoration.lerp(
            thinkingBlockDecoration,
            other.thinkingBlockDecoration,
            t,
          ) ??
          thinkingBlockDecoration,
      blockquoteDecoration:
          BoxDecoration.lerp(
            blockquoteDecoration,
            other.blockquoteDecoration,
            t,
          ) ??
          blockquoteDecoration,
      blockquoteTextStyle:
          TextStyle.lerp(blockquoteTextStyle, other.blockquoteTextStyle, t) ??
          blockquoteTextStyle,
      blockquotePadding:
          EdgeInsetsGeometry.lerp(
            blockquotePadding,
            other.blockquotePadding,
            t,
          ) ??
          blockquotePadding,
      sidebarBorderSide: BorderSide.lerp(
        sidebarBorderSide,
        other.sidebarBorderSide,
        t,
      ),
      markdownStyleSheet: t < 0.5
          ? markdownStyleSheet
          : other.markdownStyleSheet,
      textMuted: Color.lerp(textMuted, other.textMuted, t) ?? textMuted,
      textFaint: Color.lerp(textFaint, other.textFaint, t) ?? textFaint,
      textSubtle: Color.lerp(textSubtle, other.textSubtle, t) ?? textSubtle,
      caption: TextStyle.lerp(caption, other.caption, t) ?? caption,
      small: TextStyle.lerp(small, other.small, t) ?? small,
      smallMuted: TextStyle.lerp(smallMuted, other.smallMuted, t) ?? smallMuted,
      monospace: TextStyle.lerp(monospace, other.monospace, t) ?? monospace,
      sectionLabel:
          TextStyle.lerp(sectionLabel, other.sectionLabel, t) ?? sectionLabel,
    );
  }
}

/// Ergonomic accessor: `context.specterStyles.toolResultGroupDecoration`.
extension SpecterStylesX on BuildContext {
  SpecterStyles get specterStyles => Theme.of(this).extension<SpecterStyles>()!;
}

class SpecterTheme {
  /// Default dark theme — Zed "One Dark" palette.
  static ThemeData get darkTheme {
    const colorScheme = ColorScheme(
      brightness: Brightness.dark,
      primary: _OneDark.purple,
      onPrimary: Color(0xFF1D2025),
      primaryContainer: Color(0xFF4A2D55),
      onPrimaryContainer: Color(0xFFE8C8F0),
      secondary: _OneDark.blue,
      onSecondary: Color(0xFF1D2025),
      secondaryContainer: Color(0xFF1F3A52),
      onSecondaryContainer: Color(0xFFC5E2F7),
      tertiary: _OneDark.yellow,
      onTertiary: Color(0xFF1D2025),
      tertiaryContainer: Color(0xFF504218),
      onTertiaryContainer: Color(0xFFF5E1B0),
      error: _OneDark.red,
      onError: Color(0xFF1D2025),
      errorContainer: Color(0xFF5C2A2E),
      onErrorContainer: Color(0xFFF5C5C8),
      surface: _OneDark.editor,
      onSurface: _OneDark.text,
      surfaceDim: _OneDark.titleBar,
      surfaceBright: _OneDark.elevatedHigh,
      surfaceContainerLowest: _OneDark.titleBar,
      surfaceContainerLow: _OneDark.panel,
      surfaceContainer: _OneDark.panel,
      surfaceContainerHigh: _OneDark.elevated,
      surfaceContainerHighest: _OneDark.elevatedHigh,
      onSurfaceVariant: _OneDark.textMuted,
      outline: _OneDark.border,
      outlineVariant: Color(0xFF2F353F),
      shadow: Colors.black,
      scrim: Colors.black,
      inverseSurface: _OneDark.text,
      onInverseSurface: _OneDark.editor,
      inversePrimary: Color(0xFF7B3F8C),
    );

    final baseTheme = ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: colorScheme.surface,
      canvasColor: colorScheme.surface,
      fontFamily: 'Inter',
      textTheme: const TextTheme(
        bodyLarge: TextStyle(fontSize: 14, color: _OneDark.text),
        bodyMedium: TextStyle(fontSize: 14, color: _OneDark.text),
        bodySmall: TextStyle(fontSize: 12, color: _OneDark.textMuted),
        labelLarge: TextStyle(fontSize: 13, color: _OneDark.text),
        labelMedium: TextStyle(fontSize: 12, color: _OneDark.text),
        labelSmall: TextStyle(fontSize: 11, color: _OneDark.textMuted),
        titleLarge: TextStyle(fontSize: 16, color: _OneDark.text),
        titleMedium: TextStyle(fontSize: 14, color: _OneDark.text),
        titleSmall: TextStyle(fontSize: 13, color: _OneDark.text),
      ),
      iconTheme: const IconThemeData(color: _OneDark.text, size: 18),
      appBarTheme: const AppBarTheme(
        backgroundColor: _OneDark.titleBar,
        foregroundColor: _OneDark.text,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
      ),
      inputDecorationTheme: InputDecorationTheme(
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(6),
          borderSide: const BorderSide(color: _OneDark.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(6),
          borderSide: const BorderSide(color: _OneDark.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(6),
          borderSide: const BorderSide(color: _OneDark.blue, width: 1.5),
        ),
        filled: true,
        fillColor: _OneDark.elevatedHigh,
        hintStyle: const TextStyle(color: _OneDark.textDim),
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 10,
        ),
      ),
      cardTheme: CardThemeData(
        color: _OneDark.elevated,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
          side: const BorderSide(color: _OneDark.border),
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: Color(0xFF2F353F),
        thickness: 1,
        space: 1,
      ),
      scrollbarTheme: ScrollbarThemeData(
        thumbColor: WidgetStateProperty.all(
          _OneDark.border.withValues(alpha: 0.8),
        ),
        radius: const Radius.circular(4),
        thickness: WidgetStateProperty.all(6),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: _OneDark.purple,
          foregroundColor: const Color(0xFF1D2025),
          elevation: 0,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(foregroundColor: _OneDark.blue),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: _OneDark.text,
          side: const BorderSide(color: _OneDark.border),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
        ),
      ),
      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(
          color: _OneDark.titleBar,
          borderRadius: BorderRadius.circular(4),
          border: Border.all(color: _OneDark.border),
        ),
        textStyle: const TextStyle(color: _OneDark.text, fontSize: 12),
      ),
      listTileTheme: const ListTileThemeData(
        iconColor: _OneDark.textMuted,
        textColor: _OneDark.text,
        selectedColor: _OneDark.purple,
        selectedTileColor: Color(0xFF2C313A),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: _OneDark.elevated,
        elevation: 4,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(6),
          side: const BorderSide(color: _OneDark.border),
        ),
        textStyle: const TextStyle(color: _OneDark.text, fontSize: 13),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: _OneDark.editor,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
          side: const BorderSide(color: _OneDark.border),
        ),
      ),
      snackBarTheme: const SnackBarThemeData(
        backgroundColor: _OneDark.elevatedHigh,
        contentTextStyle: TextStyle(color: _OneDark.text),
        behavior: SnackBarBehavior.floating,
      ),
    );

    final outlineSubtle = colorScheme.outline.withValues(alpha: 0.3);
    const blockquotePadding = EdgeInsets.symmetric(horizontal: 12, vertical: 8);

    final blockquoteDecoration = BoxDecoration(
      color: colorScheme.surfaceContainerHighest,
      borderRadius: BorderRadius.circular(6),
      border: Border(
        left: BorderSide(
          color: colorScheme.secondary.withValues(alpha: 0.6),
          width: 3,
        ),
      ),
    );

    final blockquoteTextStyle = TextStyle(
      fontSize: 14,
      color: colorScheme.onSurface.withValues(alpha: 0.75),
      fontStyle: FontStyle.italic,
    );

    final markdownStyleSheet = _markdownStyleSheetOf(baseTheme).copyWith(
      p: baseTheme.textTheme.bodyMedium,
      code: baseTheme.textTheme.bodySmall?.copyWith(
        fontFamily: 'monospace',
        backgroundColor: colorScheme.surfaceContainerHighest,
      ),
      codeblockDecoration: BoxDecoration(
        color: colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(8),
      ),
      codeblockPadding: const EdgeInsets.all(12),
      blockquote: blockquoteTextStyle,
      blockquoteDecoration: blockquoteDecoration,
      blockquotePadding: blockquotePadding,
    );

    final textMuted = colorScheme.onSurface.withValues(alpha: 0.6);
    final textFaint = colorScheme.onSurface.withValues(alpha: 0.4);
    final textSubtle = colorScheme.onSurface.withValues(alpha: 0.5);

    final specterStyles = SpecterStyles(
      toolResultGroupDecoration: BoxDecoration(
        color: colorScheme.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: outlineSubtle),
      ),
      expandableBlockDecoration: BoxDecoration(
        color: colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: outlineSubtle),
      ),
      thinkingBlockDecoration: BoxDecoration(
        color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: colorScheme.outline.withValues(alpha: 0.2)),
      ),
      blockquoteDecoration: blockquoteDecoration,
      blockquoteTextStyle: blockquoteTextStyle,
      blockquotePadding: blockquotePadding,
      sidebarBorderSide: BorderSide(
        color: colorScheme.outlineVariant.withValues(alpha: 0.3),
      ),
      markdownStyleSheet: markdownStyleSheet,
      textMuted: textMuted,
      textFaint: textFaint,
      textSubtle: textSubtle,
      caption: TextStyle(fontSize: 11, color: textFaint),
      small: const TextStyle(fontSize: 12, color: _OneDark.text),
      smallMuted: TextStyle(fontSize: 12, color: textMuted),
      monospace: TextStyle(
        fontFamily: 'monospace',
        fontSize: 12,
        color: colorScheme.onSurface.withValues(alpha: 0.8),
      ),
      sectionLabel: TextStyle(
        fontSize: 10,
        fontWeight: FontWeight.w700,
        letterSpacing: 0.6,
        color: textMuted,
      ),
    );

    return baseTheme.copyWith(extensions: [specterStyles]);
  }
}

/// `MarkdownStyleSheet.fromTheme`, read from a `package:material_ui` theme.
///
/// flutter_markdown_plus (1.1.0) still takes the SDK's `ThemeData`, a type
/// of its own that the app's theme is not. Its sheet holds only painting
/// types, so the same values are set here from the app's theme; the
/// widgets it builds read the SDK theme that `MaterialUiCompatibilityBridge`
/// (main.dart) provides. Use `fromTheme` again once the package moves to
/// material_ui.
MarkdownStyleSheet _markdownStyleSheetOf(ThemeData theme) {
  final body = theme.textTheme.bodyMedium!;
  return MarkdownStyleSheet(
    a: const TextStyle(color: Colors.blue),
    p: body,
    pPadding: EdgeInsets.zero,
    code: body.copyWith(
      backgroundColor: theme.cardTheme.color,
      fontFamily: 'monospace',
      fontSize: body.fontSize! * 0.85,
    ),
    h1: theme.textTheme.headlineSmall,
    h1Padding: EdgeInsets.zero,
    h2: theme.textTheme.titleLarge,
    h2Padding: EdgeInsets.zero,
    h3: theme.textTheme.titleMedium,
    h3Padding: EdgeInsets.zero,
    h4: theme.textTheme.bodyLarge,
    h4Padding: EdgeInsets.zero,
    h5: theme.textTheme.bodyLarge,
    h5Padding: EdgeInsets.zero,
    h6: theme.textTheme.bodyLarge,
    h6Padding: EdgeInsets.zero,
    em: const TextStyle(fontStyle: FontStyle.italic),
    strong: const TextStyle(fontWeight: FontWeight.bold),
    del: const TextStyle(decoration: TextDecoration.lineThrough),
    blockquote: body,
    img: body,
    checkbox: body.copyWith(color: theme.primaryColor),
    blockSpacing: 8,
    listIndent: 24,
    listBullet: body,
    listBulletPadding: const EdgeInsets.only(right: 4),
    tableHead: const TextStyle(fontWeight: FontWeight.w600),
    tableBody: body,
    tableHeadAlign: TextAlign.center,
    tablePadding: const EdgeInsets.only(bottom: 4),
    tableBorder: TableBorder.all(color: theme.dividerColor),
    tableColumnWidth: const FlexColumnWidth(),
    tableCellsPadding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
    tableCellsDecoration: const BoxDecoration(),
    blockquotePadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
    blockquoteDecoration: BoxDecoration(
      color: theme.colorScheme.surfaceContainerHighest,
      borderRadius: BorderRadius.circular(3),
      border: Border(
        left: BorderSide(color: theme.colorScheme.primary, width: 3),
      ),
    ),
    codeblockPadding: const EdgeInsets.all(8),
    codeblockDecoration: BoxDecoration(
      color: theme.cardTheme.color ?? theme.cardColor,
      borderRadius: BorderRadius.circular(2),
    ),
    horizontalRuleDecoration: BoxDecoration(
      border: Border(top: BorderSide(width: 5, color: theme.dividerColor)),
    ),
  );
}

/// `MaterialApp.builder` of the app and of the widget tests.
///
/// flutter_markdown_plus still builds its widgets with the SDK's Material,
/// which looks up a theme and localizations of its own: without this they
/// fall back to the SDK's light defaults. The bridge hands them the app's
/// theme (colours and text styles) — material_ui's documented step for a
/// dependency that has not moved yet. It is deprecated on purpose, as a
/// temporary bridge: drop it once flutter_markdown_plus imports
/// material_ui.
Widget legacyMaterialBridge(BuildContext context, Widget? child) =>
    // ignore: deprecated_member_use
    MaterialUiCompatibilityBridge(child: child!);
