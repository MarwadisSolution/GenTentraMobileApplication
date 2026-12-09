import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../Reusable Functions/reusable_functions.dart';
import 'ElectionPage_Data.dart';
import 'ElectionPage_Modal.dart';
import 'ElectionPage_api.dart';

Color? parseElectionColor(String? rawColor) {
  if (rawColor == null) return null;
  String cleaned = rawColor.trim();
  if (cleaned.isEmpty) return null;

  if (cleaned.startsWith('0x') || cleaned.startsWith('0X')) {
    cleaned = cleaned.substring(2);
  } else if (cleaned.startsWith('#')) {
    cleaned = cleaned.substring(1);
  }

  if (cleaned.length == 6) {
    cleaned = 'FF$cleaned';
  }
  if (cleaned.length != 8) return null;

  final int? value = int.tryParse(cleaned, radix: 16);
  if (value == null) return null;
  return Color(value);
}

String formatElectionDate(String? rawDate) {

  if (rawDate == null || rawDate.trim().isEmpty) return '';
  final DateTime? parsed = DateTime.tryParse(rawDate.trim());
  if (parsed == null) return '';

  const months = [
    'JAN',
    'FEB',
    'MAR',
    'APR',
    'MAY',
    'JUN',
    'JUL',
    'AUG',
    'SEP',
    'OCT',
    'NOV',
    'DEC',
  ];
  final monthStr = months[parsed.month - 1];
  final yearStr = parsed.year.toString().padRight(4,'0');

  return '$monthStr $yearStr';
}

class ElectionCard extends StatelessWidget {
  final ElectionModel election;
  final bool isPast;
  final VoidCallback? onTap;

  const ElectionCard({
    super.key,
    required this.election,
    this.isPast = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final w = size.width;
    final h = size.height;

    final double cardWidth = w * (355.0 / 375.0);
    final double cardHeight = h * (361.0 / 812.0);

    final String formattedDate = formatElectionDate(election.date);
    final Color badgeColor =
        parseElectionColor(election.bgColour) ?? const Color(0xFFFE3A31);

    return Center(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          margin: EdgeInsets.symmetric(
            vertical: h * 0.01,
          ),
          width: cardWidth,
          height: cardHeight,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(w * 0.045),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.08),
              blurRadius: w * 0.025,
              offset: Offset(0, h * 0.004),
            ),
          ],
        ),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          fit: StackFit.expand,
          children: [
            buildImageWidget(
              election.image,
              fit: BoxFit.fill,
            ),
            IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.black.withValues(alpha: 0.16),
                      Colors.transparent,
                      Colors.black.withValues(alpha: 0.2),
                    ],
                  ),
                ),
              ),
            ),
            // if (!isPast)
            //   Positioned(
            //     top: w * 0.025,
            //     right: w * 0.025,
            //     child: Icon(
            //       Icons.more_vert,
            //       color: Colors.white,
            //       size: (w * 0.055).clamp(18.0, 24.0),
            //     ),
            //   ),
            Positioned(
              left: w * (12.0 / 375.0),
              right: w * (12.0 / 375.0),
              bottom: h * (12.0 / 812.0),
              child: Container(
                width: double.infinity,
                padding: EdgeInsets.fromLTRB(
                  w * (18.0 / 375.0),
                  (formattedDate.isEmpty && !isPast) ? h * (18.0 / 812.0) : 0,
                  w * (18.0 / 375.0),
                  h * (16.0 / 812.0),
                ),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(w * (16.0 / 375.0)),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.08),
                      blurRadius: w * 0.025,
                      offset: Offset(0, h * 0.004),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (formattedDate.isNotEmpty || isPast)
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          if (formattedDate.isNotEmpty)
                            Container(
                              padding: EdgeInsets.symmetric(
                                horizontal: w * (20.0 / 375.0),
                                vertical: h * (8.0 / 812.0),
                              ),
                              decoration: BoxDecoration(
                                color: badgeColor,
                                borderRadius: BorderRadius.only(
                                  bottomLeft: Radius.circular(w * (14.0 / 375.0)),
                                  bottomRight: Radius.circular(w * (14.0 / 375.0)),
                                ),
                              ),
                              child: Text(
                                formattedDate,
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: w * (12.0 / 375.0),
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 0.4,
                                ),
                              ),
                            )
                          else
                            const SizedBox.shrink(),
                          if (isPast)
                            Padding(
                              padding: EdgeInsets.only(top: h * (12.0 / 812.0)),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    ElectionPageData.resultsAction,
                                    style: TextStyle(
                                      color: const Color(0xFFFE3A31),
                                      fontSize: w * (11.0 / 375.0),
                                      fontWeight: FontWeight.w600,
                                      letterSpacing: 0.3,
                                    ),
                                  ),
                                  SizedBox(width: w * (4.0 / 375.0)),
                                  Icon(
                                    Icons.arrow_forward,
                                    color: const Color(0xFFFE3A31),
                                    size: w * (13.0 / 375.0),
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
                    if (formattedDate.isNotEmpty || isPast)
                      SizedBox(height: h * (14.0 / 812.0)),
                    if (election.state.trim().isNotEmpty)
                      Text(
                        election.state.trim().toUpperCase(),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: w * (16.0 / 375.0),
                          fontWeight: FontWeight.w800,
                          color: Colors.black,
                          letterSpacing: 0.2,
                        ),
                      ),
                    if (election.typeOfElection.trim().isNotEmpty) ...[
                      SizedBox(height: h * (3.0 / 812.0)),
                      Text(
                        election.typeOfElection.trim(),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: w * (12.5 / 375.0),
                          fontWeight: FontWeight.w400,
                          color: const Color(0xFF666666),
                        ),
                      ),
                    ],
                    if (election.seat != null) ...[
                      SizedBox(height: h * (6.0 / 812.0)),
                      RichText(
                        text: TextSpan(
                          children: [
                            TextSpan(
                              text: "${election.seat} ",
                              style: TextStyle(
                                fontSize: w * (15.0 / 375.0),
                                fontWeight: FontWeight.w800,
                                color: Colors.black,
                              ),
                            ),
                            TextSpan(
                              text: ElectionPageData.seatsLabel,
                              style: TextStyle(
                                fontSize: w * (12.0 / 375.0),
                                fontWeight: FontWeight.w400,
                                color: const Color(0xFF666666),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            ],
          ),
        ),
      ),
    );
  }
}

