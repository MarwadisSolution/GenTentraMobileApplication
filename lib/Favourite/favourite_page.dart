import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:gen_tentra_mobile_application/Drawer%20Tabs/Party/party_fetched_data.dart'
    show PartyFetchedData;
import 'package:gen_tentra_mobile_application/Drawer%20Tabs/Party/party_page_apis.dart'
    show PartyPageApis;
import 'package:gen_tentra_mobile_application/Favourite/favourite_data.dart';
import 'package:gen_tentra_mobile_application/Reusable%20Functions/sliver_app_bar_reusable.dart';

import '../../Reusable Functions/reusable_functions.dart';
import '../Drawer Tabs/CountryPage/StateProfile/state_screen.dart';
import '../Drawer Tabs/Party/PoliticianProfile/politician_profile_screen.dart';
import 'favourite_api.dart';
import 'favourite_page_modal.dart';

class FavouritePage extends StatefulWidget {
  final GlobalKey<ScaffoldState> scaffoldKey;

  const FavouritePage({super.key, required this.scaffoldKey});

  @override
  State<FavouritePage> createState() => _FavouritePageState();
}

class _FavouritePageState extends State<FavouritePage> {
  late double w = MediaQuery.of(context).size.width;
  late double h = MediaQuery.of(context).size.height;

  Widget _buildViewMoreCard({required String section}) {
    return InkWell(
      onTap: () {
        toggleSection(section);
      },
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          section == "PARTY"
              ? Container(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: Color(0xFFFE3A31)),
                  ),
                  child: CircleAvatar(
                    radius: w * 0.1,
                    backgroundColor: Colors.transparent,

                    child: expandedSection == section
                        ? SvgPicture.asset(FavouritePageData.downArrow)
                        : SvgPicture.asset(FavouritePageData.downArrow),
                  ),
                )
              : section == "POLITICIAN"
              ? Container(
                  width: w * 0.55,
                  height: w * 0.4,
                  decoration: BoxDecoration(
                    color: Colors.transparent,
                    border: Border.all(color: Color(0xFFFE3A31)),
                    borderRadius: BorderRadius.circular(w * 0.04),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Padding(
                        padding:  EdgeInsets.only(right: w*0.03),
                        child: Align(
                          alignment: Alignment.topRight,
                          child: SvgPicture.asset(FavouritePageData.downArrow),
                        ),
                      ),
                      SizedBox(height: h * 0.03),
                      SvgPicture.asset(FavouritePageData.politiciansFav),
                      SizedBox(height: h * 0.01),
                      Text(
                        "View",
                        style: TextStyle(
                          fontWeight: FontWeight.w400,
                          fontSize: w * 0.035,
                          letterSpacing: 0.22,
                          color: Color(0xFFFE3A31),
                        ),
                      ),
                      Text("All Favorite", style: TextStyle(
                        fontWeight: FontWeight.w400,
                        fontSize: w * 0.035,
                        letterSpacing: 0.22,
                        color: Color(0xFFFE3A31),
                      ),)
                    ],
                  ),
                ):Container(
            height: w * 0.33,
            decoration: BoxDecoration(
              color: Colors.transparent,
              border: Border.all(color: Color(0xFFFE3A31)),
              borderRadius: BorderRadius.circular(w * 0.04),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Padding(
                  padding:  EdgeInsets.only(right: w*0.03),
                  child: Align(
                    alignment: Alignment.topRight,
                    child: SvgPicture.asset(FavouritePageData.downArrow),
                  ),
                ),
                SizedBox(height: h * 0.03),
                SvgPicture.asset(FavouritePageData.statesFav),
                SizedBox(height: h * 0.01),
                Text(
                  "View",
                  style: TextStyle(
                    fontWeight: FontWeight.w400,
                    fontSize: w * 0.035,
                    letterSpacing: 0.22,
                    color: Color(0xFFFE3A31),
                  ),
                ),
                Text("All Favorite", style: TextStyle(
                  fontWeight: FontWeight.w400,
                  fontSize: w * 0.035,
                  letterSpacing: 0.22,
                  color: Color(0xFFFE3A31),
                ),)
              ],
            ),
          ),
          SizedBox(height: h * 0.01),
