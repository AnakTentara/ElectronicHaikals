import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:e_haikals/ui/core/tokens.dart';

/// Zero-dependency Markdown renderer tuned for AI chat outputs in E-Haikal's!.
///
/// Supports:
/// - **bold**, __bold__, *italic*, _italic_ (snake_case safe), ***bold italic***
/// - ~~strikethrough~~, `inline code`, [label](https://url)
/// - Headings (#, ##, ###), bullet lists (-, *, •), numbered lists (1.)
/// - Blockquotes (>), horizontal rules (---), fenced code blocks (```)
/// - Simple pipe tables (| col | col |)
class AppMarkdownText extends StatefulWidget {
  const AppMarkdownText(
    this.text, {
    super.key,
    this.style,
    this.linkColor,
    this.codeBackgroundColor,
    this.codeTextColor,
    this.quoteBorderColor,
    this.paragraphSpacing = 6.0,
  });

  final String text;
  final TextStyle? style;
  final Color? linkColor;
  final Color? codeBackgroundColor;
  final Color? codeTextColor;
  final Color? quoteBorderColor;
  final double paragraphSpacing;

  /// Parses inline Markdown into [InlineSpan]s. Exposed for unit testing.
  static List<InlineSpan> parseInlineSpans(
    String input,
    TextStyle baseStyle, {
    Color linkColor = AppColors.primary,
    Color codeBackgroundColor = const Color(0x223B82F6),
    Color? codeTextColor,
    void Function(String url)? onLinkTap,
    List<TapGestureRecognizer>? recognizers,
  }) {
    final spans = <InlineSpan>[];
    final len = input.length;
    final buffer = StringBuffer();

    void flushBuffer() {
      if (buffer.isNotEmpty) {
        spans.add(TextSpan(text: buffer.toString(), style: baseStyle));
        buffer.clear();
      }
    }

    bool isWordChar(int idx) {
      if (idx < 0 || idx >= len) return false;
      final c = input.codeUnitAt(idx);
      return (c >= 48 && c <= 57) || // 0-9
          (c >= 65 && c <= 90) || // A-Z
          (c >= 97 && c <= 122) || // a-z
          c == 95; // _
    }

    int findClosing(String marker, int start, {bool wordBoundary = false}) {
      var pos = start;
      while (pos < len) {
        final idx = input.indexOf(marker, pos);
        if (idx == -1) return -1;
        if (idx > start) {
          if (wordBoundary) {
            final prevSpace = input[idx - 1].trim().isEmpty;
            final nextWord = isWordChar(idx + marker.length);
            if (!prevSpace && !nextWord) return idx;
          } else {
            return idx;
          }
        }
        pos = idx + 1;
      }
      return -1;
    }

    var i = 0;
    while (i < len) {
      // Escaped markdown characters
      if (input[i] == '\\' && i + 1 < len && r'*_`~[]()\#>-'.contains(input[i + 1])) {
        buffer.write(input[i + 1]);
        i += 2;
        continue;
      }

      // Inline code: `code`
      if (input[i] == '`') {
        final close = input.indexOf('`', i + 1);
        if (close > i + 1) {
          flushBuffer();
          final code = input.substring(i + 1, close);
          spans.add(
            TextSpan(
              text: ' $code ',
              style: baseStyle.copyWith(
                fontFamily: 'monospace',
                fontSize: (baseStyle.fontSize ?? 13) * 0.9,
                backgroundColor: codeBackgroundColor,
                color: codeTextColor ?? linkColor,
                fontWeight: FontWeight.w600,
              ),
            ),
          );
          i = close + 1;
          continue;
        }
      }

      // Markdown link: [label](https://...)
      if (input[i] == '[') {
        final labelEnd = input.indexOf(']', i + 1);
        if (labelEnd > i + 1 && labelEnd + 1 < len && input[labelEnd + 1] == '(') {
          final urlEnd = input.indexOf(')', labelEnd + 2);
          if (urlEnd > labelEnd + 2) {
            final label = input.substring(i + 1, labelEnd);
            final url = input.substring(labelEnd + 2, urlEnd).trim();
            final isSafeUrl = url.startsWith('https://') ||
                url.startsWith('http://') ||
                url.startsWith('mailto:');
            if (isSafeUrl) {
              flushBuffer();
              TapGestureRecognizer? rec;
              if (onLinkTap != null) {
                rec = TapGestureRecognizer()..onTap = () => onLinkTap(url);
                recognizers?.add(rec);
              }
              spans.add(
                TextSpan(
                  text: label,
                  style: baseStyle.copyWith(
                    color: linkColor,
                    decoration: TextDecoration.underline,
                    decorationColor: linkColor,
                    fontWeight: FontWeight.w600,
                  ),
                  recognizer: rec,
                ),
              );
              i = urlEnd + 1;
              continue;
            }
          }
        }
      }

      // Bold + Italic: ***text*** or ___text___
      if (input.startsWith('***', i) || input.startsWith('___', i)) {
        final marker = input.substring(i, i + 3);
        final boundary = marker == '___';
        if (!boundary || !isWordChar(i - 1)) {
          final close = findClosing(marker, i + 3, wordBoundary: boundary);
          if (close > i + 3) {
            flushBuffer();
            final inner = input.substring(i + 3, close);
            spans.addAll(
              parseInlineSpans(
                inner,
                baseStyle.copyWith(fontWeight: FontWeight.w800, fontStyle: FontStyle.italic),
                linkColor: linkColor,
                codeBackgroundColor: codeBackgroundColor,
                codeTextColor: codeTextColor,
                onLinkTap: onLinkTap,
                recognizers: recognizers,
              ),
            );
            i = close + 3;
            continue;
          }
        }
      }

      // Bold: **text** or __text__
      if (input.startsWith('**', i) || input.startsWith('__', i)) {
        final marker = input.substring(i, i + 2);
        final boundary = marker == '__';
        if (!boundary || !isWordChar(i - 1)) {
          final close = findClosing(marker, i + 2, wordBoundary: boundary);
          if (close > i + 2) {
            flushBuffer();
            final inner = input.substring(i + 2, close);
            spans.addAll(
              parseInlineSpans(
                inner,
                baseStyle.copyWith(fontWeight: FontWeight.w800),
                linkColor: linkColor,
                codeBackgroundColor: codeBackgroundColor,
                codeTextColor: codeTextColor,
                onLinkTap: onLinkTap,
                recognizers: recognizers,
              ),
            );
            i = close + 2;
            continue;
          }
        }
      }

      // Strikethrough: ~~text~~
      if (input.startsWith('~~', i)) {
        final close = findClosing('~~', i + 2);
        if (close > i + 2) {
          flushBuffer();
          final inner = input.substring(i + 2, close);
          spans.addAll(
            parseInlineSpans(
              inner,
              baseStyle.copyWith(decoration: TextDecoration.lineThrough),
              linkColor: linkColor,
              codeBackgroundColor: codeBackgroundColor,
              codeTextColor: codeTextColor,
              onLinkTap: onLinkTap,
              recognizers: recognizers,
            ),
          );
          i = close + 2;
          continue;
        }
      }

      // Italic: *text* or _text_ (ignore underscores inside snake_case words)
      if ((input[i] == '*' || input[i] == '_') &&
          !(i + 1 < len && input[i + 1].trim().isEmpty)) {
        final marker = input[i];
        final isUnderscore = marker == '_';
        if (!isUnderscore || !isWordChar(i - 1)) {
          final close = findClosing(marker, i + 1, wordBoundary: isUnderscore);
          if (close > i + 1) {
            // Avoid matching `*` inside `**`
            final doubleStar = marker == '*' && close + 1 < len && input[close + 1] == '*';
            if (!doubleStar) {
              flushBuffer();
              final inner = input.substring(i + 1, close);
              spans.addAll(
                parseInlineSpans(
                  inner,
                  baseStyle.copyWith(fontStyle: FontStyle.italic),
                  linkColor: linkColor,
                  codeBackgroundColor: codeBackgroundColor,
                  codeTextColor: codeTextColor,
                  onLinkTap: onLinkTap,
                  recognizers: recognizers,
                ),
              );
              i = close + 1;
              continue;
            }
          }
        }
      }

      buffer.write(input[i]);
      i += 1;
    }

    flushBuffer();
    return spans;
  }

