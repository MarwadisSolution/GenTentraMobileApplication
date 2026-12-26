import 'package:flutter/material.dart';
import '../../../Reusable Functions/reusable_functions.dart';
import '../../../Reusable Functions/rich_text_editor.dart';
import '../Country_model.dart';
import '../Country_reusable_functions.dart';

/// Uses the description, label, and media of each symbol independently.
class CountryFlagPage extends StatelessWidget {
  final CountryModel country;
  final String? symbolInfo;

  const CountryFlagPage({super.key, required this.country, this.symbolInfo});

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final intro = civicText(symbolInfo);
    print("Symbol Info");
    print(symbolInfo);
    final symbols = <Widget>[];
    for (final symbol in country.symbols) {
      final kind = symbol.kind?.trim().toUpperCase().replaceAll(' ', '_');
      final label = civicText(symbol.label);
      final description = civicText(symbol.description);
      final url = symbol.urls.map(civicText).whereType<String>().firstOrNull;
      // Never assign a symbol by its position in the response.
      final isFlag =
          kind == 'FLAG' || kind == 'NATIONAL_FLAG' || kind == 'STATE_FLAG';
      final isEmblem =
          kind == 'EMBLEM' ||
          kind == 'NATIONAL_EMBLEM' ||
          kind == 'STATE_EMBLEM';
      if (!isFlag && !isEmblem) continue;
      if (label == null && description == null && url == null) continue;

      symbols.add(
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
            if (url != null) Center(child: _symbolImage(url, isFlag, size)),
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
    if (intro == null && symbols.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: size.width * 0.05,
        vertical: size.height * 0.018,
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
          ...symbols,
        ],
      ),
    );
  }

  Widget _symbolImage(String url, bool isFlag, Size size) {
    final width = size.width * (180.0 / 375.0);
    final height = isFlag ? width : width * (193.0 / 180.0);
    final uri = Uri.tryParse(url);
    if (uri == null) return const SizedBox.shrink();
    final fullUrl = Uri.parse(api).resolveUri(uri).toString();
    final image = buildImageWidget(
      fullUrl,
      width: width,
      height: height,
      fit: BoxFit.contain,
    );
    if (!isFlag) return image;
    return Container(
      width: width,
      height: height,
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
  }
}
