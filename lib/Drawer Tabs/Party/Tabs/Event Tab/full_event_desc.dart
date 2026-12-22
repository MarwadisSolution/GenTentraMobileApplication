import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:gen_tentra_mobile_application/Drawer%20Tabs/Party/Tabs/Event%20Tab/event_tab_state.dart';
import 'package:gen_tentra_mobile_application/Drawer%20Tabs/Party/Tabs/Event%20Tab/reusable_functions.dart';
import 'package:gen_tentra_mobile_application/Drawer%20Tabs/Party/party_page_data.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../Reusable Functions/reusable_functions.dart';
import '../../reusable_functions.dart';
import '../Feed Tab/reusable_functions.dart';
import 'add_event.dart';
import 'apis.dart';
import 'event._tag_peoples.dart';
import 'event_location_map.dart';
import 'package:gen_tentra_mobile_application/Drawer%20Tabs/Party/Tabs/Event%20Tab/event_modal.dart'
    show EventModel, MediaModel, Tagged;
import 'package:gen_tentra_mobile_application/Drawer%20Tabs/Party/Tabs/Event%20Tab/event_tab_bloc.dart';
import 'package:gen_tentra_mobile_application/Drawer%20Tabs/Party/Tabs/Event%20Tab/event_tab_event.dart';

class FullEventDesc extends StatefulWidget {
  final EventModel eventData;
  final int partyId;
  final bool isAdmin;
  final String fromWhichPage;
  final bool isPolitician;
  final bool useParentEventsBloc;
  final VoidCallback? onJoinOverride;
  final VoidCallback? onDeleteOverride;
  final VoidCallback? onEditOverride;
  final bool isJoiningOverride;
  final bool useSoftJoinedStyle;
  final bool isFullScreen;
  final bool isPreview;
  final Map<String, File> previewFiles;
  const FullEventDesc({
    super.key,
    required this.eventData,
    required this.partyId,
    required this.isAdmin,
    required this.fromWhichPage,
    required this.isPolitician,
    this.useParentEventsBloc = true,
    this.onJoinOverride,
    this.onDeleteOverride,
    this.onEditOverride,
    this.isJoiningOverride = false,
    this.useSoftJoinedStyle = false,
    this.isFullScreen = false,
    this.isPreview = false,
    this.previewFiles = const {},
  });

  @override
  State<FullEventDesc> createState() => _FullEventDescState();
}

class _FullEventDescState extends State<FullEventDesc> {
  Widget _eventImage(String url, {double height = double.infinity}) {
    final file = widget.previewFiles[url];
    if (file != null) {
      return Image.file(
        file,
        width: double.infinity,
        height: height,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => const Icon(Icons.broken_image_outlined),
      );
    }
    return buildImageWidget(
      url,
      width: double.infinity,
      height: height,
      fit: BoxFit.cover,
    );
  }

  bool _hasEventStarted(EventModel event) {
    if (event.eventFrom == null || event.timeFrom == null) {
      return false;
    }

    final startDateTime = DateTime(
      event.eventFrom!.year,
      event.eventFrom!.month,
      event.eventFrom!.day,
      event.timeFrom!.hour,
      event.timeFrom!.minute,
    );

    return DateTime.now().isAfter(startDateTime) ||
        DateTime.now().isAtSameMomentAs(startDateTime);
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final w = size.width;
    final h = size.height;

    Future<void> shareFeed(dynamic event) async {
      final String shareLink = '$api/event/${event.uuid}';
      await SharePlus.instance.share(
        ShareParams(text: 'Check out this post: \n$shareLink'),
      );
    }

    if (!widget.useParentEventsBloc) {
      return _buildSheet(
        context: context,
        w: w,
        h: h,
        eventData: widget.eventData,
        isJoining: widget.isJoiningOverride,
        shareFeed: shareFeed,
      );
    }

    return BlocBuilder<EventsBloc, EventTabState>(
      builder: (context, state) {
        final eventData = widget.eventData.id == null
            ? widget.eventData
            : state.events.firstWhere(
                (event) => event.id == widget.eventData.id,
                orElse: () => widget.eventData,
              );
        return _buildSheet(
          context: context,
          w: w,
          h: h,
          eventData: eventData,
          isJoining: state.joiningEventId == eventData.id,
          shareFeed: shareFeed,
        );
      },
    );
  }