  @override
  State<AppMarkdownText> createState() => _AppMarkdownTextState();
}

class _AppMarkdownTextState extends State<AppMarkdownText> {
  final List<TapGestureRecognizer> _recognizers = [];

  void _clearRecognizers() {
    for (final r in _recognizers) {
      r.dispose();
    }
    _recognizers.clear();
  }

  @override
  void dispose() {
    _clearRecognizers();
    super.dispose();
  }

  Future<void> _openUrl(String url) async {
    final uri = Uri.tryParse(url);
    if (uri == null) return;
    try {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {}
  }

  Widget _buildInlineRich(
    String text,
    TextStyle baseStyle, {
    required Color linkColor,
    required Color codeBg,
    required Color codeFg,
  }) {
    final spans = AppMarkdownText.parseInlineSpans(
      text,
      baseStyle,
      linkColor: linkColor,
      codeBackgroundColor: codeBg,
      codeTextColor: codeFg,
      onLinkTap: _openUrl,
      recognizers: _recognizers,
    );
    return Text.rich(TextSpan(children: spans));
  }

  @override
  Widget build(BuildContext context) {
    _clearRecognizers();
    final baseStyle = widget.style ?? AppTypography.body(context, size: 13);
    final linkColor = widget.linkColor ?? AppColors.accentInkOf(context);
    final codeBg = widget.codeBackgroundColor ?? AppColors.accentSoftOf(context);
    final codeFg = widget.codeTextColor ?? AppColors.accentInkOf(context);
    final quoteColor = widget.quoteBorderColor ?? AppColors.accentOf(context);
    final muted = AppColors.mutedOf(context);
    final borderCol = muted.withValues(alpha: 0.25);

    final rawLines = widget.text.replaceAll('\r\n', '\n').split('\n');
    final blocks = <Widget>[];
    final headingRe = RegExp(r'^(#{1,4})\s+(.*)$');
    final bulletRe = RegExp(r'^(\s*)([-*•])\s+(.*)$');
    final orderedRe = RegExp(r'^(\s*)(\d+)\.\s+(.*)$');
    final hrRe = RegExp(r'^(\s*[-*_]{3,}\s*)$');
    final tableSepRe = RegExp(r'^\s*\|?[\s:|\-]+\|[\s:|\-]*$');

    void addGap([double? custom]) {
      if (blocks.isNotEmpty) {
        blocks.add(SizedBox(height: custom ?? widget.paragraphSpacing));
      }
    }

    var idx = 0;
    while (idx < rawLines.length) {
      final line = rawLines[idx];
      final trimmed = line.trim();

      if (trimmed.isEmpty) {
        idx += 1;
        continue;
      }

      // Fenced code block
      if (trimmed.startsWith('```')) {
        final lang = trimmed.substring(3).trim();
        final codeLines = <String>[];
        idx += 1;
        while (idx < rawLines.length && !rawLines[idx].trim().startsWith('```')) {
          codeLines.add(rawLines[idx]);
          idx += 1;
        }
        if (idx < rawLines.length) idx += 1;
        addGap();
        blocks.add(
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(10),
              color: AppColors.insetSurfaceOf(context),
              border: Border.all(color: borderCol),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (lang.isNotEmpty) ...[
                  Text(
                    lang.toUpperCase(),
                    style: AppTypography.mono(context, size: 9, color: muted),
                  ),
                  const SizedBox(height: 4),
                ],
                Text(
                  codeLines.join('\n'),
                  style: baseStyle.copyWith(
                    fontFamily: 'monospace',
                    fontSize: (baseStyle.fontSize ?? 13) * 0.88,
                  ),
                ),
              ],
            ),
          ),
        );
        continue;
      }

