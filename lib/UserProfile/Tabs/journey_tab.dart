import 'package:flutter/material.dart';

import '../ResuableFunctions.dart';
import '../UserProfile_Data.dart';
import '../UserProfile_Modal.dart';
import 'description_tab.dart';

class ProfileJourneyList extends StatelessWidget {
  final UserProfile profile;
  final ValueChanged<int> onOpen;

  const ProfileJourneyList({
    super.key,
    required this.profile,
    required this.onOpen,
  });

  @override
  Widget build(BuildContext context) {
    final w = context.profileWidth;
    if (profile.journeys.isEmpty) {
      return const SliverFillRemaining(
        hasScrollBody: false,
        child: Center(child: Text('No journeys yet.')),
      );
    }
    return SliverList.builder(
      itemCount: profile.journeys.length,
      itemBuilder: (context, index) {
        final item = profile.journeys[index];
        return Container(
          decoration: BoxDecoration(
            border: Border(
              top: BorderSide(color: const Color(0xFFEDEDED), width: w * .015),
            ),
          ),
          child: ListTile(
            onTap: () => onOpen(index),
            contentPadding: EdgeInsets.symmetric(
              horizontal: w * .055,
              vertical: w * .014,
            ),
            leading: ClipOval(
              child: SizedBox.square(
                dimension: w * .102,
                child: ProfileImage(url: profile.photoUrl),
              ),
            ),
            title: Text(
              item.year?.toString() ?? '',
              style: TextStyle(
                fontSize: context.profileFont * 1.06,
                fontWeight: FontWeight.w600,
              ),
            ),
            subtitle: Text(
              item.title ?? '',
              style: TextStyle(
                fontSize: context.profileFont * .84,
                color: Colors.black54,
              ),
            ),
            trailing: Icon(
              Icons.arrow_forward,
              color: profileAccent,
              size: context.profileFont * 1.38,
            ),
          ),
        );
      },
    );
  }
}

class ProfileJourneyEditor extends StatefulWidget {
  final ProfileEditor editor;
  final int index;
  const ProfileJourneyEditor({
    super.key,
    required this.editor,
    required this.index,
  });

  @override
  State<ProfileJourneyEditor> createState() => _ProfileJourneyEditorState();
}

class _ProfileJourneyEditorState extends State<ProfileJourneyEditor> {
  final _form = GlobalKey<FormState>();
  late final _profile = widget.editor.profile;
  late final _isNew = widget.index == _profile.journeys.length;
  late final _original = _isNew
      ? const ProfileJourney()
      : _profile.journeys[widget.index];
  late final _title = TextEditingController(text: _original.title);
  late final _year = TextEditingController(text: _original.year?.toString());
  late final _description = profileTextController(_original.body);
  late String? _url = _original.mediaUrl;
  String? _localPath;

  @override
  void dispose() {
    _title.dispose();
    _year.dispose();
    _description.dispose();
    super.dispose();
  }

  void _save() {
    if (!_form.currentState!.validate()) return;
    final journeys = [..._profile.journeys];
    final entry = ProfileJourney(
      title: _title.text.trim(),
      year: int.parse(_year.text),
      body: _description.styles.isEmpty
          ? _description.text
          : _description.jsonValue,
      mediaUrl: _url,
      uploadPath: _localPath,
    );
    if (_isNew) {
      journeys.add(entry);
    } else {
      journeys[widget.index] = entry;
    }
    widget.editor.save(_profile.withJourneys(journeys));
  }

  Future<void> _delete() async {
    final confirmed = await confirmProfileAction(
      context,
      'Delete this journey?',
      'Delete',
    );
    if (!mounted || !confirmed) return;
    final items = [..._profile.journeys]..removeAt(widget.index);
    widget.editor.save(_profile.withJourneys(items));
  }

  Future<void> _upload() async {
    final path = await pickProfileImage(context);
    if (mounted && path != null) _changeImage(path);
  }

  void _changeImage(String? path) {
    if (!widget.editor.editing) widget.editor.toggleEdit();
    setState(() {
      _localPath = path;
      _url = null;
    });
  }

