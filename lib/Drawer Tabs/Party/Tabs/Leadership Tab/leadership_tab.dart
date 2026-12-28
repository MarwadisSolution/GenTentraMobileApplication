import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:gen_tentra_mobile_application/Drawer%20Tabs/Party/party_page_data.dart';
import 'package:gen_tentra_mobile_application/Drawer%20Tabs/Party/party_page_modal.dart';
import 'package:gen_tentra_mobile_application/Reusable%20Functions/reusable_functions.dart';

import '../../../../Reusable Functions/leadership_card_sizes.dart';
import '../../../CountryPage/Country_reusable_functions.dart';
import '../../PoliticianProfile/politician_page_data.dart';
import 'member_directory.dart';

class LeadershipTab extends StatefulWidget {
  final String? partyState;
  final List<LeaderGroupModel> leaders;
  final List<MemberDirectoryModel> members;
  final Map<String, List<MemberDirectoryModel>> membersByRegion;
  const LeadershipTab({
    super.key,
    this.partyState,
    required this.leaders,
    required this.members,
    required this.membersByRegion,
  });

  @override
  State<LeadershipTab> createState() => _LeadershipTabState();
}

class _LeadershipTabState extends State<LeadershipTab> {
  final _leaderController = PageController(viewportFraction: 0.85);

  @override
  void dispose() {
    _leaderController.dispose();
    super.dispose();
  }

  String _getLeaderSurname(LeaderModel leader) {
    if (leader.surname != null && leader.surname!.trim().isNotEmpty) {
      return leader.surname!.trim();
    }
    try {
      final matchingMember = widget.members.firstWhere(
        (m) => m.politicianId == leader.politicianId,
      );
      if (matchingMember.surname != null &&
          matchingMember.surname!.trim().isNotEmpty) {
        return matchingMember.surname!.trim();
      }
    } catch (_) {}

    final parts = leader.name.trim().split(RegExp(r'\s+'));
    if (parts.length > 1) {
      return parts.sublist(1).join(' ');
    }

    return leader.designation;
  }

