import 'package:flutter/material.dart';
import 'package:gen_tentra_mobile_application/Drawer%20Tabs/Party/party_fetched_data.dart' show PartyFetchedData;
import 'package:gen_tentra_mobile_application/Drawer%20Tabs/Party/party_page_apis.dart' show PartyPageApis;
import 'package:gen_tentra_mobile_application/Reusable%20Functions/sliver_app_bar_reusable.dart';

import '../../Reusable Functions/reusable_functions.dart';
import 'favourite_api.dart';
import 'favourite_page_modal.dart';

class FavouritePage extends StatefulWidget {
  final GlobalKey<ScaffoldState> scaffoldKey;
  const FavouritePage({super.key, required this.scaffoldKey,});

  @override
  State<FavouritePage> createState() => _FavouritePageState();
}

class _FavouritePageState extends State<FavouritePage> {
  bool _isLoadingParty = false;
  late Future<List<FavouritePageModal>> favouriteFuture;
  final apiService = PartyPageApis();
  final FavouriteApi favouriteApi = FavouriteApi();
  @override
  void initState() {
    super.initState();
    favouriteFuture = favouriteApi.getDataOfFavourite("PARTY");
  }

  Future<void> refreshFavourite() async {
    setState(() {
      favouriteFuture = favouriteApi.getDataOfFavourite("PARTY");
    });
  }

  @override
  Widget build(BuildContext context) {
    final w = MediaQuery.of(context).size.width;
    final h = MediaQuery.of(context).size.height;
    final isMobile = w < 600;
    final isTablet = w >= 600 && w < 900;
    final isDesktop = w >= 900;

    final gridCount = isDesktop
        ? 6
        : isTablet
        ? 5
        : 3;
    return Scaffold(
      body: Stack(
        children: [
          CustomScrollView(
            slivers: [
              ReusableSliverAppBar(
                title: "MY FAVOURITE",
                automaticallyImplyLeading: false,
                height: h*0.06,
                onMenuTap: () {
                  widget.scaffoldKey.currentState?.openDrawer();
                },
              ),
              SliverFillRemaining(
                child: Stack(
                  children: [
                    Container(

                      height: h * 0.08,
                      width: double.infinity,
                      decoration: BoxDecoration(
                        gradient: GradientColorsForBellowAppbar.gradientBelowAppbar,
                      ),
                    ),
                    Positioned.fill(
                      top: h * 0.02,
                      child: Container(
                        height: h,
                        width: w,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.only(
                            topLeft: Radius.circular(25),
                            topRight: Radius.circular(25),
                          ),
                        ),
                        child: Padding(
                          padding: EdgeInsets.only(
                            top: MediaQuery.of(context).size.height * 0.03,
                            right: MediaQuery.of(context).size.width * 0.04,
                            left: MediaQuery.of(context).size.width * 0.04,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                "My Favorite Party’s",
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: MediaQuery.textScalerOf(context).scale(16),
                                ),
                              ),
                              SizedBox(height: h * 0.015),
                              Expanded(
                                child: FutureBuilder<List<FavouritePageModal>>(
                                  future: favouriteFuture,
                                  builder: (context, snapshot) {
                                    if (snapshot.connectionState ==
                                        ConnectionState.waiting) {
                                      return SizedBox(
                                        height: MediaQuery.of(context).size.height/1.5,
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
                                      return const Center(
                                        child: Padding(
                                          padding: EdgeInsets.symmetric(vertical: 40),
                                          child: Text("No favourite parties found."),
                                        ),
                                      );
                                    }
                                    return GridView.builder(
                                        physics: const AlwaysScrollableScrollPhysics(),
                                        padding: EdgeInsets.fromLTRB(
                                          h * 0.005,
                                          h * 0.005,
                                          h * 0.005,
                                          h * 0.063,
                                        ),
                                        gridDelegate:
                                         SliverGridDelegateWithFixedCrossAxisCount(
                                          crossAxisCount: gridCount,
                                           crossAxisSpacing: 5,
                                           mainAxisSpacing: 5,
                                           childAspectRatio: 0.9,
                                        ),
                                        itemCount: favourites.length,
                                        itemBuilder: (context, index) {
                                          final party = favourites[index];
                                          return InkWell(
                                            onTap: () async {
                                              if (_isLoadingParty) return;

                                              setState(() {
                                                _isLoadingParty = true;
                                              });

                                              try {
                                                final partyData = await apiService.fetchPartySingleWithId(
                                                  party.id,
                                                );

                                                if (!mounted) return;

                                                Navigator.push(
                                                  context,
                                                  MaterialPageRoute(
                                                    builder: (_) => PartyFetchedData(
                                                      partyData: partyData,
                                                    ),
                                                  ),
                                                );
                                              } catch (e) {
                                                if (!mounted) return;

                                                ScaffoldMessenger.of(context).showSnackBar(
                                                  SnackBar(
                                                    backgroundColor: ColorScheme.of(context).error,
                                                    content: Text(
                                                      "Failed to load party details",
                                                      style: TextStyle(
                                                        color: ColorScheme.of(context).surface,
                                                      ),
                                                    ),
                                                  ),
                                                );
                                              } finally {
                                                if (mounted) {
                                                  setState(() {
                                                    _isLoadingParty = false;
                                                  });
                                                }
                                              }
                                            },
                                            child: Column(
                                              mainAxisAlignment: MainAxisAlignment.center,
                                              children: [
                                                Container(
                                                  decoration: BoxDecoration(
                                                    shape: BoxShape.circle,
                                                    // border: Border.all(
                                                    //   color: const Color(0xFFD6D6D6),
                                                    // ),
                                                  ),
                                                  child: CircleAvatar(
                                                    radius:  MediaQuery.of(context).size.width*0.11,
                                                    backgroundColor: Colors.white,
                                                    child: ClipOval(
                                                      child: SizedBox.expand(
                                                        child: party.partySymbolUrl.isNotEmpty
                                                            ? buildImageWidget(
                                                          party.partySymbolUrl,
                                                          // width: w*0.12,
                                                          // height: h*0.06,
                                                          fit: BoxFit.cover,
                                                        )
                                                            : Icon(
                                                          Icons.image,
                                                          color: ColorScheme
                                                              .of(context)
                                                              .onSurface,
                                                        ),
                                                      ),
                                                    ),
                                                  ),
                                                ),
                                                 SizedBox(height: h*0.01),
                                                Text(
                                                  party.partyInitial,
                                                  maxLines: 1,
                                                  overflow:
                                                  TextOverflow.ellipsis,
                                                  textAlign: TextAlign.center,
                                                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                                                ),
                                              ],
                                            ),
                                          );
                                        }
                                    );
                                  },
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              SliverToBoxAdapter(
                child: SizedBox(height: h * 0.063),
              )
            ],
          ),
          if (_isLoadingParty)
            const Center(
              child: CircularProgressIndicator(
                strokeWidth: 2.5,
                color: Color(0xFFFE3A31),
              ),
            ),

        ],
      ),
    );
  }
}