  Widget _image(BuildContext context) {
    final w = context.profileWidth;
    final hasImage = _localPath != null || (_url?.trim().isNotEmpty ?? false);
    final width = w * .52;
    return Padding(
      padding: EdgeInsets.symmetric(vertical: context.profileGap * .6),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(w * .055),
        child: ColoredBox(
          color: const Color(0xFFF5F5F5),
          child: SizedBox(
            width: width,
            height: w * .69,
            child: Stack(
              fit: StackFit.expand,
              children: [
                if (hasImage)
                  ProfileImage(url: _url, localPath: _localPath)
                else
                  TextButton(
                    onPressed: _upload,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.add_photo_alternate_outlined,
                          size: context.profileFont * 1.5,
                          color: profileAccent,
                        ),
                        SizedBox(height: context.profileInset),
                        Text(
                          UserProfileData.uploadImage,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: profileAccent,
                            fontSize: context.profileFont * .9,
                          ),
                        ),
                      ],
                    ),
                  ),
                Positioned(
                  top: context.profileInset,
                  right: context.profileInset,
                  child: _imageMenu(width, hasImage),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _imageMenu(double width, bool hasImage) {
    final inset = context.profileInset;
    final buttonSize = context.profileTouchSize;
    final menuWidth = width - inset * 2;
    return PopupMenuButton<String>(
      tooltip: 'Journey image',
      position: PopupMenuPosition.under,
      offset: Offset(buttonSize - menuWidth, inset),
      constraints: BoxConstraints.tightFor(width: menuWidth),
      menuPadding: EdgeInsets.zero,
      color: Colors.white,
      surfaceTintColor: Colors.transparent,
      shape: _ImageMenuShape(buttonSize, inset),
      onSelected: (choice) {
        if (choice == UserProfileData.uploadImage) {
          _upload();
        } else if (choice == UserProfileData.deleteImage) {
          _changeImage(null);
        }
      },
      itemBuilder: (_) => [
        _imageOption(
          UserProfileData.uploadImage,
          Icons.image_outlined,
          profileAccent,
        ),
        PopupMenuDivider(height: context.profileWidth * .0025),
        _imageOption(
          UserProfileData.deleteImage,
          Icons.delete_outline,
          hasImage ? Colors.grey.shade700 : Colors.grey.shade400,
          enabled: hasImage,
        ),
      ],
      child: SizedBox.square(
        dimension: buttonSize,
        child: Icon(
          Icons.more_vert,
          size: context.profileFont * 1.75,
          color: const Color(0xFF232323),
          shadows: [Shadow(color: Colors.white, blurRadius: inset / 2)],
        ),
      ),
    );
  }

  PopupMenuItem<String> _imageOption(
    String label,
    IconData icon,
    Color color, {
    bool enabled = true,
  }) {
    return PopupMenuItem(
      value: label,
      enabled: enabled,
      height: context.profileTouchSize,
      padding: EdgeInsets.symmetric(horizontal: context.profileWidth * .04),
      child: Row(
        children: [
          Icon(icon, color: color, size: context.profileFont * 1.125),
          SizedBox(width: context.profileWidth * .025),
          Flexible(
            child: Text(
              label,
              style: TextStyle(
                fontSize: context.profileFont * .82,
                color: color,
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final readOnly = !widget.editor.editing;
    final gap = SizedBox(height: context.profileGap);
    return Form(
      key: _form,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ProfileField(
            UserProfileData.title,
            _title,
            readOnly: readOnly,
            validator: (value) =>
                value == null || value.trim().isEmpty ? 'Enter a title.' : null,
          ),
          gap,
          ProfileField(
            UserProfileData.year,
            _year,
            readOnly: readOnly,
            digits: 4,
            validator: (value) => !RegExp(r'^[1-9]\d{3}$').hasMatch(value ?? '')
                ? 'Enter a four-digit year.'
                : null,
          ),
          gap,
          ProfileRichField(
            label: UserProfileData.description,
            controller: _description,
            readOnly: readOnly,
            height: context.profileHeight * .18,
          ),
          gap,
          _image(context),
          ProfileActions(
            editor: widget.editor,
            onSave: _save,
            onDelete: _isNew ? null : _delete,
          ),
        ],
      ),
    );
  }
}

class _ImageMenuShape extends RoundedRectangleBorder {
  final double buttonSize;
  final double inset;

  _ImageMenuShape(this.buttonSize, this.inset)
    : super(borderRadius: BorderRadius.circular(inset * 1.25));

  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) {
    final x = rect.right - buttonSize / 2;
    final pointer = Path()
      ..moveTo(x - inset, rect.top)
      ..lineTo(x, rect.top - inset)
      ..lineTo(x + inset, rect.top)
      ..close();
    return Path.combine(
      PathOperation.union,
      super.getOuterPath(rect, textDirection: textDirection),
      pointer,
    );
  }
}