  String _getLeaderFirstName(LeaderModel leader) {
    final surname = _getLeaderSurname(leader);
    final name = leader.name.trim();
    if (surname.isNotEmpty &&
        surname != leader.designation &&
        name.toLowerCase().endsWith(surname.toLowerCase()) &&
        name.length > surname.length) {
      return name.substring(0, name.length - surname.length).trim();
    }
    return name;
  }
  Widget _buildLeaderPortrait(LeaderModel leader, {bool featured = false}) {
    final width = MediaQuery.sizeOf(context).width;

    final imagePath = leader.coverImage?.isNotEmpty == true
        ? leader.coverImage!
        : leader.imagePath ?? '';

    final double imageHeight = featured
        ? LeadershipCardSizes(width).featuredImageHeight
        : LeadershipCardSizes(width).memberImageHeight;

    final double imageWidth = featured
        ? width * 0.85
        : double.infinity;

    final double badgeBottom = imageHeight * (20.0 / 339.0);
    final double badgeRight = imageWidth == double.infinity
        ? width * (20.0 / 280.0)
        : imageWidth * (20.0 / 280.0);

    final double badgeHorizontalPadding = width * (12.0 / 280.0);
    final double badgeVerticalPadding = imageHeight * (5.0 / 339.0);
    final double badgeRadius = width * (14.0 / 280.0);

    return ClipRRect(
      borderRadius: BorderRadius.circular(width * (featured ? 0.05 : 0.04)),
      child: InkWell(
        onTap: () {
          PoliticianPageData.navigateTo(
            context,
            politicianId: leader.politicianId,
            photoUrl: leader.imagePath,
            name: leader.name,
          );
        },
        child: Stack(
          fit: StackFit.expand,
          children: [
            ColoredBox(
              color: const Color(0xFFF5F5F5),
              child: imagePath == null || imagePath.isEmpty
                  ? Center(
                child: Icon(
                  Icons.person,
                  size: width * (featured ? 0.6 : 0.4),
                  color: Colors.grey,
                ),
              )
                  : CivicPortrait(
                imagePath,
                fit: BoxFit.cover,
              ),
            ),

            if (featured && leader.name.isNotEmpty)
              Positioned(
                bottom: badgeBottom,
                right: badgeRight,
                child: Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: badgeHorizontalPadding,
                    vertical: badgeVerticalPadding,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.5),
                    borderRadius: BorderRadius.circular(badgeRadius),
                  ),
                  child: Text(leader.name,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: (width * (12.0 / 375.0)).clamp(11.0, 13.0),
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
  // Widget _buildLeaderPortrait(LeaderModel leader, {bool featured = false}) {
  //   final width = MediaQuery.sizeOf(context).width;
  //   final imagePath = leader.coverImage?.isNotEmpty == true
  //       ? leader.coverImage
  //       : leader.imagePath;
  //   return ClipRRect(
  //     borderRadius: BorderRadius.circular(width * (featured ? 0.05 : 0.04)),
  //     child: InkWell(
  //       onTap: () {
  //         PoliticianPageData.navigateTo(
  //           context,
  //           politicianId: leader.politicianId,
  //           photoUrl: leader.imagePath,
  //           name: leader.name,
  //         );
  //       },
  //       child: imagePath == null || imagePath.isEmpty
  //           ? ColoredBox(
  //               color: Colors.grey.shade200,
  //               child: Center(
  //                 child: Icon(
  //                   Icons.person,
  //                   size: width * (featured ? 0.6 : 0.4),
  //                   color: Colors.grey,
  //                 ),
  //               ),
  //             )
  //           : buildImageWidget(imagePath, fit: BoxFit.cover,
  //           name: featured==true?  _getLeaderFirstName(leader) :""
  //       ),
  //     ),
  //   );
  // }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final w = size.width;
    final h = size.height;

    final cardSizes = LeadershipCardSizes(w);

    if (widget.leaders.isEmpty) {
      return Padding(
        padding: EdgeInsets.only(top: h * 0.05),
        child: Center(
          child: Text(
            'No Groups Present',
            style: TextStyle(color: Colors.black, fontSize: w * 0.045),
          ),
        ),
      );
    }

    // Display leaders from the first group.
    final firstGroupLeaders = widget.leaders.first;
    final leaders = firstGroupLeaders.leaders;

    print(leaders.first.surname);
    final List<LeaderModel> secondLeaders = widget.leaders.length > 1
        ? widget.leaders[1].leaders
        : [];

    if (leaders.isEmpty) {
      return Padding(
        padding: EdgeInsets.all(h * 0.045),
        child: Center(
          child: Text(
            "No leaders found",
            style: TextStyle(
              color: ColorScheme.of(context).onSurface,
              fontSize: w * 0.045,
            ),
          ),
        ),
      );
    }

    return Column(
      children: [
// <<<<<<< HEAD
//         SizedBox(
//           height: w * (339.0 / 280.0),
//     // final double cardWidth = screenWidth * (280.0 / 375.0);
//     // final double cardImageHeight = cardWidth * (339.0 / 280.0);,
//           child: PageView.builder(
//             scrollDirection: Axis.horizontal,
//             pageSnapping: true,
//             controller: PageController(
//               viewportFraction: 0.85,
// =======
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: SizedBox(
            height: cardSizes.featuredImageHeight,
            child: PageView.builder(
              controller: _leaderController,
              itemCount: leaders.length,
              itemBuilder: (context, index) => Padding(
                padding: EdgeInsets.symmetric(horizontal: w * 0.017),
                child: _buildLeaderPortrait(leaders[index], featured: true),
              ),
//>>>>>>> origin/Punit
            ),
          ),
        ),
        SizedBox(height: h * 0.01),
        GridView.builder(
          padding: EdgeInsets.symmetric(
            horizontal: w * 0.025,
            vertical: w * 0.005,
          ),
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),

          gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
            maxCrossAxisExtent: 127,
            mainAxisExtent: cardSizes.memberCardHeight,
            crossAxisSpacing: w * 0.03,
          ),

          // Always show up to 14 members + 1 View More card.
          itemCount: secondLeaders.length > 14 ? 15 : secondLeaders.length + 1,

          itemBuilder: (context, index) {
            if (index == 14 || index == secondLeaders.length) {
              return Align(
                alignment: Alignment.topCenter,
                child: GestureDetector(
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => MemberDirectory(
                          partyState: widget.partyState,
                          leaders: widget.leaders,
                          members: widget.members,
                          membersByRegion: widget.membersByRegion,
                          title: "INDIA PRESENCE",
                        ),
                      ),
                    );
                  },
                  child: Container(
                    width: double.infinity,
                    height: cardSizes.memberImageHeight,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(w * 0.04),
                      border: Border.all(color: const Color(0xFFFD8454)),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.center,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        SvgPicture.asset(
                          PartyPageData.viewAllIcon,
                          color: Color(0xFFFE3A31),
                        ),
                        SizedBox(height: h * 0.01),
                        Flexible(
                          child: Text(
                            PartyPageData.viewAll,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontWeight: FontWeight.w400,
                              letterSpacing: 0.22,
                              fontSize: (w * 0.03).clamp(10.0, 12.0),
                              color: const Color(0xFFFE3A31),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }

            final leader = secondLeaders[index];
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: double.infinity,
                  height: cardSizes.memberImageHeight,
                  child: _buildLeaderPortrait(leader),
                ),
                SizedBox(height: w * 0.02),
                Text(
                  _getLeaderFirstName(leader),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    height: 1.15,
                    fontSize: w * 0.04,
                    fontWeight: FontWeight.w600,
                    color: Colors.black,
                  ),
                ),
                Text(
                  _getLeaderSurname(leader),

                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    height: 1.15,
                    fontSize: w * 0.04 - 1,
                    color: Colors.black,
                  ),
                ),
              ],
            );
          },
        ),
        Container(
          height: h * 0.008,
          width: double.infinity,
          decoration: BoxDecoration(
            color: ColorScheme.of(context).onSurface.withValues(alpha: 0.08),
          ),
        ),
        if (widget.members.isNotEmpty)
          Material(
            color: Theme.of(context).colorScheme.surface,
            child: ListTile(
              titleAlignment: ListTileTitleAlignment.center,
              contentPadding: EdgeInsets.symmetric(
                horizontal: w * 0.04,
                vertical: 2,
              ),
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => MemberDirectory(
                          partyState: widget.partyState,
                      leaders: widget.leaders,
                      members: widget.members,
                      membersByRegion: widget.membersByRegion,
                      title: "INDIA PRESENCE",
                    ),
                  ),
                );
              },
              leading: buildMembersPreview(widget.members, context),
              title: Text(
                PartyPageData.indiaPresence,
                style: TextStyle(
                  fontWeight: FontWeight.w400,
                  fontSize: w * 0.038,
                  letterSpacing: 0.5,
                ),
              ),
              subtitle: Text(
               widget.members.length.toString(),
                style: TextStyle(
                  fontSize: w * 0.045,
                  fontWeight: FontWeight.w700,
                ),
              ),
              trailing: SizedBox(
                width: w * 0.06,
                height: h * 0.048,
                child: Center(
                  child: SvgPicture.asset(
                   PartyPageData.arrow,
                    color: const Color(0xFFFE3A31),
                    width: 18,
                    height: 18,
                  ),
                ),
              ),
            ),
          ),
        if (widget.members.isNotEmpty)
        Container(
          height: h * 0.008,
          width: double.infinity,
          decoration: BoxDecoration(
            color: ColorScheme.of(context).onSurface.withValues(alpha: 0.08),
          ),
        ),
        // Show all groups except group 1 and group 2.
        ...widget.leaders.skip(2).map((group) {
          if (group.leaders.isEmpty) {
            return const SizedBox.shrink();
          }
          else{
            Container(
              height: h * 0.008,
              width: double.infinity,
              decoration: BoxDecoration(
                color: ColorScheme.of(context).onSurface.withValues(alpha: 0.08),
              ),
            );
          }

          final previewLeaders = group.leaders.isNotEmpty
              ? group.leaders
              : widget.members;

          return Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Divider(
                height: 1,
                thickness: 1,
                color: ColorScheme.of(context)
                    .onSurface
                    .withValues(alpha: 0.08),
              ),
              Material(
                color: Theme.of(context).colorScheme.surface,
                child: ListTile(
                  titleAlignment: ListTileTitleAlignment.center,
                  contentPadding: EdgeInsets.symmetric(
                    horizontal: w * 0.04,
                    vertical: 2,
                  ),
                  onTap: () {
                    final groupPoliticianIds = group.leaders
                        .map((leader) => leader.politicianId)
                        .toSet();

                    final groupMembers = widget.members
                        .where(
                          (member) =>
                              groupPoliticianIds.contains(member.politicianId),
                        )
                        .toList();

                    final groupMembersByRegion =
                        <String, List<MemberDirectoryModel>>{};

                    for (final member in groupMembers) {
                      groupMembersByRegion
                          .putIfAbsent(member.region, () => [])
                          .add(member);
                    }

                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => MemberDirectory(
                          partyState: widget.partyState,
                          leaders: [group],
                          members: groupMembers,
                          membersByRegion: groupMembersByRegion,
                          title: group.title,
                        ),
                      ),
                    );
                  },

                  leading: buildMembersPreview(previewLeaders, context),
                  title: Text(
                    group.title,
                    style: TextStyle(
                      fontWeight: FontWeight.w400,
                      fontSize: w * 0.038,
                      letterSpacing: 0.5,
                    ),
                  ),
                  subtitle: Text(
                    previewLeaders.length.toString(),
                    style: TextStyle(
                      fontSize: w * 0.045,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  trailing: SizedBox(
                    width: w * 0.06,
                    height: h * 0.048,
                    child: Center(
                      child: SvgPicture.asset(
                       PartyPageData.arrow,
                        color: const Color(0xFFFE3A31),
                        width: 18,
                        height: 18,
                      ),
                    ),
                  ),
                ),
              ),
              Container(
                height: h * 0.008,
                width: double.infinity,
                decoration: BoxDecoration(
                  color: ColorScheme.of(context).onSurface.withValues(alpha: 0.08),
                ),
              ),
            ],
          );
        }),
      ],
    );
  }
}

