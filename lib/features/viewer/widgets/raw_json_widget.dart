import 'package:flutter/material.dart';

import '../../../data/theme_presets.dart';

class JsonRawWidget extends StatelessWidget {
  const JsonRawWidget({
    super.key,
    required this.json,
    required this.fontSize,
    required this.theme,
    required this.controller,
    this.wordWrap = false,
  });

  final String json;
  final double fontSize;
  final ThemePreset theme;
  final ScrollController? controller;
  final bool wordWrap;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      controller: controller,
      padding: const EdgeInsets.all(16),
      child: SelectableText.rich(
        _highlight(),
        style: TextStyle(
          fontFamily: 'monospace',
          fontSize: fontSize,
          height: 1.5,
          color: Color(theme.punctuationColor),
        ),
      ),
    );
  }

  TextSpan _highlight() {
    final spans = <TextSpan>[];
    final regex = RegExp(
      r'("(?:[^"\\]|\\.)*")\s*:|'
      r'"(?:[^"\\]|\\.)*"|'
      r'\btrue\b|\bfalse\b|'
      r'\bnull\b|'
      r'-?\d+(?:\.\d+)?(?:[eE][+-]?\d+)?|'
      r'[\[\]{},:]',
    );

    int lastEnd = 0;
    for (final match in regex.allMatches(json)) {
      if (match.start > lastEnd) {
        spans.add(
          _span(json.substring(lastEnd, match.start), theme.punctuationColor),
        );
      }

      final text = match.group(0)!;
      int color;

      if (match.group(1) != null) {
        color = theme.keyColor;
      } else if (text == 'true' || text == 'false') {
        color = theme.booleanColor;
      } else if (text == 'null') {
        color = theme.nullColor;
      } else if (text.startsWith('"')) {
        color = theme.stringColor;
      } else if (RegExp(r'^-?\d').hasMatch(text)) {
        color = theme.numberColor;
      } else {
        color = theme.punctuationColor;
      }

      spans.add(_span(text, color));
      lastEnd = match.end;
    }

    if (lastEnd < json.length) {
      spans.add(_span(json.substring(lastEnd), theme.punctuationColor));
    }

    return TextSpan(children: spans);
  }

  TextSpan _span(String text, int color) {
    return TextSpan(
      text: text,
      style: TextStyle(color: Color(color)),
    );
  }
}