  Widget _buildSheet({
    required BuildContext context,
    required double w,
    required double h,
    required EventModel eventData,
    required bool isJoining,
    required Future<void> Function(dynamic event) shareFeed,
  }) {
    final fromTime = eventData.timeFrom == null
        ? '-'
        : timingConversion(eventData.timeFrom.toString());
    final bool hasBgImage =
        eventData.bgImageUrl != null && eventData.bgImageUrl!.trim().isNotEmpty;
    final String aboutText = (eventData.aboutEvent ?? "").trim();
    final String addrText = (eventData.address?.addressText ?? "").trim();
    final String addrLink = (eventData.address?.addressLink ?? "").trim();
    final bool hasMap = addrText.isNotEmpty || addrLink.isNotEmpty;
    final List<MediaModel> medias = eventData.medias ?? const [];
    final List<Tagged> tags = eventData.tags ?? const [];
    final double topInset =
        widget.isFullScreen ? MediaQuery.paddingOf(context).top : 0.0;

    return SizedBox(
      height: widget.isFullScreen ? h : h * 0.95,
      child: Container(
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          borderRadius: widget.isFullScreen
              ? BorderRadius.zero
              : BorderRadius.vertical(top: Radius.circular(w * .05)),
          color: Colors.white,
        ),
        child: Stack(
          children: [
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              height: (h * 0.56) + topInset,
              child: RepaintBoundary(
                child: hasBgImage
                    ? Stack(
                        fit: StackFit.expand,
                        children: [
                          _eventImage(
                            eventData.bgImageUrl!,
                            height: (h * 0.56) + topInset,
                          ),
                          DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.center,
                                colors: [
                                  Colors.black.withValues(alpha: 0.25),
                                  Colors.transparent,
                                ],
                              ),
                            ),
                          ),
                        ],
                      )
                    : Container(
                        decoration: const BoxDecoration(
                          gradient: GradientColors.primaryGradient,
                        ),
                      ),
              ),
            ),
            Column(
              children: [
                SizedBox(
                  height: topInset + (hasBgImage ? h * 0.125 : h * 0.068),
                ),
                RepaintBoundary(
                  child: ReusableEventCard(
                    eventData: eventData,
                    isAdmin: widget.isAdmin,
                    fromTime: fromTime,
                    isJoining: isJoining,
                    useSoftJoinedStyle: widget.useSoftJoinedStyle,
                    margin: EdgeInsets.symmetric(horizontal: w * 0.042),
                    onShare: widget.isPreview ? null : () => shareFeed(eventData),
                    onJoin: widget.isPreview
                        ? null
                        : widget.onJoinOverride ??
                            () {
                              context.read<EventsBloc>().add(
                                joinUnJoinButtonEvent(eventId: eventData.id!),
                              );
                            },
                    onEdit: widget.onEditOverride ??
                        () async {
                          if (_hasEventStarted(eventData)) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                backgroundColor: Colors.red,
                                content: Text(
                                  "This event cannot be edited because it has already started.",
                                ),
                              ),
                            );
                            return;
                          }

                          Navigator.pop(context);

                          final bool? updated = await Navigator.push<bool>(
                            context,
                            MaterialPageRoute(
                              builder: (_) {
                                return BlocProvider(
                                  create: (_) => EventsBloc(EventApis()),
                                  child: AddEvent(
                                    partyId: widget.partyId,
                                    eventToEdit: eventData,
                                    fromWhichPage: widget.fromWhichPage,
                                    isPolitician: widget.isPolitician,
                                  ),
                                );
                              },
                            ),
                          );

                          if (updated == true && context.mounted) {
                            Navigator.pop(context, true);
                          }
                        },
                    onDelete: widget.onDeleteOverride ??
                        () async {
                          final shouldDelete = await showGeneralDialog<bool>(
                            context: context,
                            barrierDismissible: true,
                            barrierLabel: 'Delete',
                            barrierColor: Colors.black.withValues(alpha: 0.25),
                            transitionDuration:
                                const Duration(milliseconds: 250),
                            pageBuilder: (dialogContext, _, _) {
                              return popUpMessageForDeleteOrCancel(
                                dialogContext,
                                PartyPageData.calenderIcon,
                                "Would you like to Delete Event?",
                                "Once deleted, this event will be permanently removed.",
                                () {},
                              );
                            },
                            transitionBuilder: (
                              context,
                              animation,
                              secondaryAnimation,
                              child,
                            ) {
                              return SlideTransition(
                                position: Tween<Offset>(
                                  begin: const Offset(0, 1),
                                  end: Offset.zero,
                                ).animate(
                                  CurvedAnimation(
                                    parent: animation,
                                    curve: Curves.easeOutCubic,
                                  ),
                                ),
                                child: child,
                              );
                            },
                          );

                          if (shouldDelete != true || !context.mounted) return;

                          if (eventData.id == null) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text("Unable to delete event"),
                              ),
                            );
                            return;
                          }

                          context.read<EventsBloc>().add(
                                DeleteEvent(
                                  eventId: eventData.id!,
                                ),
                              );
                        },
                    fromWhichPage: widget.fromWhichPage,
                    isPolitician: widget.isPolitician,
                  ),
                ),
                SizedBox(height: h * 0.018),
                Expanded(
                  child: Container(
                    width: double.infinity,
                    clipBehavior: Clip.antiAlias,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.vertical(
                        top: Radius.circular(w * .072),
                      ),
                    ),
                    child: ScrollConfiguration(
                      behavior: const ScrollBehavior().copyWith(
                        overscroll: false,
                      ),
                      child: SingleChildScrollView(
                        physics: const ClampingScrollPhysics(),
                        padding: EdgeInsets.fromLTRB(
                          w * 0.045,
                          h * 0.022,
                          w * 0.045,
                          h * 0.035,
                        ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (aboutText.isNotEmpty) ...[
                            Text(
                              PartyPageData.aboutEvent,
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: (w * 0.041).clamp(15.0, 17.5),
                                color: const Color(0xFF1A1A1A),
                              ),
                            ),
                            SizedBox(height: h * 0.01),
                            Text(
                              aboutText,
                              style: TextStyle(
                                fontSize: (w * 0.037).clamp(13.5, 16.0),
                                fontWeight: FontWeight.w400,
                                height: 1.45,
                                color: const Color(0xFF2B2B2B),
                              ),
                            ),
                          ],
                          if (hasMap) ...[
                            if (aboutText.isNotEmpty) SizedBox(height: h * 0.02),
                            if (addrText.isNotEmpty)
                              RepaintBoundary(
                                child: EventLocationMap(
                                  addressText: addrText,
                                  addressLink: addrLink,
                                ),
                              )
                            else
                              _AddressLinkCard(addressLink: addrLink),
                          ],
                          if (medias.isNotEmpty) ...[
                            if (aboutText.isNotEmpty || hasMap)
                              SizedBox(height: h * 0.024),
                            Text(
                              "Event Photos",
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: (w * 0.041).clamp(15.0, 17.5),
                                color: const Color(0xFF1A1A1A),
                              ),
                            ),
                            SizedBox(height: h * 0.012),
                            RepaintBoundary(
                              child: ReusableMediaWidget<MediaModel>(
                                media: medias,
                                singleMediaHeight:
                                    (w * 0.65).clamp(220.0, 300.0),
                                twoMediaHeight: (w * 0.56).clamp(200.0, 270.0),
                                threeOrMoreMediaHeight:
                                    (w * 0.88).clamp(300.0, 380.0),
                                spacing: w * .01,
                                borderRadius: BorderRadius.circular(w * .01),
                                isVideo: (item) => item.mediaType == "VIDEO",
                                mediaPreview: (item) {
                                  final url = item.url ?? "";
                                  if (item.mediaType == "VIDEO") {
                                    return VideoPreview(
                                      url: url,
                                      localFile: widget.previewFiles[url],
                                    );
                                  }
                                  return _eventImage(url);
                                },
                                onMediaTap: (context, index) {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) =>
                                          ReusableMediaViewer<MediaModel>(
                                        media: medias,
                                        initialIndex: index,
                                        isVideo: (item) =>
                                            item.mediaType == "VIDEO",
                                        videoBuilder: (item) => FullScreenVideo(
                                          url: item.url ?? "",
                                          localFile: widget.previewFiles[item.url],
                                        ),
                                        imageUrlBuilder: (item) => item.url,
                                        localFiles: widget.previewFiles,
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ),
                          ],
                          if (tags.isNotEmpty) ...[
                            if (aboutText.isNotEmpty ||
                                hasMap ||
                                medias.isNotEmpty)
                              SizedBox(height: h * 0.022),
                            _TaggedPeoplePill(
                              taggedPeople: tags,
                              onTap: () async {
                                await EventTaggedPeopleDialog.show(
                                  context: context,
                                  taggedPeople: tags,
                                );
                              },
                            ),
                          ],
                        ],
                      ),
                    ),
                    ),
                  ),
                ),
              ],
            ),
            Positioned(
              top: topInset + h * 0.014,
              left: w * 0.045,
              right: w * 0.04,
              child: Row(
                mainAxisAlignment: hasBgImage
                    ? MainAxisAlignment.end
                    : MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  if (!hasBgImage)
                    Text(
                      "EVENT",
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                        fontSize: (w * 0.045).clamp(16.0, 19.0),
                        letterSpacing: w * .0013,
                      ),
                    ),
                  InkWell(
                    onTap: () => Navigator.pop(context),
                    borderRadius: BorderRadius.circular(w * .05),
                    child: Container(
                      padding: EdgeInsets.all(w * .018),
                      decoration: BoxDecoration(
                        color: hasBgImage
                            ? Colors.black.withValues(alpha: 0.25)
                            : Colors.transparent,
                        shape: BoxShape.circle,
                      ),
                      child: SvgPicture.asset(
                        PartyPageData.crossIcon,
                        width: (w * 0.036).clamp(13.0, 16.0),
                        height: (w * 0.036).clamp(13.0, 16.0),
                        colorFilter: const ColorFilter.mode(
                          Colors.white,
                          BlendMode.srcIn,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AddressLinkCard extends StatelessWidget {
  final String addressLink;

  const _AddressLinkCard({required this.addressLink});

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final w = size.width;
    final h = size.height;

    return InkWell(
      onTap: () async {
        final uri = Uri.tryParse(addressLink);
        if (uri != null && await canLaunchUrl(uri)) {
          await launchUrl(uri, mode: LaunchMode.externalApplication);
        }
      },
      borderRadius: BorderRadius.circular(w * 0.036),
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: w * 0.036,
          vertical: h * 0.015,
        ),
        decoration: BoxDecoration(
          color: const Color(0xFFF4F5F7),
          borderRadius: BorderRadius.circular(w * 0.036),
        ),
        child: Row(
          children: [
            Icon(
              Icons.location_on_outlined,
              color: const Color(0xFFFE3A31),
              size: (w * 0.052).clamp(18.0, 22.0),
            ),
            SizedBox(width: w * 0.025),
            Expanded(
              child: Text(
                addressLink,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: (w * 0.035).clamp(12.5, 15.0),
                  fontWeight: FontWeight.w500,
                  color: const Color(0xFF1A1A1A),
                ),
              ),
            ),
            SizedBox(width: w * 0.02),
            Icon(
              Icons.directions_outlined,
              color: const Color(0xFF1A1A1A),
              size: (w * 0.052).clamp(18.0, 22.0),
            ),
          ],
        ),
      ),
    );
  }
}

class _TaggedPeoplePill extends StatelessWidget {
  final List<Tagged> taggedPeople;
  final VoidCallback onTap;

  const _TaggedPeoplePill({
    required this.taggedPeople,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final w = size.width;
    final h = size.height;

    final preview = taggedPeople.take(3).toList();
    final double avatarSize = (w * 0.082).clamp(28.0, 36.0);
    final double overlapStep = avatarSize * 0.58;
    final double stackWidth =
        preview.isEmpty ? 0 : (preview.length - 1) * overlapStep + avatarSize;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(w * 0.08),
      child: Container(
        padding: EdgeInsets.fromLTRB(
          w * 0.026,
          h * 0.009,
          w * 0.038,
          h * 0.009,
        ),
        decoration: BoxDecoration(
          color: const Color(0xFFF0F0F2),
          borderRadius: BorderRadius.circular(w * 0.08),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (preview.isNotEmpty) ...[
              SizedBox(
                height: avatarSize,
                width: stackWidth,
                child: Stack(
                  children: [
                    for (int i = 0; i < preview.length; i++)
                      Positioned(
                        left: i * overlapStep,
                        child: Container(
                          width: avatarSize,
                          height: avatarSize,
                          padding: EdgeInsets.all(avatarSize * .045),
                          decoration: const BoxDecoration(
                            color: Colors.white,
                            shape: BoxShape.circle,
                          ),
                          child: ClipOval(
                            child: buildImageWidget(
                              preview[i].photoUrl ?? "",
                              width: avatarSize,
                              height: avatarSize,
                              fit: BoxFit.cover,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              SizedBox(width: w * 0.025),
            ],
            Text(
              "Tagged People",
              style: TextStyle(
                fontSize: (w * 0.038).clamp(14.0, 16.5),
                fontWeight: FontWeight.w500,
                color: const Color(0xFF1F1F1F),
              ),
            ),
            SizedBox(width: w * 0.015),
            Icon(
              Icons.north_east_rounded,
              size: (w * 0.046).clamp(17.0, 21.0),
              color: const Color(0xFFFE3A31),
            ),
          ],
        ),
      ),
    );
  }
}
