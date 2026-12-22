import 'package:flutter/material.dart';

import '../../Reusable Functions/rich_text_editor.dart';
import '../ResuableFunctions.dart';
import '../UserProfile_Data.dart';

class ProfileDescriptionTab extends StatefulWidget {
  final ProfileEditor editor;
  const ProfileDescriptionTab({super.key, required this.editor});

  @override
  State<ProfileDescriptionTab> createState() => _ProfileDescriptionTabState();
}

class _ProfileDescriptionTabState extends State<ProfileDescriptionTab> {
  late final _controller = profileTextController(widget.editor.profile.info);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final editor = widget.editor;
    return Column(
      children: [
        ProfileRichField(
          label: UserProfileData.info,
          controller: _controller,
          readOnly: !editor.editing,
          height: context.profileHeight * .42,
        ),
        ProfileActions(
          editor: editor,
          onSave: () => editor.save(
            editor.profile.withDescription(_controller.jsonValue),
          ),
        ),
      ],
    );
  }
}

RichTextEditingController profileTextController(String? input) {
  final value = RichTextValue.decode(input);
  return RichTextEditingController(text: value.text, styles: value.styles);
}

class ProfileRichField extends StatelessWidget {
  final String label;
  final RichTextEditingController controller;
  final bool readOnly;
  final double height;

  const ProfileRichField({
    super.key,
    required this.label,
    required this.controller,
    required this.readOnly,
    required this.height,
  });

  void _format(BuildContext context, VoidCallback apply) {
    if (!controller.selection.isValid || controller.selection.isCollapsed) {
      profileMessage(context, 'Select text to format it.');
      return;
    }
    apply();
  }

  @override
  Widget build(BuildContext context) {
    final w = context.profileWidth;
    const divider = BorderSide(color: Color(0xFFDDDDDD));
    return InputDecorator(
      decoration: profileDecoration(context, label).copyWith(
        contentPadding: EdgeInsets.fromLTRB(
          w * .045,
          w * .04,
          w * .045,
          w * .02,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            height: height,
            child: TextField(
              controller: controller,
              readOnly: readOnly,
              expands: true,
              maxLines: null,
              cursorColor: profileAccent,
              textAlignVertical: TextAlignVertical.top,
              keyboardType: TextInputType.multiline,
              style: TextStyle(
                fontSize: context.profileFont * .96,
                height: 1.38,
              ),
              decoration: const InputDecoration.collapsed(hintText: null),
            ),
          ),
          TextFieldTapRegion(
            child: Container(
              decoration: const BoxDecoration(
                border: Border(top: divider, bottom: divider, left: divider),
              ),
              child: ListenableBuilder(
                listenable: controller,
                builder: (context, _) => Wrap(
                  children: [
                    _button(
                      context,
                      Icons.format_bold,
                      'Bold',
                      controller.boldActive,
                      controller.toggleBold,
                    ),
                    _button(
                      context,
                      Icons.format_italic,
                      'Italic',
                      controller.italicActive,
                      controller.toggleItalic,
                    ),
                    _button(
                      context,
                      Icons.format_underlined,
                      'Underline',
                      controller.underlineActive,
                      controller.toggleUnderline,
                    ),
                    Container(
                      decoration: const BoxDecoration(
                        border: Border(left: divider),
                      ),
                      child: PopupMenuButton<Color>(
                        tooltip: 'Text color',
                        enabled: !readOnly,
                        icon: Icon(
                          Icons.format_color_text,
                          size: context.profileFont * 1.5,
                          color: const Color(0xFF45505E),
                        ),
                        onSelected: (color) => _format(
                          context,
                          () => controller.applyColor(
                            color == Colors.black ? null : color,
                          ),
                        ),
                        itemBuilder: (_) => [
                          for (final color in const {
                            'Default': Colors.black,
                            'Red': profileAccent,
                            'Blue': Colors.blue,
                            'Green': Colors.green,
                            'Purple': Colors.purple,
                          }.entries)
                            PopupMenuItem(
                              value: color.value,
                              child: Text(
                                color.key,
                                style: TextStyle(color: color.value),
                              ),
                            ),
                        ],
                      ),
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

  Widget _button(
    BuildContext context,
    IconData icon,
    String label,
    bool active,
    VoidCallback apply,
  ) {
    return IconButton(
      tooltip: label,
      iconSize: context.profileFont * 1.5,
      visualDensity: VisualDensity.compact,
      icon: Icon(icon, color: active ? profileAccent : const Color(0xFF45505E)),
      onPressed: readOnly ? null : () => _format(context, apply),
    );
  }
}
