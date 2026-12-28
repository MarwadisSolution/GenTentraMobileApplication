import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show ViewportOffset;
import 'package:flutter_svg/flutter_svg.dart';
import 'package:gen_tentra_mobile_application/Drawer%20Tabs/Party/party_fetched_data.dart'
    show PartyFetchedData;
import 'package:gen_tentra_mobile_application/Drawer%20Tabs/Party/party_page_apis.dart'
    show PartyPageApis;
import 'package:gen_tentra_mobile_application/Favourite/favourite_data.dart';
import 'package:gen_tentra_mobile_application/Reusable%20Functions/sliver_app_bar_reusable.dart';

import '../Reusable Functions/reusable_functions.dart';
import '../Drawer Tabs/CountryPage/StateProfile/state_screen.dart';
import '../Drawer Tabs/Party/PoliticianProfile/politician_profile_screen.dart';
import 'favourite_api.dart';
import 'favourite_page_modal.dart';

class FavouritePage extends StatefulWidget {
  final GlobalKey<ScaffoldState> scaffoldKey;
  final Widget? bottomNavigationBar;

  const FavouritePage({
    super.key,
    required this.scaffoldKey,
    this.bottomNavigationBar,
  });

  @override
  State<FavouritePage> createState() => _FavouritePageState();
}

