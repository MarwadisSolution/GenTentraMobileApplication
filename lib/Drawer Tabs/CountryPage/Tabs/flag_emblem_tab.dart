import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../Reusable Functions/reusable_functions.dart' show api;
import '../../../Reusable Functions/rich_text_editor.dart';
import '../Country_model.dart';
import '../Country_reusable_functions.dart';
import '../StateProfile/state_model.dart';

/// Uses the description, label, and media of each symbol independently.
class CountryFlagPage extends StatelessWidget {
  final List<SymbolView> symbols;
  final String? symbolInfo;
  final bool _isState;

  CountryFlagPage({super.key, required CountryModel country})
    : symbols = country.symbols,
      symbolInfo = country.symbolInfo,
      _isState = false;

  CountryFlagPage.forState({super.key, required StateModel state})
    : symbols = state.symbols,
      symbolInfo = state.symbolInfo,
      _isState = true;

  String? _richText(String? value) {
    return civicText(RichTextValue.decode(value).text) == null ? null : value;
  }

  String? _imageUrl(String value) {
    final path = civicText(value);
    if (path == null) return null;
    final uri = Uri.tryParse(path);
    if (uri == null || uri.path.isEmpty || uri.path == '/') return null;
    if (uri.hasScheme) {
      if (!uri.isScheme('http') && !uri.isScheme('https')) return null;
      return uri.host.isEmpty ? null : uri.toString();
    }
    if (uri.hasAuthority || (!path.contains('/') && !uri.path.contains('.'))) {
      return null;
    }
    return Uri.parse(api).resolveUri(uri).toString();
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final intro = _richText(symbolInfo);
    final sections = <Widget>[];
    for (final symbol in symbols) {
      final kind = symbol.kind?.trim().toUpperCase().replaceAll(' ', '_');
      final isFlag =
          kind == 'FLAG' || kind == (_isState ? 'STATE_FLAG' : 'NATIONAL_FLAG');
      final isEmblem =
          kind == 'EMBLEM' ||
          kind == (_isState ? 'STATE_EMBLEM' : 'NATIONAL_EMBLEM');
      if (!isFlag && !isEmblem) continue;

      final label = civicText(symbol.label);
      final description = _richText(symbol.description);
      final urls = symbol.urls.map(_imageUrl).whereType<String>().toList();
      if (label == null && description == null && urls.isEmpty) continue;

      sections.add(
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: size.height * 0.014,
          children: [
            if (description != null)
              AppRichTextEditor(
                fieldKey: 'symbolInfo_${symbol.id}',
                value: description,
                readOnly: true,
              ),
            for (final url in urls)
              Center(child: _symbolImage(url, isFlag, size)),
            if (label != null)
              Text(
                label,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: (size.width * (14.0 / 375.0)).clamp(13.0, 15.0),
                  fontWeight: FontWeight.w600,
                  color: const Color(0xFF333333),
                  letterSpacing: 0.2,
                ),
              ),
          ],
        ),
      );
    }
    if (intro == null && sections.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: size.width * 0.05,
        vertical: size.height * 0.016,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: size.height * 0.035,
        children: [
          if (intro != null)
            AppRichTextEditor(
              fieldKey: 'symbolInfo',
              value: intro,
              readOnly: true,
            ),
          ...sections,
        ],
      ),
    );
  }

  Widget _symbolImage(String url, bool isFlag, Size size) {
    final width = size.width * (180.0 / 375.0);
    final height = isFlag ? width : width * (193.0 / 180.0);
    if (Uri.parse(url).path.toLowerCase().endsWith('.svg')) {
      return SvgPicture.network(
        url,
        key: ValueKey(url),
        width: width,
        height: height,
        fit: BoxFit.contain,
        placeholderBuilder: (_) => const SizedBox.shrink(),
        errorBuilder: (_, _, _) => const SizedBox.shrink(),
      );
    }
    return Image.network(
      url,
      key: ValueKey(url),
      width: width,
      height: height,
      fit: BoxFit.contain,
      errorBuilder: (_, _, _) => const SizedBox.shrink(),
      frameBuilder: (_, image, frame, _) {
        if (frame == null) return const SizedBox.shrink();
        if (!isFlag) return image;
        return Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(width * (8.0 / 180.0)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.05),
                blurRadius: width * (8.0 / 180.0),
                offset: Offset(0, size.height * 0.002),
              ),
            ],
          ),
          clipBehavior: Clip.antiAlias,
          child: image,
        );
      },
    );
  }
}