Text(""),///-------------------------Only used for making cards alignment proper.
        ],
      ),
    );
  }

  int getVisibleItemCount(int totalItems, String section) {
    if (expandedSection == section) {
      return totalItems;
    }
 if(totalItems>3 && section =="STATE"){
   return 4;
 }
    else if (totalItems > 5 && (section =="PARTY" || section == "POLITICIAN")) {
      return 6;
    }

    return totalItems;
  }

  String? expandedSection;

  void toggleSection(String section) {
    setState(() {
      expandedSection = expandedSection == section ? null : section;
    });
  }

  // bool _isLoadingParty = false;
  // bool _isLoadingPoliticians = false;
  // bool _isLoadingState = false;
  late Future<List<FavouritePageModal>> favouriteFuture;
  late Future<List<FavouritePageModal>> favouritePoliticians;
  late Future<List<FavouriteStateModal>> favouriteStates;
  final apiServiceParty = PartyPageApis();

  final FavouriteApi favouriteApi = FavouriteApi();

  @override
  void initState() {
    super.initState();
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
    setState(() {
      favouriteFuture = favouriteApi.getDataOfFavourite<FavouritePageModal>(
        "PARTY",
        FavouritePageModal.fromJson,
      );
      favouritePoliticians = favouriteApi
          .getDataOfFavourite<FavouritePageModal>(
            "POLITICIAN",
            FavouritePageModal.fromJson,
          );
      favouriteStates = favouriteApi.getDataOfFavourite<FavouriteStateModal>(
        "STATE",
        FavouriteStateModal.fromJson,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final w = MediaQuery.of(context).size.width;
    final h = MediaQuery.of(context).size.height;
    final isMobile = w < 600;
    final isTablet = w >= 600 && w < 900;
    final isDesktop = w >= 900;

    final gridCountForParties = isDesktop
        ? 6
        : isTablet
        ? 5
        : 3;
    final gridCountForStates = isDesktop
        ? 5
        : isTablet
        ? 4
        : 2;
    return Scaffold(
      body: Stack(
        children: [
          RefreshIndicator(
            color: const Color(0xFFFE3A31),
            backgroundColor: ColorScheme.of(context).surface,
            strokeWidth: 2.5,
            onRefresh: refreshFavourite,
            child: CustomScrollView(
              slivers: [
                ReusableSliverAppBar(
                  title: "MY FAVOURITE",
                  automaticallyImplyLeading: false,
                  height: h * 0.055,
                  onMenuTap: () {
                    widget.scaffoldKey.currentState?.openDrawer();
                  },
                ),
                SliverToBoxAdapter(
                  child: Stack(
                    children: [
                      Container(
                        height: h * 0.08,
                        width: double.infinity,
                        decoration: BoxDecoration(
                          gradient:
                              GradientColorsForBellowAppbar.gradientBelowAppbar,
                        ),
                      ),
                      Container(
                        width: double.infinity,
                        decoration: BoxDecoration(
                          color: ColorScheme.of(context).surface,
                          borderRadius: BorderRadius.only(
                            topLeft: Radius.circular(w * 0.04),
                            topRight: Radius.circular(w * 0.04),
                          ),
                        ),
                        child: Padding(
                          padding: EdgeInsets.symmetric(
                            vertical: h * 0.02,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Padding(
                                padding: EdgeInsets.symmetric(horizontal: w * 0.04,),
                                  child: _buildPartySection(w, h, gridCountForParties)),
                              SizedBox(height: h * 0.025),
                              Container(
                                color: const Color(0xFF000000).withValues(alpha: 0.08),
                                width: w,
                                height: h * 0.009,
                              ),
// <<<<<<< HEAD
                              SizedBox(height: h * 0.025),
// =======
//                               SizedBox(height: h * 0.015),
//                               Expanded(
//                                 child: FutureBuilder<List<FavouritePageModal>>(
//                                   future: favouriteFuture,
//                                   builder: (context, snapshot) {
//                                     if (snapshot.connectionState ==
//                                         ConnectionState.waiting) {
//                                       return SizedBox(
//                                         height: MediaQuery.of(context).size.height/1.5,
//                                         child: Center(
//                                           child: CircularProgressIndicator(
//                                             strokeWidth: 2.5,
//                                             color: Color(0xFFFE3A31),
//                                           ),
//                                         ),
//                                       );
//                                     }
//                                     final favourites = snapshot.data ?? [];
//                                     if (favourites.isEmpty) {
//                                       return const Center(
//                                         child: Padding(
//                                           padding: EdgeInsets.symmetric(vertical: 40),
//                                           child: Text("No favourite parties found."),
//                                         ),
//                                       );
//                                     }
//                                     return GridView.builder(
//                                         physics: const AlwaysScrollableScrollPhysics(),
//                                         padding: EdgeInsets.fromLTRB(
//                                           h * 0.005,
//                                           h * 0.005,
//                                           h * 0.005,
//                                           h * 0.063,
//                                         ),
//                                         gridDelegate:
//                                          SliverGridDelegateWithFixedCrossAxisCount(
//                                           crossAxisCount: gridCount,
//                                            crossAxisSpacing: 5,
//                                            mainAxisSpacing: 5,
//                                            childAspectRatio: 0.9,
//                                         ),
//                                         itemCount: favourites.length,
//                                         itemBuilder: (context, index) {
//                                           final party = favourites[index];
//                                           return InkWell(
//                                             onTap: () async {
//                                               if (_isLoadingParty) return;
// >>>>>>> origin/Punit3

                              Padding(
                                padding: EdgeInsets.symmetric(horizontal: w * 0.04,),
                                child: _buildPoliticianSection(w, h, gridCountForParties),
                              ),
                              SizedBox(height: h * 0.025),
                              Container(
                                color: const Color(0xFF000000).withValues(alpha: 0.08),
                                width: w,
                                height: h * 0.009,
                              ),
                              SizedBox(height: h * 0.025),
                              Padding(
                                padding: EdgeInsets.symmetric(horizontal: w * 0.04,),
                                child: _buildStateSection(w, h, gridCountForStates),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                SliverToBoxAdapter(child: SizedBox(height: h * 0.045)),
              ],

            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPartySection(double w, double h, int crossAxisCount) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          "My Favorite Party's",
          style: TextStyle(fontWeight: FontWeight.w700, fontSize: w * 0.045),
        ),

        SizedBox(height: 12),

        FutureBuilder<List<FavouritePageModal>>(
          future: favouriteFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator(   strokeWidth: 2.5,
                color: Color(0xFFFE3A31),));
            }

            final favourites = snapshot.data ?? [];

            if (favourites.isEmpty) {
              return  Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  SizedBox(height: h*0.05,),
                  Text("No favorite Party yet!",style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: w*0.05,
                    letterSpacing: 0.31
                  ),),
                  Text("Tap the heart icon on a party to see it here.",style: TextStyle(
                    fontSize: w*0.045,
                    fontWeight: FontWeight.w400,
                    letterSpacing: 0.31,
                    color: ColorScheme.of(context).onSurface.withOpacity(0.6),
                  ),),
                  SvgPicture.asset(FavouritePageData.favIcon),
                  SizedBox(height: h*0.05,),
                ],
              );
            }

            final visibleCount = getVisibleItemCount(
              favourites.length,
              "PARTY",
            );

            return GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              padding: EdgeInsets.zero,
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: crossAxisCount,
                crossAxisSpacing: 5,
                mainAxisSpacing: 5,
                childAspectRatio: 0.95,
              ),
              itemCount: visibleCount,
              itemBuilder: (context, index) {
                // Sixth item: View More
                if (expandedSection != "PARTY" &&
                    favourites.length > 5 &&
                    index == 5) {
                  return _buildViewMoreCard(section: "PARTY");
                }

                final party = favourites[index];

                return InkWell(
                  onTap: () async {
                    final partyData = await apiServiceParty
                        .fetchPartySingleWithId(party.id);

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
                      CircleAvatar(
                        radius: w * 0.11,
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
                      SizedBox(height: h * 0.01),
                      Text(
                        party.partyInitial,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: w * 0.04,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                );
              },
            );
          },
        ),
      ],
    );
  }

  ///--------------------------------Politicians
  Widget _buildPoliticianSection(double w, double h, int crossAxisCount) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          "My Favorite Politicians",
          style: TextStyle(fontWeight: FontWeight.w700, fontSize: w * 0.045),
        ),
        SizedBox(height: h * 0.025),
        FutureBuilder<List<FavouritePageModal>>(
          future: favouritePoliticians,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator(   strokeWidth: 2.5,
                color: Color(0xFFFE3A31),));
            }

            final favourites = snapshot.data ?? [];

            if (favourites.isEmpty) {
              return Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                SizedBox(height: h*0.05,),
                Text("No favorite Leader yet!",style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: w*0.05,
                    letterSpacing: 0.31
                ),),
                Text("Tap the heart icon on a party to see it here.",style: TextStyle(
                  fontSize: w*0.045,
                  fontWeight: FontWeight.w400,
                  letterSpacing: 0.31,
                  color: ColorScheme.of(context).onSurface.withOpacity(0.6),
                ),),
                SvgPicture.asset(FavouritePageData.favIcon),
                SizedBox(height: h*0.05,),
              ],
              );
            }

            final visibleCount = getVisibleItemCount(
              favourites.length,
              "POLITICIAN",
            );

            return GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              padding: EdgeInsets.zero,
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: crossAxisCount,
                crossAxisSpacing: 5,
                mainAxisSpacing: 0,
                childAspectRatio: 0.5,
              ),
              itemCount: visibleCount,
              itemBuilder: (context, index) {
                if (expandedSection != "POLITICIAN" &&
                    favourites.length > 5 &&
                    index == 5) {
                  return _buildViewMoreCard(section: "POLITICIAN");
                }

                final politician = favourites[index];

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
                      SizedBox(
                        width: w * 0.55,
                        height: w * 0.4,
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(w * 0.04),
                          child: politician.partySymbolUrl.isEmpty
                              ? ColoredBox(
                                  color: Colors.grey.shade200,
                                  child: Icon(
                                    Icons.person,
                                    size: w * 0.4,
                                    color: Colors.grey,
                                  ),
                                )
                              : buildImageWidget(
                                  politician.partySymbolUrl,
                                  width: w * 0.4,
                                  height: w * 0.4,
                                  fit: BoxFit.cover,
                                ),
                        ),
                      ),
                      SizedBox(height: h * 0.01),
                      Text.rich(
                        TextSpan(
                          children: [
                            TextSpan(

                              text: politician.name.split(' ').first,

                              style: TextStyle(
                                fontSize: w * 0.04,
                                fontWeight: FontWeight.w600,
                                height: 1.25,
                              ),
                            ),

                            TextSpan(
                              text: '\n${politician.name.split(' ').skip(1).join(' ')}',
                              style: TextStyle(
                                fontSize: w * 0.04,
                                fontWeight: FontWeight.w400,
                                height: 1.25,
                              ),
                            )
                          ],

                        ),

                      ),

                    ],
                  ),
                );
              },
            );
          },
        ),
      ],
    );
  }

  ///-------------------------States-----------
  Widget _buildStateSection(double w, double h, int crossAxisCount) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          "My Favorite States",
          style: TextStyle(fontWeight: FontWeight.w700, fontSize: w * 0.045),
        ),
        SizedBox(height: h * 0.025),
        FutureBuilder<List<FavouriteStateModal>>(
          future: favouriteStates,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator(   strokeWidth: 2.5,
                color: Color(0xFFFE3A31),));
            }

            final favourites = snapshot.data ?? [];

            if (favourites.isEmpty) {
              return  Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  SizedBox(height: h*0.05,),
                  Text("No favorite State yet!",style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: w*0.05,
                      letterSpacing: 0.31
                  ),),
                  Text("Tap the heart icon on a party to see it here.",style: TextStyle(
                    fontSize: w*0.045,
                    fontWeight: FontWeight.w400,
                    letterSpacing: 0.31,
                    color: ColorScheme.of(context).onSurface.withOpacity(0.6),
                  ),),
                  SvgPicture.asset(FavouritePageData.favIcon),
                  SizedBox(height: h*0.05,),
                ],
              );
            }

            final visibleCount = getVisibleItemCount(
              favourites.length,
              "STATE",
            );

            return GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              padding: EdgeInsets.zero,
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: crossAxisCount,
                crossAxisSpacing: 5,
                mainAxisSpacing: 5,
                childAspectRatio: 1,
              ),
              itemCount: visibleCount,
              itemBuilder: (context, index) {
                if (expandedSection != "STATE" &&
                    favourites.length > 3 &&
                    index == 3) {
                  return _buildViewMoreCard(section: "STATE");
                }

                final state = favourites[index];

                return InkWell(
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => StateProfileScreen(
                          stateId: state.id,
                          stateName: state.name,
                        ),
                      ),
                    );
                  },
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      SizedBox(
                        width: double.infinity,
                        height: w * 0.33,
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(w * 0.04),
                          child: state.stateImageUrl.isEmpty
                              ? ColoredBox(
                                  color: Colors.grey.shade200,
                                  child: Icon(
                                    Icons.image,
                                    size: w * 0.2,
                                    color: Colors.grey,
                                  ),
                                )
                              : buildImageWidget(
                                  state.stateImageUrl,
                                  width: w * 0.4,
                                  height: w * 0.4,
                                  fit: BoxFit.cover,
                                ),
                        ),
                      ),
                      SizedBox(height: h * 0.01),
                      Text(
                        state.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: w * 0.04,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                );
              },
            );
          },
        ),
        SizedBox(height: h * 0.063),
      ],
    );
  }
}
