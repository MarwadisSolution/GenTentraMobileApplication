import 'package:flutter/material.dart';

import 'ResuableFunctions.dart';
import 'UserProfile_Data.dart';
import 'UserProfile_Modal.dart';

class ProfileHeader extends StatelessWidget {
  final UserProfile profile;
  final String? photoPath;
  final int tab;
  final int? journeyIndex;
  final ValueChanged<int> onSelectTab;
  final ValueChanged<int> onOpenJourney;
  final VoidCallback onBack;
  final VoidCallback onPhoto;

  const ProfileHeader({
    super.key,
    required this.profile,
    required this.photoPath,
    required this.tab,
    required this.journeyIndex,
    required this.onSelectTab,
    required this.onOpenJourney,
    required this.onBack,
    required this.onPhoto,
  });

  @override
  Widget build(BuildContext context) {
    final w = context.profileWidth;
    final font = context.profileFont;
    return Column(
      children: [
        SizedBox(height: context.profileHeight * .045),
        Stack(
          alignment: Alignment.topCenter,
          children: [
            Align(
              alignment: Alignment.topLeft,
              child: BackButton(color: profileAccent, onPressed: onBack),
            ),
            if (journeyIndex != null && profile.journeys.length > 1)
              Align(
                alignment: Alignment.topRight,
                child: PopupMenuButton<int>(
                  tooltip: 'Switch journey',
                  icon: const Icon(Icons.tune, color: profileAccent),
                  onSelected: onOpenJourney,
                  itemBuilder: (_) => [
                    for (final (index, entry) in profile.journeys.indexed)
                      PopupMenuItem(
                        value: index,
                        enabled: index != journeyIndex,
                        child: Text(
                          [
                            entry.year,
                            entry.title,
                          ].whereType<Object>().join('  '),
                        ),
                      ),
                  ],
                ),
              ),
            Padding(
              padding: EdgeInsets.only(top: w * .035),
              child: Semantics(
                button: true,
                label: 'Change profile photo',
                child: GestureDetector(
                  onTap: onPhoto,
                  child: Stack(
                    alignment: Alignment.bottomLeft,
                    children: [
                      ClipOval(
                        child: SizedBox.square(
                          dimension: w * .27,
                          child: ProfileImage(
                            url: profile.photoUrl,
                            localPath: photoPath,
                          ),
                        ),
                      ),
                      CircleAvatar(
                        backgroundColor: Colors.white,
                        radius: w * .033,
                        child: Icon(
                          Icons.manage_accounts_outlined,
                          size: w * .047,
                          color: profileAccent,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
        SizedBox(height: w * .027),
        Padding(
          padding: EdgeInsets.symmetric(horizontal: w * .055),
          child: Text(
            profile.fullName,
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: font, fontWeight: FontWeight.bold),
          ),
        ),
        SizedBox(height: w * .018),
        Text(
          UserProfileData.nameNotice,
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: font * .78, height: 1.3),
        ),
        SizedBox(height: w * .035),
        Container(
          width: double.infinity,
          margin: EdgeInsets.symmetric(horizontal: w * .055),
          decoration: const BoxDecoration(
            border: Border(bottom: BorderSide(color: Color(0xFFD6D6D6))),
          ),
          child: Wrap(
            spacing: w * .085,
            children: [
              for (final (index, title) in UserProfileData.tabs.indexed)
                Semantics(
                  button: true,
                  selected: index == tab,
                  child: InkWell(
                    onTap: () => onSelectTab(index),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Padding(
                          padding: EdgeInsets.symmetric(vertical: w * .033),
                          child: Text(
                            title,
                            style: TextStyle(
                              fontSize: font * .96,
                              fontWeight: index == tab
                                  ? FontWeight.bold
                                  : FontWeight.normal,
                              color: index == tab
                                  ? Colors.black
                                  : const Color(0xFF888888),
                            ),
                          ),
                        ),
                        SizedBox(
                          width: w * .088,
                          height: w * .009,
                          child: ColoredBox(
                            color: index == tab
                                ? profileAccent
                                : Colors.transparent,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