class _FavouritePageState extends State<FavouritePage> {
  Widget _buildViewMoreCard(String section, double width) {
    const accent = Color(0xFFFE3A31);
    final isParty = section == 'PARTY';
    final isState = section == 'STATE';
    final expanded = expandedSection == section;
    final arrow = RotatedBox(
      quarterTurns: expanded ? 2 : 0,
      child: SvgPicture.asset(FavouritePageData.downArrow),
    );
    final labelStyle = TextStyle(
      fontSize: (width * (isState ? 0.077 : 0.118)).clamp(11.0, 16.0),
      letterSpacing: 0.22,
      color: accent,
    );

    return InkWell(
      onTap: () => toggleSection(section),
      child: Align(
        alignment: Alignment.topCenter,
        child: Padding(
          padding: EdgeInsets.only(top: isParty || isState ? 8 : 0),
          child: Container(
            height:
                width *
                (isParty
                    ? 0.68
                    : isState
                    ? 0.73
                    : 1.34),
            width: double.infinity,
            decoration: BoxDecoration(
              shape: isParty ? BoxShape.circle : BoxShape.rectangle,
              border: Border.all(color: accent),
              borderRadius: isParty
                  ? null
                  : BorderRadius.circular(width * 0.12),
            ),
            child: isParty
                ? Center(child: arrow)
                : Padding(
                    padding: const EdgeInsets.all(8),
                    child: Column(
                      children: [
                        Align(alignment: Alignment.topRight, child: arrow),
                        const Spacer(),
                        SvgPicture.asset(
                          isState
                              ? FavouritePageData.statesFav
                              : FavouritePageData.politiciansFav,
                        ),
                        const SizedBox(height: 6),
                        Flexible(
                          flex: 3,
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text('View', style: labelStyle),
                                Text('All Favorite', style: labelStyle),
                              ],
                            ),
                          ),
                        ),
                        const Spacer(),
                      ],
                    ),
                  ),
          ),
        ),
      ),
    );
  }

  String? expandedSection;

  void toggleSection(String section) {
    setState(() {
      expandedSection = expandedSection == section ? null : section;
    });
  }

  late Future<List<FavouritePageModal>> favouriteFuture;
  late Future<List<FavouritePageModal>> favouritePoliticians;
  late Future<List<FavouriteStateModal>> favouriteStates;
  final apiServiceParty = PartyPageApis();

  final FavouriteApi favouriteApi = FavouriteApi();

  @override
  void initState() {
    super.initState();
    _loadFavourites();
  }

  void _loadFavourites() {
    favouriteFuture = favouriteApi.getDataOfFavourite<FavouritePageModal>(
      "PARTY",
      FavouritePageModal.fromJson,
    );
    favouritePoliticians = favouriteApi.getDataOfFavourite<FavouritePageModal>(
      "POLITICIAN",
      FavouritePageModal.fromJson,
    );
    favouriteStates = favouriteApi.getDataOfFavourite<FavouriteStateModal>(
      "STATE",
      FavouriteStateModal.fromJson,
    );
  }

  Future<void> refreshFavourite() async {
    setState(_loadFavourites);
    await Future.wait([favouriteFuture, favouritePoliticians, favouriteStates]);
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    return Scaffold(
      backgroundColor: ColorScheme.of(context).surface,
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: GradientColorsForBellowAppbar.gradientBelowAppbar,
        ),
        child: Viewport(
          // Keep the Party page header and curve fixed while the list scrolls.
          offset: ViewportOffset.zero(),
          slivers: [
            ReusableSliverAppBar(
              title: 'MY FAVOURITE',
              automaticallyImplyLeading: false,
              height: 1,
              onMenuTap: () => widget.scaffoldKey.currentState?.openDrawer(),
            ),
            SliverFillRemaining(
              child: Padding(
                padding: EdgeInsets.only(top: size.height * 0.02),
                child: Material(
                  color: Colors.white,
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(25),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Theme(
                    data: Theme.of(context).copyWith(
                      splashFactory: NoSplash.splashFactory,
                      highlightColor: Colors.transparent,
                      hoverColor: Colors.transparent,
                    ),
                    child: _buildFavouriteList(size),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: widget.bottomNavigationBar,
    );
  }

  Widget _buildFavouriteList(Size size) {
    final w = size.width;
    final h = size.height;
    final partyColumns = w >= 900
        ? 6
        : w >= 600
        ? 5
        : 3;
    final stateColumns = w >= 900
        ? 5
        : w >= 600
        ? 4
        : 2;

    return RefreshIndicator(
      color: const Color(0xFFFE3A31),
      backgroundColor: ColorScheme.of(context).surface,
      strokeWidth: 2.5,
      onRefresh: refreshFavourite,
      child: CustomScrollView(
        primary: false,
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          SliverToBoxAdapter(child: SizedBox(height: h * 0.02)),
          _buildSection(
            section: 'PARTY',
            title: "My Favorite Party's",
            emptyMessage: 'No favorite Party yet!',
            future: favouriteFuture,
            columns: partyColumns,
            aspectRatio: 0.95,
            itemBuilder: _buildPartyCard,
          ),
          _sectionDivider(h),
          _buildSection(
            section: 'POLITICIAN',
            title: 'My Favorite Politicians',
            emptyMessage: 'No favorite Leader yet!',
            future: favouritePoliticians,
            columns: partyColumns,
            aspectRatio: 0.5,
            itemBuilder: _buildPoliticianCard,
          ),
          _sectionDivider(h),
          _buildSection(
            section: 'STATE',
            title: 'My Favorite States',
            emptyMessage: 'No favorite State yet!',
            future: favouriteStates,
            columns: stateColumns,
            aspectRatio: 1,
            itemBuilder: _buildStateCard,
          ),
        ],
      ),
    );
  }

  Widget _sectionDivider(double h) => SliverToBoxAdapter(
    child: Container(
      margin: EdgeInsets.symmetric(vertical: h * 0.025),
      height: h * 0.009,
      color: Colors.black.withValues(alpha: 0.08),
    ),
  );

  Widget _buildSection<T>({
    required String section,
    required String title,
    required String emptyMessage,
    required Future<List<T>> future,
    required int columns,
    required double aspectRatio,
    required Widget Function(T item, double width) itemBuilder,
  }) {
    final size = MediaQuery.sizeOf(context);
    final w = size.width;
    final h = size.height;
    final previewCount = section == 'STATE' ? 3 : 5;
    return SliverPadding(
      padding: EdgeInsets.symmetric(horizontal: w * 0.04),
      sliver: SliverMainAxisGroup(
        slivers: [
          SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.only(
                bottom: section == 'PARTY' ? 12 : h * 0.025,
              ),
              child: Text(
                title,
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: w * 0.045,
                ),
              ),
            ),
          ),
          FutureBuilder<List<T>>(
            future: future,
            builder: (context, snapshot) {
              if (!snapshot.hasData &&
                  snapshot.connectionState == ConnectionState.waiting) {
                return const SliverToBoxAdapter(
                  child: Center(
                    child: CircularProgressIndicator(
                      strokeWidth: 2.5,
                      color: Color(0xFFFE3A31),
                    ),
                  ),
                );
              }
              final favourites = snapshot.data ?? [];
              if (favourites.isEmpty) {
                return SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.symmetric(vertical: h * 0.05),
                    child: Column(
                      children: [
                        Text(
                          emptyMessage,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: w * 0.05,
                            letterSpacing: 0.31,
                          ),
                        ),
                        Text(
                          "Tap the heart icon on a party to see it here.",
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: w * 0.045,
                            letterSpacing: 0.31,
                            color: ColorScheme.of(
                              context,
                            ).onSurface.withValues(alpha: 0.6),
                          ),
                        ),
                        SvgPicture.asset(FavouritePageData.favIcon),
                      ],
                    ),
                  ),
                );
              }

              final canExpand = favourites.length > previewCount;
              final visibleCount = canExpand && expandedSection != section
                  ? previewCount
                  : favourites.length;
              return SliverGrid.builder(
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: columns,
                  crossAxisSpacing: 5,
                  mainAxisSpacing: section == 'POLITICIAN' ? 0 : 5,
                  childAspectRatio: aspectRatio,
                ),
                itemCount: visibleCount + (canExpand ? 1 : 0),
                itemBuilder: (context, index) => LayoutBuilder(
                  builder: (context, constraints) => index == visibleCount
                      ? _buildViewMoreCard(section, constraints.maxWidth)
                      : itemBuilder(favourites[index], constraints.maxWidth),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildPartyCard(FavouritePageModal party, double width) {
    return InkWell(
      onTap: () async {
        favouriteApi.favOrderChanging(party.id);
        final partyData = await apiServiceParty.fetchPartySingleWithId(
          party.id,
        );

        if (!mounted) return;

        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => PartyFetchedData(partyData: partyData),
          ),
        );
      },
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Flexible(
            child: CircleAvatar(
              radius: width * 0.37,
              backgroundColor: ColorScheme.of(context).surface,
              child: ClipOval(
                child: SizedBox.expand(
                  child: party.partySymbolUrl.isNotEmpty
                      ? buildImageWidget(
                          party.partySymbolUrl,
                          fit: BoxFit.cover,
                        )
                      : const Icon(Icons.image),
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            party.partyInitial,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: (width * 0.134).clamp(12.0, 18.0),
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPoliticianCard(FavouritePageModal politician, double width) {
    final fontSize = (width * 0.134).clamp(12.0, 18.0);
    final names = politician.name.trim().split(RegExp(r'\s+'));
    return InkWell(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => PoliticianProfileScreen(
              politicianId: politician.id,
              photoUrl: politician.partySymbolUrl,
              name: politician.partyInitial,
            ),
          ),
        );
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Flexible(
            child: SizedBox(
              width: double.infinity,
              height: width * 1.34,
              child:ClipRRect(
                borderRadius: BorderRadius.circular(width * 0.12),
                child: ColoredBox(
                  color: const Color(0xFFF5F5F5),
                  child: politician.partySymbolUrl.isEmpty
                      ? Center(
                    child: Icon(
                      Icons.person,
                      size: width,
                      color: Colors.grey,
                    ),
                  )
                      : buildImageWidget(
                    politician.partySymbolUrl,
                    fit: BoxFit.cover,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text.rich(
            TextSpan(
              children: [
                TextSpan(
                  text: names.first,

                  style: TextStyle(
                    fontSize: fontSize,
                    fontWeight: FontWeight.w600,
                    height: 1.25,
                  ),
                ),

                TextSpan(
                  text: '\n${names.skip(1).join(' ')}',
                  style: TextStyle(
                    fontSize: fontSize,
                    fontWeight: FontWeight.w400,
                    height: 1.25,
                    color: Color(0xFF666666),
                  ),
                ),
              ],
            ),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  Widget _buildStateCard(FavouriteStateModal state, double width) {
    return InkWell(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) =>
                StateProfileScreen(stateId: state.id, stateName: state.name),
          ),
        );
      },
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Flexible(
            child: SizedBox(
              width: double.infinity,
              height: width * 0.73,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(width * 0.09),
                child: state.stateImageUrl.isEmpty
                    ? ColoredBox(
                        color: Colors.grey.shade200,
                        child: Icon(
                          Icons.image,
                          size: width * 0.44,
                          color: Colors.grey,
                        ),
                      )
                    : buildImageWidget(state.stateImageUrl, fit: BoxFit.cover),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            state.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: (width * 0.088).clamp(12.0, 18.0),
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
