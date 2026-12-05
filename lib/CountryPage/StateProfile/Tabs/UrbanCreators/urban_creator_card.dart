import 'package:flutter/material.dart';
import 'urban_creator_model.dart';

class UrbanCreatorCard extends StatefulWidget {
  const UrbanCreatorCard({super.key, required this.creator});
  final UrbanCreator creator;

  @override
  State<UrbanCreatorCard> createState() => _UrbanCreatorCardState();
}

class _UrbanCreatorCardState extends State<UrbanCreatorCard> {
  int imageIndex = 0;

  @override
  Widget build(BuildContext context) {
    final creator = widget.creator;
    final theme = Theme.of(context).textTheme;
    final inset = theme.bodyLarge!.fontSize!;
    return Card(
      color: Colors.white,
      elevation: 0,
      margin: EdgeInsets.only(bottom: inset / 2),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(inset)),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (creator.images.isNotEmpty)
            AspectRatio(
              aspectRatio: 1.12,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  PageView.builder(
                    itemCount: creator.images.length,
                    onPageChanged: (i) => setState(() => imageIndex = i),
                    itemBuilder: (_, i) => Image.network(
                      creator.images[i],
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => const Center(
                        child: Icon(Icons.broken_image_outlined),
                      ),
                    ),
                  ),
                  if (creator.logo.isNotEmpty)
                    Positioned(
                      top: inset,
                      left: inset,
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(inset / 2),
                        child: Image.network(
                          creator.logo,
                          width: inset * 3,
                          height: inset * 3,
                          fit: BoxFit.contain,
                          errorBuilder: (_, _, _) => const SizedBox.shrink(),
                        ),
                      ),
                    ),
                  if (creator.images.length > 1)
                    Positioned(
                      right: inset,
                      bottom: inset,
                      left: inset,
                      child: Wrap(
                        alignment: WrapAlignment.end,
                        spacing: inset / 4,
                        runSpacing: inset / 4,
                        children: [
                          for (var i = 0; i < creator.images.length; i++)
                            Container(
                              width: inset / 2,
                              height: inset / 2,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: i == imageIndex
                                    ? const Color(0xfffe3a31)
                                    : Colors.black38,
                                border: Border.all(color: Colors.white70),
                              ),
                            ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          Padding(
            padding: EdgeInsets.fromLTRB(inset, 0, inset, inset),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (creator.images.isEmpty && creator.logo.isNotEmpty)
                  Image.network(
                    creator.logo,
                    height: inset * 3,
                    fit: BoxFit.contain,
                    errorBuilder: (_, _, _) => const SizedBox.shrink(),
                  ),
                if (creator.name.isNotEmpty)
                  Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: inset,
                      vertical: inset / 2,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.black,
                      borderRadius: BorderRadius.vertical(
                        bottom: Radius.circular(inset),
                      ),
                    ),
                    child: Text(
                      creator.name,
                      style: theme.titleSmall?.copyWith(color: Colors.white),
                    ),
                  ),
                LayoutBuilder(
                  builder: (_, constraints) => Wrap(
                    runSpacing: inset / 2,
                    children: [
                      for (final stat in creator.statistics.entries)
                        SizedBox(
                          width: constraints.maxWidth / 2,
                          child: Padding(
                            padding: EdgeInsets.only(
                              top: inset / 2,
                              right: inset / 2,
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  stat.value,
                                  style: theme.titleSmall?.copyWith(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                Text(stat.key, style: theme.bodySmall),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
