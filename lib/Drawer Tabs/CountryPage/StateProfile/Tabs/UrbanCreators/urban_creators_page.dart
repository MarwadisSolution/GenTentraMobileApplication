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
  ScrollPosition? scrollPosition;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    scrollPosition?.removeListener(loadNearEnd);
    scrollPosition = Scrollable.maybeOf(context, axis: Axis.vertical)?.position;
    scrollPosition?.addListener(loadNearEnd);
  }

  void loadNearEnd() {
    if (widget.active && !failed && scrollPosition!.extentAfter < 200) load();
  }

  @override
  void dispose() {
    scrollPosition?.removeListener(loadNearEnd);
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    if (widget.active) load();
  }

  @override
  void didUpdateWidget(UrbanCreatorsPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.active && (!started || (!oldWidget.active && failed))) load();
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
      if (hasNext && scrollPosition != null) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && scrollPosition?.hasContentDimensions == true) loadNearEnd();
        });
      }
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
      color: ColorScheme.of(context).surface,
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
                 style: TextStyle(fontWeight: FontWeight.w300,fontSize: MediaQuery.of(context).size.width*0.045),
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
               Center(child: CircularProgressIndicator(  strokeWidth: 2.5,
                 color: Color(0xFFFE3A31),))
            else if (failed)
              const Center(child: Text('Unable to load urban creators.'))
            else if (creators.isEmpty)
              const Center(child: Text('No urban creators available.')),
          ],
        ),
      ),
    );
  }
}
