import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:gen_tentra_mobile_application/Drawer%20Tabs/Party/Tabs/Feed%20Tab/adding_feed.dart';
import 'package:gen_tentra_mobile_application/Drawer%20Tabs/Party/Tabs/Feed%20Tab/adding_quote.dart';
import 'package:gen_tentra_mobile_application/Drawer%20Tabs/Party/Tabs/Feed%20Tab/feed_bloc.dart';
import 'package:gen_tentra_mobile_application/Drawer%20Tabs/Party/Tabs/Feed%20Tab/feed_event.dart';
import 'package:gen_tentra_mobile_application/Drawer%20Tabs/Party/Tabs/Feed%20Tab/feed_state.dart';
import 'package:gen_tentra_mobile_application/Drawer%20Tabs/Party/Tabs/Feed%20Tab/reusable_functions.dart';
import 'package:gen_tentra_mobile_application/Drawer%20Tabs/Party/party_page_data.dart';
import 'package:gen_tentra_mobile_application/Drawer%20Tabs/Party/reusable_functions.dart';
import 'package:gen_tentra_mobile_application/Reusable%20Functions/reusable_functions.dart';
import 'package:readmore/readmore.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:visibility_detector/visibility_detector.dart';

import 'apis.dart';
import 'feed_model.dart';
import 'functions.dart';

class FeedTab extends StatefulWidget {
  final int partyId;
  final ScrollController scrollController;
  final bool isVisible;
  final String fromWhichPage;
  final int politicianId;

  const FeedTab({
    super.key,
    required this.partyId,
    required this.scrollController,
    required this.isVisible,
    required this.fromWhichPage,
    required this.politicianId,
  });

  @override
  State<FeedTab> createState() => _FeedTabState();
}

class _FeedTabState extends State<FeedTab> {
  bool? isAdmin;
  bool isPolitician = false;

  void _refreshIfNeeded() {
    if (!widget.isVisible) return;

    final feedBloc = context.read<FeedBloc>();
    final feedState = feedBloc.state;

    const refreshAfter = Duration(seconds: 30);

    final shouldFetch =
        feedState.feeds.isEmpty ||
        feedState.lastFetchedAt == null ||
        DateTime.now().difference(feedState.lastFetchedAt!) > refreshAfter;

    if (shouldFetch && !feedState.isLoading) {
      feedBloc.add(
        LoadFeedEvent(
          partyId: widget.partyId,
          page: 0,
          size: 20,
          fromWhichPage: widget.fromWhichPage,
          politicianId: widget.politicianId,
        ),
      );
    }
  }

