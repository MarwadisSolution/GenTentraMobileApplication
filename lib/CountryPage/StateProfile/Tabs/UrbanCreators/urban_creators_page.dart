import 'package:flutter/material.dart';
import '../../../country_api.dart';
import 'urban_creator_model.dart';
import 'urban_creator_card.dart';

class UrbanCreatorsPage extends StatefulWidget {
  const UrbanCreatorsPage({
    super.key,
    required this.stateId,
    required this.introduction,
    required this.active,
    required this.repository,
  });
  final int stateId;
  final String? introduction;
  final bool active;
  final CountryProfileRepository repository;

  @override
  State<UrbanCreatorsPage> createState() => _UrbanCreatorsPageState();
}

class _UrbanCreatorsPageState extends State<UrbanCreatorsPage> {
  final creators = <int, UrbanCreator>{};
  String? city;
  int nextPage = 0;
  bool loading = false, failed = false, hasNext = true, started = false;

  @override
  void initState() {
    super.initState();
    if (widget.active) load();
  }

  @override
  void didUpdateWidget(UrbanCreatorsPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.active && !started) load();
  }

  Future<void> load() async {
    if (loading || !hasNext) return;
    setState(() {
      started = true;
      loading = true;
      failed = false;
    });
    try {
      final data = await widget.repository.fetchUrbanCreators(
        widget.stateId,
        nextPage,
      );
      if (!mounted) return;
      setState(() {
        for (final creator in data.items) {
          creators[creator.id] = creator;
        }
        nextPage = data.page + 1;
        hasNext = data.hasNext;
        loading = false;
      });
    } catch (_) {
      if (mounted) {
        setState(() {
          failed = true;
          loading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!started) return const SizedBox.shrink();
    final introduction = widget.introduction?.trim() ?? '';
    final theme = Theme.of(context).textTheme;
    final inset = theme.bodyLarge!.fontSize!;
    final cities = creators.values
        .map((c) => c.city)
        .where((c) => c.isNotEmpty)
        .toSet();
    return ColoredBox(
      color: Colors.white,
      child: Padding(
        padding: EdgeInsetsDirectional.fromSTEB(inset, inset, 0, inset),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (introduction.isNotEmpty)
              Padding(
                padding: EdgeInsetsDirectional.only(
                  end: inset,
                  bottom: inset / 2,
                ),
                child: Text(
                  introduction,
                  textHeightBehavior: const TextHeightBehavior(
                    applyHeightToLastDescent: false,
                  ),
                  style: theme.bodyLarge?.copyWith(
                    fontWeight: FontWeight.w300,
                    color: Colors.black87,
                  ),
                ),
              ),
            if (cities.isNotEmpty)
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (final option in <String?>[null, ...cities])
                      Padding(
                        padding: EdgeInsetsDirectional.only(end: inset / 2),
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(inset * 2),
                            color: const Color(0xffb0b0b0),
                            gradient: city == option
                                ? const LinearGradient(
                                    colors: [
                                      Color(0xffff3030),
                                      Color(0xffff754d),
                                    ],
                                  )
                                : null,
                          ),
                          child: ChoiceChip(
                            label: Text(option?.toUpperCase() ?? 'ALL'),
                            selected: city == option,
                            showCheckmark: false,
                            selectedColor: Colors.transparent,
                            backgroundColor: Colors.transparent,
                            side: BorderSide.none,
                            shape: const StadiumBorder(),
                            materialTapTargetSize:
                                MaterialTapTargetSize.shrinkWrap,
                            padding: EdgeInsets.symmetric(
                              horizontal: inset / 2,
                            ),
                            labelStyle: theme.labelMedium?.copyWith(
                              color: Colors.white,
                            ),
                            onSelected: (_) => setState(() => city = option),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            for (final creator in creators.values.where(
              (c) => city == null || city == c.city,
            ))
              Padding(
                padding: EdgeInsetsDirectional.only(end: inset),
                child: UrbanCreatorCard(
                  key: ValueKey(creator.id),
                  creator: creator,
                ),
              ),
            if (loading)
              const Center(child: CircularProgressIndicator())
            else if (failed) ...[
              const Center(child: Text('Unable to load urban creators.')),
              TextButton(onPressed: load, child: const Text('Retry')),
            ] else if (hasNext)
              TextButton(onPressed: load, child: const Text('Load more'))
            else if (creators.isEmpty)
              const Center(child: Text('No urban creators available.')),
          ],
        ),
      ),
    );
  }
}