Widget buildMembersPreview(
  List<dynamic> members,
  BuildContext context, {
  double size = 42.0,
}) {
  final previewMembers = members.take(3).toList();
  if (previewMembers.isEmpty) {
    return SizedBox(width: size, height: size);
  }

  final double overlap = size * 0.48;
  final double totalWidth = (previewMembers.length - 1) * overlap + size;

  return SizedBox(
    width: totalWidth,
    height: size,
    child: Stack(
      clipBehavior: Clip.none,
      children: List.generate(previewMembers.length, (index) {
        final item = previewMembers[index];
        String imagePath = '';
        String? coverImage='';
        if (item is MemberDirectoryModel) {
          imagePath = item.imagePath;
          coverImage=item.coverImage;
          if(coverImage!.isNotEmpty || coverImage!=""){
            imagePath=coverImage;
          }
        } else if (item is LeaderModel) {
          imagePath = item.imagePath ?? '';
          coverImage=item.coverImage??'';
          if(coverImage.isNotEmpty || coverImage!=""){
            imagePath=coverImage;
          }
        } else if (item is String) {
          imagePath = item;
        }

        return Positioned(
          left: index * overlap,
          top: 0,
          child: Container(
            width: size,
            height: size,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white,
            ),
            child: Container(
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                color: Color(0xFFEAEAEA),
              ),
              child: ClipOval(
                child: imagePath.isNotEmpty
                    ? buildImageWidget(
                        imagePath,
                        width: size - 4,
                        height: size - 4,
                        fit: BoxFit.cover,
                      )
                    : const Icon(
                        Icons.person,
                        color: Colors.grey,
                        size: 24,
                      ),
              ),
            ),
          ),
        );
      }),
    ),
  );
}