      // Horizontal rule
      if (hrRe.hasMatch(trimmed)) {
        addGap(8);
        blocks.add(Divider(height: 1, thickness: 1, color: borderCol));
        idx += 1;
        continue;
      }

      // Simple Markdown table
      if (trimmed.contains('|') &&
          idx + 1 < rawLines.length &&
          tableSepRe.hasMatch(rawLines[idx + 1].trim())) {
        List<String> splitRow(String row) {
          var s = row.trim();
          if (s.startsWith('|')) s = s.substring(1);
          if (s.endsWith('|')) s = s.substring(0, s.length - 1);
          return s.split('|').map((c) => c.trim()).toList();
        }

        final header = splitRow(rawLines[idx]);
        idx += 2;
        final dataRows = <List<String>>[];
        while (idx < rawLines.length && rawLines[idx].trim().contains('|')) {
          dataRows.add(splitRow(rawLines[idx]));
          idx += 1;
        }
        addGap();
        blocks.add(
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Table(
              defaultColumnWidth: const IntrinsicColumnWidth(),
              border: TableBorder.all(color: borderCol, borderRadius: BorderRadius.circular(8)),
              children: [
                TableRow(
                  decoration: BoxDecoration(color: AppColors.insetSurfaceOf(context)),
                  children: [
                    for (final h in header)
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                        child: _buildInlineRich(
                          h,
                          baseStyle.copyWith(
                            fontSize: (baseStyle.fontSize ?? 13) * 0.92,
                            fontWeight: FontWeight.w800,
                          ),
                          linkColor: linkColor,
                          codeBg: codeBg,
                          codeFg: codeFg,
                        ),
                      ),
                  ],
                ),
                for (final row in dataRows)
                  TableRow(
                    children: [
                      for (var c = 0; c < header.length; c++)
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                          child: _buildInlineRich(
                            c < row.length ? row[c] : '',
                            baseStyle.copyWith(fontSize: (baseStyle.fontSize ?? 13) * 0.9),
                            linkColor: linkColor,
                            codeBg: codeBg,
                            codeFg: codeFg,
                          ),
                        ),
                    ],
                  ),
              ],
            ),
          ),
        );
        continue;
      }

      // Heading
      final hMatch = headingRe.firstMatch(trimmed);
      if (hMatch != null) {
        final level = hMatch.group(1)!.length;
        final content = hMatch.group(2)!.trim();
        final baseSize = baseStyle.fontSize ?? 13;
        final scale = level == 1
            ? 1.24
            : level == 2
                ? 1.15
                : level == 3
                    ? 1.08
                    : 1.03;
        addGap(8);
        blocks.add(
          _buildInlineRich(
            content,
            baseStyle.copyWith(
              fontSize: baseSize * scale,
              fontWeight: FontWeight.w800,
              height: 1.28,
            ),
            linkColor: linkColor,
            codeBg: codeBg,
            codeFg: codeFg,
          ),
        );
        idx += 1;
        continue;
      }

      // Blockquote (group consecutive > lines)
      if (trimmed.startsWith('>')) {
        final qLines = <String>[];
        while (idx < rawLines.length && rawLines[idx].trim().startsWith('>')) {
          qLines.add(rawLines[idx].trim().replaceFirst(RegExp(r'^>\s?'), ''));
          idx += 1;
        }
        addGap();
        blocks.add(
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
            decoration: BoxDecoration(
              color: quoteColor.withValues(alpha: 0.08),
              border: Border(left: BorderSide(color: quoteColor, width: 3)),
              borderRadius: const BorderRadius.only(
                topRight: Radius.circular(8),
                bottomRight: Radius.circular(8),
              ),
            ),
            child: _buildInlineRich(
              qLines.join('\n'),
              baseStyle.copyWith(color: muted, fontStyle: FontStyle.italic),
              linkColor: linkColor,
              codeBg: codeBg,
              codeFg: codeFg,
            ),
          ),
        );
        continue;
      }

      // Bullet list item
      final bMatch = bulletRe.firstMatch(line);
      if (bMatch != null) {
        final indentSpaces = bMatch.group(1)!.length;
        final content = bMatch.group(3)!.trim();
        final indentPx = (indentSpaces ~/ 2) * 12.0;
        addGap(3.5);
        blocks.add(
          Padding(
            padding: EdgeInsets.only(left: indentPx),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 14,
                  child: Text('•', style: baseStyle.copyWith(fontWeight: FontWeight.w800)),
                ),
                Expanded(
                  child: _buildInlineRich(
                    content,
                    baseStyle,
                    linkColor: linkColor,
                    codeBg: codeBg,
                    codeFg: codeFg,
                  ),
                ),
              ],
            ),
          ),
        );
        idx += 1;
        continue;
      }

      // Numbered list item
      final nMatch = orderedRe.firstMatch(line);
      if (nMatch != null) {
        final indentSpaces = nMatch.group(1)!.length;
        final numLabel = nMatch.group(2)!;
        final content = nMatch.group(3)!.trim();
        final indentPx = (indentSpaces ~/ 2) * 12.0;
        addGap(3.5);
        blocks.add(
          Padding(
            padding: EdgeInsets.only(left: indentPx),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 22,
                  child: Text(
                    '$numLabel.',
                    style: baseStyle.copyWith(fontWeight: FontWeight.w700),
                  ),
                ),
                Expanded(
                  child: _buildInlineRich(
                    content,
                    baseStyle,
                    linkColor: linkColor,
                    codeBg: codeBg,
                    codeFg: codeFg,
                  ),
                ),
              ],
            ),
          ),
        );
        idx += 1;
        continue;
      }

      // Regular paragraph (group consecutive plain lines)
      final pLines = <String>[trimmed];
      idx += 1;
      while (idx < rawLines.length) {
        final next = rawLines[idx];
        final nextTrim = next.trim();
        if (nextTrim.isEmpty ||
            nextTrim.startsWith('```') ||
            nextTrim.startsWith('>') ||
            headingRe.hasMatch(nextTrim) ||
            bulletRe.hasMatch(next) ||
            orderedRe.hasMatch(next) ||
            hrRe.hasMatch(nextTrim) ||
            (nextTrim.contains('|') &&
                idx + 1 < rawLines.length &&
                tableSepRe.hasMatch(rawLines[idx + 1].trim()))) {
          break;
        }
        pLines.add(nextTrim);
        idx += 1;
      }
      addGap();
      blocks.add(
        _buildInlineRich(
          pLines.join('\n'),
          baseStyle,
          linkColor: linkColor,
          codeBg: codeBg,
          codeFg: codeFg,
        ),
      );
    }

    if (blocks.isEmpty) {
      return const SizedBox.shrink();
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: blocks,
    );
  }
}