class ElectionResultBanner extends StatelessWidget {
  final ElectionModel election;
  final double progress;
  final double visibleBannerHeight;

  const ElectionResultBanner({
    super.key,
    required this.election,
    required this.progress,
    required this.visibleBannerHeight,
  });

  @override
  Widget build(BuildContext context) {
    final mediaQuery = MediaQuery.of(context);
    final double w = mediaQuery.size.width;
    final double h = mediaQuery.size.height;
    final double topPadding = mediaQuery.padding.top;

    final double clampedProgress = progress.clamp(0.0, 1.0);
    final double blur = clampedProgress * 8.0;
    final double darkOpacity = clampedProgress * 0.45;
    final double contentOpacity = (1.0 - clampedProgress * 1.4).clamp(0.0, 1.0);

    final Color bannerColor =
        parseElectionColor(election.bgColour) ?? const Color(0xFFFD8454);

    final String headerTitle =
        (election.headerName != null && election.headerName!.trim().isNotEmpty)
            ? election.headerName!.trim()
            : election.state.trim().toUpperCase();

    final sortedResults = [...election.results]
      ..sort((a, b) => a.partySeqNo.compareTo(b.partySeqNo));
    final String winnerName =
        sortedResults.isNotEmpty && (sortedResults.first.name ?? '').trim().isNotEmpty
            ? sortedResults.first.name!.trim()
            : '';

    final List<String> logos = election.winLogos;
    final double circleSize = (w * 0.21).clamp(64.0, 96.0);
    final double overlap = circleSize * 0.26;
    final double logosWidth = logos.isEmpty
        ? 0
        : circleSize + (logos.length - 1) * (circleSize - overlap);

    return SizedBox(
      height: h * 0.55,
      width: double.infinity,
      child: Stack(
        fit: StackFit.expand,
        children: [
          ColoredBox(color: bannerColor),
          if (election.image.trim().isNotEmpty)
            ImageFiltered(
              imageFilter: ImageFilter.blur(
                sigmaX: blur,
                sigmaY: blur,
              ),
              child: Opacity(
                opacity: 0.35,
                child: buildImageWidget(
                  election.image,
                  fit: BoxFit.cover,
                ),
              ),
            ),
          IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    bannerColor.withValues(alpha: 0.68),
                    bannerColor.withValues(alpha: 0.85),
                  ],
                ),
              ),
            ),
          ),
          IgnorePointer(
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 80),
              color: Colors.black.withValues(alpha: darkOpacity),
            ),
          ),
          Positioned(
            top: topPadding + h * 0.01,
            left: w * 0.03,
            right: w * 0.03,
            child: Row(
              children: [
                SizedBox(
                  width: w * 0.1,
                  height: w * 0.1,
                  child: InkWell(
                    onTap: () => Navigator.pop(context),
                    borderRadius: BorderRadius.circular(w * 0.05),
                    child: Center(
                      child: Transform.rotate(
                        angle: 3.141592653589793,
                        child: SvgPicture.asset(
                          ElectionPageData.arrowIcon,
                          colorFilter: const ColorFilter.mode(
                            Colors.white,
                            BlendMode.srcIn,
                          ),
                          height: (w * 0.038).clamp(14.0, 18.0),
                        ),
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: Text(
                    headerTitle,
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: (w * 0.044).clamp(15.0, 19.0),
                      fontWeight: FontWeight.w500,
                      letterSpacing: 0.4,
                    ),
                  ),
                ),
                SizedBox(width: w * 0.1),
              ],
            ),
          ),
          Positioned(
            top: topPadding + h * 0.065,
            left: w * 0.06,
            right: w * 0.06,
            height: (visibleBannerHeight - topPadding - h * 0.075).clamp(80.0, h * 0.4),
            child: Opacity(
              opacity: contentOpacity,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (logos.isNotEmpty)
                    SizedBox(
                      width: logosWidth,
                      height: circleSize,
                      child: Stack(
                        children: [
                          for (int i = logos.length - 1; i >= 0; i--)
                            Positioned(
                              left: i * (circleSize - overlap),
                              child: Container(
                                width: circleSize,
                                height: circleSize,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: Colors.white,
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withValues(alpha: 0.18),
                                      blurRadius: w * 0.02,
                                      offset: Offset(0, h * 0.003),
                                    ),
                                  ],
                                ),
                                child: ClipOval(
                                  child: buildImageWidget(
                                    logos[i],
                                    width: circleSize,
                                    height: circleSize,
                                    fit: BoxFit.cover,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  if (logos.isNotEmpty && winnerName.isNotEmpty)
                    SizedBox(height: h * 0.014),
                  if (winnerName.isNotEmpty) ...[
                    Text(
                      ElectionPageData.winnerIs,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.92),
                        fontSize: (w * 0.033).clamp(12.0, 15.0),
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                    SizedBox(height: h * 0.002),
                    Text(
                      winnerName,
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: (w * 0.039).clamp(14.0, 18.0),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class ElectionResultItemCard extends StatelessWidget {
  final ElectionResultModel result;
  final bool isWinner;

  const ElectionResultItemCard({
    super.key,
    required this.result,
    required this.isWinner,
  });

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final w = size.width;
    final h = size.height;

    final String seatDisplay = result.seatsWon < 10
        ? result.seatsWon.toString().padLeft(2, '0')
        : result.seatsWon.toString();

    final String logoUrl = (result.winnerPartyLogoUrl ?? '').trim();
    final String partyName = (result.name ?? '').trim();

    final double logoSize = (w * 0.125).clamp(42.0, 58.0);

    return Container(
      margin: EdgeInsets.symmetric(
        horizontal: w * 0.04,
        vertical: h * 0.007,
      ),
      padding: EdgeInsets.symmetric(
        horizontal: w * 0.04,
        vertical: h * 0.015,
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(w * 0.04),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.055),
            blurRadius: w * 0.03,
            offset: Offset(0, h * 0.003),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: logoSize+10,
            height: logoSize+10,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white,
              border: Border.all(
                color: const Color(0xFFE8E8E8),
                width: 1,
              ),
            ),
            child: ClipOval(
              child:
              logoUrl.isNotEmpty
                  ? buildImageWidget(
                      logoUrl,
                      width: logoSize,
                      height: logoSize,
                      fit: BoxFit.fill,
                    )
                  : Center(
                      child: Icon(
                        Icons.flag_outlined,
                        color: Colors.grey,
                        size: w * 0.055,
                      ),
                    ),
            ),
          ),
          SizedBox(width: w * 0.04),
          Expanded(
            child: Text(
              partyName,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: (w * 0.038).clamp(13.0, 16.0),
                fontWeight: isWinner ? FontWeight.w700 : FontWeight.w500,
                color: const Color(0xFF1A1A1A),
                height: 1.25,
              ),
            ),
          ),
          if (isWinner) ...[
            SizedBox(width: w * 0.02),
            Icon(
              Icons.emoji_events_outlined,
              color: const Color(0xFFFE3A31),
              size: (w * 0.062).clamp(20.0, 28.0),
            ),
          ],
          SizedBox(width: w * 0.035),
          Text(
            seatDisplay,
            style: TextStyle(
              fontSize: (w * 0.048).clamp(16.0, 22.0),
              fontWeight: isWinner ? FontWeight.w800 : FontWeight.w400,
              color: isWinner ? Colors.black : const Color(0xFF666666),
            ),
          ),
        ],
      ),
    );
  }
}

class ElectionResultScreen extends StatefulWidget {
  final int electionId;
  final ElectionModel? initialElection;

  const ElectionResultScreen({
    super.key,
    required this.electionId,
    this.initialElection,
  });

  @override
  State<ElectionResultScreen> createState() => _ElectionResultScreenState();
}

class _ElectionResultScreenState extends State<ElectionResultScreen> {
  final ElectionPageApi _api = ElectionPageApi();
  late Future<ElectionModel> _resultFuture;
  final ValueNotifier<double> _sheetProgress = ValueNotifier(0.0);

  @override
  void initState() {
    super.initState();
    _loadResult();
  }

  void _loadResult() {
    _resultFuture = _api.fetchElectionResultById(widget.electionId);
  }

  @override
  void dispose() {
    _sheetProgress.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final mediaQuery = MediaQuery.of(context);
    final double w = mediaQuery.size.width;
    final double h = mediaQuery.size.height;

    final double defaultSheetRatio = h < 700
        ? 0.58
        : h < 800
            ? 0.62
            : 0.64;

    return Scaffold(
      backgroundColor: const Color(0xFFFAFAFA),
      body: FutureBuilder<ElectionModel>(
        future: _resultFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            final Color bgColor =
                parseElectionColor(widget.initialElection?.bgColour) ??
                    const Color(0xFFFE3A31);
            return Stack(
              children: [
                Container(color: bgColor.withValues(alpha: 0.12)),
                const Center(
                  child: CircularProgressIndicator(
                    strokeWidth: 2.5,
                    color: Color(0xFFFE3A31),
                  ),
                ),
              ],
            );
          }

          if (snapshot.hasError) {
            return SafeArea(
              child: Column(
                children: [
                  Align(
                    alignment: Alignment.centerLeft,
                    child: IconButton(
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.arrow_back),
                    ),
                  ),
                  Expanded(
                    child: Center(
                      child: Padding(
                        padding: EdgeInsets.symmetric(horizontal: w * 0.08),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.error_outline_rounded,
                              size: w * 0.14,
                              color: const Color(0xFFFE3A31),
                            ),
                            SizedBox(height: h * 0.015),
                            Text(
                              ElectionPageData.failedToLoadResults,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: (w * 0.04).clamp(14.0, 17.0),
                                fontWeight: FontWeight.w600,
                                color: const Color(0xFF1A1A1A),
                              ),
                            ),
                            SizedBox(height: h * 0.02),
                            ElevatedButton(
                              onPressed: () {
                                setState(_loadResult);
                              },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFFFE3A31),
                                foregroundColor: Colors.white,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(w * 0.03),
                                ),
                              ),
                              child: const Text(ElectionPageData.retry),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          }

          final election = snapshot.data!;
          final sortedResults = [...election.results]
            ..sort((a, b) => a.partySeqNo.compareTo(b.partySeqNo));

          return Stack(
            children: [
              ValueListenableBuilder<double>(
                valueListenable: _sheetProgress,
                builder: (context, progress, child) {
                  return ElectionResultBanner(
                    election: election,
                    progress: progress,
                    visibleBannerHeight: h * (1.0 - defaultSheetRatio),
                  );
                },
              ),
              NotificationListener<DraggableScrollableNotification>(
                onNotification: (notification) {
                  final progress = ((notification.extent - defaultSheetRatio) /
                          (0.9 - defaultSheetRatio))
                      .clamp(0.0, 1.0);
                  if ((progress - _sheetProgress.value).abs() > 0.005) {
                    _sheetProgress.value = progress;
                  }
                  return false;
                },
                child: DraggableScrollableSheet(
                  initialChildSize: defaultSheetRatio,
                  minChildSize: defaultSheetRatio,
                  maxChildSize: 0.9,
                  builder: (context, scrollController) {
                    return Container(
                      clipBehavior: Clip.antiAlias,
                      decoration: BoxDecoration(
                        color: const Color(0xFFFAFAFA),
                        borderRadius: BorderRadius.vertical(
                          top: Radius.circular(w * 0.07),
                        ),
                      ),
                      child: CustomScrollView(
                        controller: scrollController,
                        physics: const AlwaysScrollableScrollPhysics(),
                        slivers: [
                          SliverToBoxAdapter(
                            child: Padding(
                              padding: EdgeInsets.only(
                                top: h * 0.012,
                                bottom: h * 0.01,
                              ),
                              child: Center(
                                child: Container(
                                  height: h * 0.006,
                                  width: w * 0.08,
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(10),
                                    color: Colors.black.withValues(alpha: 0.14),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          if (sortedResults.isEmpty)
                            SliverFillRemaining(
                              hasScrollBody: false,
                              child: Center(
                                child: Text(
                                  ElectionPageData.noResultsFound,
                                  style: TextStyle(
                                    fontSize: (w * 0.038).clamp(13.0, 16.0),
                                    color: const Color(0xFF666666),
                                  ),
                                ),
                              ),
                            )
                          else
                            SliverList(
                              delegate: SliverChildBuilderDelegate(
                                (context, index) {
                                  final result = sortedResults[index];
                                  return ElectionResultItemCard(
                                    result: result,
                                    isWinner: index == 0,
                                  );
                                },
                                childCount: sortedResults.length,
                              ),
                            ),
                          // if (election.description != null &&
                          //     election.description!.trim().isNotEmpty)
                          //   SliverToBoxAdapter(
                          //     child: Container(
                          //       margin: EdgeInsets.symmetric(
                          //         horizontal: w * 0.04,
                          //         vertical: h * 0.01,
                          //       ),
                          //       padding: EdgeInsets.all(w * 0.04),
                          //       decoration: BoxDecoration(
                          //         color: Colors.white,
                          //         borderRadius: BorderRadius.circular(w * 0.04),
                          //         boxShadow: [
                          //           BoxShadow(
                          //             color: Colors.black.withValues(alpha: 0.04),
                          //             blurRadius: w * 0.025,
                          //             offset: Offset(0, h * 0.003),
                          //           ),
                          //         ],
                          //       ),
                          //       child: Text(
                          //         election.description!.trim(),
                          //         style: TextStyle(
                          //           fontSize: (w * 0.034).clamp(12.0, 15.0),
                          //           color: const Color(0xFF555555),
                          //           height: 1.5,
                          //         ),
                          //       ),
                          //     ),
                          //   ),
                          SliverToBoxAdapter(
                            child: SizedBox(
                              height: mediaQuery.padding.bottom + h * 0.03,
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