  ///-------------------Politician Checking-------------
  Future<void> checkPolitician() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    isPolitician = prefs.getString("role") == "ROLE_POLITICIAN";
  }

  Future<void> isAdminChecking() async {
    final prefs = await SharedPreferences.getInstance();
    final String? adminPartyId = prefs.getString("AdminOfParty");
    final String currentPartyId = widget.partyId.toString();
    final bool admin = adminPartyId == currentPartyId;

    if (!mounted) return;

    setState(() {
      isAdmin = admin;
    });
  }

  void _onScroll() {
    if (!widget.scrollController.hasClients) return;

    final feedBloc = context.read<FeedBloc>();
    final feedState = feedBloc.state;

    if (widget.scrollController.position.extentAfter < 500 &&
        !feedState.isLoadingMore &&
        feedState.hasMore) {
      feedBloc.add(
        LoadFeedEvent(
          partyId: widget.partyId,
          page: feedState.currentPage + 1,
          size: 20,
          fromWhichPage: widget.fromWhichPage,
          politicianId: widget.politicianId,
        ),
      );
    }
  }

  @override
  void didUpdateWidget(covariant FeedTab oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (!oldWidget.isVisible && widget.isVisible) {
      _refreshIfNeeded();
    }
  }

  @override
  void initState() {
    super.initState();

    isAdminChecking();
    checkPolitician();
    if (widget.isVisible) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _refreshIfNeeded();
        }
      });
    }

    widget.scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    widget.scrollController.removeListener(_onScroll);

    // Cancel all pending feed visibility timers.
    for (final timer in _viewTimers.values) {
      timer.cancel();
    }

    _viewTimers.clear();

    super.dispose();
  }

  Future<void> shareFeed(dynamic feed) async {
    final String shareLink =
        'https://gentantrabackend-production.up.railway.app/feed/${feed.uuid}';
    await Share.share('Check out this post: \n$shareLink');
  }

  final Map<int, Timer> _viewTimers = {};

  void _onFeedVisibilityChanged(int? postId, double visibleFraction) {
    if (postId == null) return;
    if (!mounted) return;
    final feedState = context.read<FeedBloc>().state;

    // Already successfully reported.
    if (feedState.viewedPostIds.contains(postId)) {
      return;
    }

    // API request is currently being processed.
    if (feedState.reportingViewIds.contains(postId)) {
      return;
    }

    // ----------------------------------------------------------
    // POST IS >= 50% VISIBLE
    // ----------------------------------------------------------

    if (visibleFraction >= 0.5) {
      // Timer already running.
      if (_viewTimers.containsKey(postId)) {
        return;
      }

      debugPrint("FEED $postId >= 50% visible -> starting 2 second timer");

      _viewTimers[postId] = Timer(const Duration(seconds: 2), () {
        _viewTimers.remove(postId);

        if (!mounted) return;

        final currentState = context.read<FeedBloc>().state;

        if (currentState.viewedPostIds.contains(postId)) {
          return;
        }

        if (currentState.reportingViewIds.contains(postId)) {
          return;
        }

        debugPrint("FEED $postId remained >= 50% visible for 2 seconds");

        context.read<FeedBloc>().add(ReportFeedViewEvent(postId: postId));
      });

      return;
    }

    // ----------------------------------------------------------
    // POST IS < 50% VISIBLE
    // ----------------------------------------------------------

    _cancelViewTimer(postId);
  }

  void _cancelViewTimer(int postId) {
    final timer = _viewTimers.remove(postId);

    if (timer != null) {
      timer.cancel();

      debugPrint("FEED $postId went below 50% -> timer cancelled");
    }
  }

  @override
  Widget build(BuildContext context) {
    final w = MediaQuery.of(context).size.width;
    final h = MediaQuery.of(context).size.height;

    return BlocConsumer<FeedBloc, FeedState>(
      listener: (context, state) {
        if (state.isError) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              duration: const Duration(seconds: 2),
              backgroundColor: Colors.red,
              content: Text(state.errorMessage),
            ),
          );
        }
      },
      builder: (context, state) {
        if (state.isLoading && state.feeds.isEmpty) {
          return Padding(
            padding: EdgeInsets.only(top: h * 0.1),
            child: const Center(
              child: CircularProgressIndicator( strokeWidth: 2.5,
                color: Color(0xFFFE3A31),),
            ),
          );
        }

        if (state.isError) {
          return const SizedBox.shrink();
        }

        if (state.feeds.isEmpty) {
          return Padding(
            padding: EdgeInsets.all(h * 0.045),
            child: Center(
              child: Text(
                "No Feeds found",
                style: TextStyle(
                  color: ColorScheme.of(context).onSurface,
                  fontSize: w * 0.045,
                ),
              ),
            ),
          );
        }

        return ListView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          padding: EdgeInsets.zero,
          itemCount: state.feeds.length + (state.isLoadingMore ? 1 : 0),
          itemBuilder: (context, index) {
            if (index >= state.feeds.length) {
              return Padding(
                padding: EdgeInsets.symmetric(vertical: 20),
                child: Center(
                  child: CircularProgressIndicator(
                    strokeWidth: 2.5,
                    color: Color(0xFFFE3A31),
                  ),
                ),
              );
            }
            final feed = state.feeds[index];
            // print("Feeds:--- ${feed.media![0].url}");
            return VisibilityDetector(
              key: Key('feed_visibility_${feed.id ?? index}'),
              onVisibilityChanged: (info) {
                _onFeedVisibilityChanged(feed.id, info.visibleFraction);
              },
              child: Container(
                key: ValueKey(feed.id ?? index),
                margin: EdgeInsets.only(bottom: h * 0.012),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ListTile(
                      leading: CircleAvatar(
                        radius: w * 0.07,
                        backgroundColor: Colors.white,
                        child: ClipOval(
                          child: SizedBox.expand(
                            child: buildImageWidget(
                              feed.author?.photoUrl ?? "",
                              width: double.infinity,
                              height: double.infinity,
                              fit: BoxFit.cover,
                            ),
                          ),
                        ),
                      ),
                      title: Text(
                        feed.author?.name ?? "-",
                        maxLines: 2,
                        style: TextStyle(
                          fontSize: (w * 0.045),
                          fontWeight: FontWeight.w600,
                          letterSpacing: 0.31,
                        ),
                      ),
                      subtitle: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            getTimeAgo(feed.timestamp),
                            style: TextStyle(
                              fontSize: (w * 0.025).clamp(12.0, 15.0),
                              fontWeight: FontWeight.w400,
                              letterSpacing: 0.21,
                              color: const Color(0xFF666666),
                            ),
                          ),
                          SizedBox(width: w * 0.01),
                          Text(
                            "•",
                            style: TextStyle(
                              fontSize: (w * 0.025).clamp(12.0, 15.0),
                              color: ColorScheme.of(context).error,
                            ),
                          ),
                          SizedBox(width: w * 0.03),
                          Padding(
                            padding: EdgeInsets.only(top: h * 0.0027),
                            child: SvgPicture.asset(
                              PartyPageData.headquarterIcon,
                              height: (h * 0.017),
                            ),
                          ),
                          SizedBox(width: w * 0.01),
                          Text(
                            feed.author?.state ?? "-",
                            style: TextStyle(
                              fontSize: (w * 0.025).clamp(12.0, 15.0),
                              fontWeight: FontWeight.w400,
                              letterSpacing: 0.21,
                              color: const Color(0xFF666666),
                            ),
                          ),
                          SizedBox(width: w * 0.01),
                          Text(
                            feed.author?.country ?? "",
                            style: TextStyle(
                              fontSize: (w * 0.025).clamp(12.0, 15.0),
                              fontWeight: FontWeight.w400,
                              letterSpacing: 0.21,
                              color: const Color(0xFF666666),
                            ),
                          ),
                        ],
                      ),
                      trailing:
                          isAdmin == true ||
                              (isPolitician == true &&
                                  widget.fromWhichPage == "Politician")
                          ? PopupMenuButton<String>(
                              icon: Transform.translate(
                                offset: const Offset(20, 0),
                                child: SvgPicture.asset(
                                  PartyPageData.threeDots,
                                  height: h * 0.004,
                                ),
                              ),
                              onSelected: (value) async {
                                if (value == 'edit') {
                                  final result = feed.kind == "POST"
                                      ? await Navigator.push(
                                          context,
                                          MaterialPageRoute(
                                            builder: (_) => BlocProvider.value(
                                              value: context.read<FeedBloc>(),
                                              child: AddingFeed(
                                                partyId: widget.partyId,
                                                editFeed: feed,
                                                fromWhichPage:
                                                    widget.fromWhichPage,
                                                politicianId:
                                                    widget.politicianId,
                                              ),
                                            ),
                                          ),
                                        )
                                      : await Navigator.push(
                                          context,
                                          MaterialPageRoute(
                                            builder: (_) => BlocProvider.value(
                                              value: context.read<FeedBloc>(),
                                              child: AddingQuote(
                                                partyId: widget.partyId,
                                                editQuote: feed,
                                                fromWhichPage:
                                                    widget.fromWhichPage,
                                                politicianId:
                                                    widget.politicianId,
                                              ),
                                            ),
                                          ),
                                        );

                                  if (result == true && mounted) {
                                    setState(() {});
                                  }
                                } else if (value == 'share') {
                                  shareFeed(feed);
                                } else if (value == 'delete') {
                                  final shouldDelete =
                                      await showGeneralDialog<bool>(
                                        context: context,
                                        barrierDismissible: true,
                                        barrierLabel: 'Delete',
                                        barrierColor: Colors.black.withValues(
                                          alpha: 0.25,
                                        ),
                                        transitionDuration: const Duration(
                                          milliseconds: 250,
                                        ),
                                        pageBuilder: (dialogContext, _, _) {
                                          return popUpMessageForDeleteOrCancel(
                                            dialogContext,
                                            feed.kind == "POST"
                                                ? PartyPageData.addFeedIcon
                                                : PartyPageData
                                                      .coloredQuoteIcon,
                                            "Would you like to Delete?",
                                            "Once deleted, this post will be permanently removed.",
                                            () {},
                                          );
                                        },
                                        transitionBuilder:
                                            (
                                              context,
                                              animation,
                                              secondaryAnimation,
                                              child,
                                            ) {
                                              return SlideTransition(
                                                position:
                                                    Tween<Offset>(
                                                      begin: const Offset(0, 1),
                                                      end: Offset.zero,
                                                    ).animate(
                                                      CurvedAnimation(
                                                        parent: animation,
                                                        curve:
                                                            Curves.easeOutCubic,
                                                      ),
                                                    ),
                                                child: child,
                                              );
                                            },
                                      );

                                  if (shouldDelete == true && mounted) {
                                    context.read<FeedBloc>().add(
                                      DeleteFeedEvent(
                                        feed.id!,
                                        widget.partyId,
                                        fromWhichPage: widget.fromWhichPage,
                                        politicianId: widget.politicianId,
                                      ),
                                    );
                                  }
                                }
                              },
                              itemBuilder: (BuildContext context) => [
                                PopupMenuItem(
                                  value: 'edit',
                                  child: Row(
                                    children: [
                                      SvgPicture.asset(
                                        PartyPageData.editIcon,
                                        width: 18,
                                      ),
                                      const SizedBox(width: 8),
                                      const Text("Edit"),
                                    ],
                                  ),
                                ),
                                PopupMenuItem(
                                  value: 'share',
                                  child: Row(
                                    children: [
                                      SvgPicture.asset(
                                        PartyPageData.share,
                                        width: 18,
                                      ),
                                      const SizedBox(width: 8),
                                      const Text("Share"),
                                    ],
                                  ),
                                ),
                                PopupMenuItem(
                                  value: 'delete',
                                  child: Row(
                                    children: [
                                      SvgPicture.asset(
                                        PartyPageData.deleteIcon,
                                        width: 18,
                                      ),
                                      const SizedBox(width: 8),
                                      const Text("Delete"),
                                    ],
                                  ),
                                ),
                              ],
                            )
                          : null,
                    ),

                    // Post content
                    ShowingTaggedPersons(tagged: feed.tagged),
                    Padding(
                      padding: EdgeInsets.only(
                        top: h * 0.001,
                        right: w * 0.044,
                        left: w * 0.044,
                      ),
                      child: feed.kind == 'POST'
                          ? ReadMoreText(
                              feed.body ?? "-",
                              trimLines: 3,
                              trimMode: TrimMode.Line,
                              trimCollapsedText: "\nRead More",
                              trimExpandedText: "\nShow Less",
                              moreStyle: const TextStyle(
                                color: Color(0xFFFE3A31),
                                fontWeight: FontWeight.w600,
                              ),
                              lessStyle: const TextStyle(
                                color: Color(0xFFFE3A31),
                                fontWeight: FontWeight.w600,
                              ),
                              style: TextStyle(
                                fontSize: (w * 0.042),
                                color: Colors.black,
                                fontWeight: FontWeight.w400,
                              ),
                            )
                          : null,
                    ),

                    if (feed.media != null &&
                        feed.media!.isNotEmpty &&
                        feed.kind == "POST" &&
                        feed.hidden == false) ...[
                      SizedBox(height: h * 0.012),
                      FeedMediaWidget<FeedMedia>(
                        media: feed.media ?? [],
                        getMediaUrl: (item) => item.url,
                        getMediaType: (item) => item.mediaType,
                      )
                    ] else if (feed.kind == "QUOTE" && feed.hidden == false) ...[
                      SizedBox(height: h * 0.012),
                      FeedQuoteWidget(
                        feed.id,
                        feed.quote!["quote"],
                        feed.quote!["author"],
                        feed.media!,
                        context,
                      ),
                    ],

                    // Views and Interactions
                    Padding(
                      padding: EdgeInsets.only(
                        top: feed.kind == "QUOTE" ? 0 : h * 0.012,
                      ),
                      child: Column(
                        children: [
                          if (feed.kind == "QUOTE" || feed.media!.isEmpty)
                            Divider(
                              color: ColorScheme.of(
                                context,
                              ).onSurface.withValues(alpha: 0.08),
                              thickness: 1,
                            ),
                          Padding(
                            padding: EdgeInsets.only(
                              right: w * 0.034,
                              left: w * 0.044,
                            ),
                            child: Row(
                              children: [
                                Text(
                                  feed.viewCount.toString(),
                                  style: TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: (w * 0.05),
                                  ),
                                ),
                                SizedBox(width: w * 0.03),
                                Text(
                                  "Views",
                                  style: TextStyle(
                                    fontSize: (w * 0.025).clamp(12.0, 15.0),
                                    fontWeight: FontWeight.w400,
                                    color: ColorScheme.of(
                                      context,
                                    ).onSurface.withValues(alpha: 0.6),
                                  ),
                                ),
                                const Spacer(),
                                LikeButton(
                                  key: ValueKey('like_${feed.id}'),
                                  feedId: feed.id,
                                ),
                                SizedBox(width: w * 0.08),
                                Padding(
                                  padding: EdgeInsets.only(right: w * 0.015),
                                  child: InkWell(
                                    onTap: () => shareFeed(feed),
                                    child: SvgPicture.asset(
                                      PartyPageData.share,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    SizedBox(height: h * 0.01),
                    Container(
                      color: const Color(0xFF000000).withValues(alpha: 0.08),
                      width: w,
                      height: h * 0.009,
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}

//
// class LikeButton extends StatefulWidget {
//   final int? feedId;
//   final bool reacted;
//
//   const LikeButton({super.key, required this.feedId, required this.reacted});
//
//   @override
//   State<LikeButton> createState() => _LikeButtonState();
// }
//
// class _LikeButtonState extends State<LikeButton> {
//   final FeedApis feedApis = FeedApis();
//   late bool isLiked;
//   bool isLoading = false;
//
//   @override
//   void initState() {
//     super.initState();
//     isLiked = widget.reacted;
//   }
//
//   @override
//   void didUpdateWidget(covariant LikeButton oldWidget) {
//     super.didUpdateWidget(oldWidget);
//     if (oldWidget.reacted != widget.reacted) {
//       setState(() {
//         isLiked = widget.reacted;
//       });
//     }
//   }
//
//   Future<void> likePost() async {
//     if (widget.feedId == null || isLoading) return;
//
//     final previousLikedState = isLiked;
//
//     setState(() {
//       isLoading = true;
//       isLiked = !previousLikedState;
//     });
//
//     try {
//       final success = await feedApis.likeThePost(widget.feedId!);
//
//       if (!mounted) return;
//
//       if (!success) {
//         setState(() {
//           isLiked = previousLikedState;
//           isLoading = false;
//         });
//         return;
//       }
//
//       setState(() {
//         isLoading = false;
//       });
//     } catch (e) {
//       debugPrint("Error liking/unliking post: $e");
//
//       if (!mounted) return;
//
//       setState(() {
//         isLiked = previousLikedState;
//         isLoading = false;
//       });
//     }
//   }
//
//   @override
//   Widget build(BuildContext context) {
//     return InkWell(
//       onTap: likePost,
//       child: Center(
//         child: Icon(
//           Icons.thumb_up,
//           size: MediaQuery.of(context).size.height * 0.028,
//           color: isLiked
//               ? Color(0xFFFE3A31)
//               : ColorScheme.of(context).onSurface.withValues(alpha: 0.22),
//         ),
//       ),
//     );
//   }
// }
