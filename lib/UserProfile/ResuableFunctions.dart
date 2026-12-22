// ignore_for_file: file_names

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import '../Reusable Functions/reusable_functions.dart';
import 'UserProfile_Modal.dart';

const profileAccent = Color(0xFFFE4139);
const profileGrey = Color(0xFFB5B5B5);

extension ProfileLayout on BuildContext {
  // Keep the form readable on wide displays and when the phone rotates.
  double get profileWidth => MediaQuery.sizeOf(this).shortestSide.clamp(0, 560);
  double get profileHeight => MediaQuery.sizeOf(this).height;
  double get profileGap => (profileWidth * .065).clamp(18, 32);
  double get profileInset => profileWidth * .02;
  double get profileFont => (profileWidth * .041).clamp(14, 18);
  double get profileTouchSize =>
      (profileWidth * .12).clamp(kMinInteractiveDimension, double.infinity);
}

/// Each tab edits its own draft. The screen handles navigation and saving
/// the draft together with any newly selected profile photo.
class ProfileEditor {
  final UserProfile profile;
  final bool editing;
  final VoidCallback toggleEdit;
  final void Function(UserProfile changes, {PhoneChange? phoneChange}) save;

  const ProfileEditor({
    required this.profile,
    required this.editing,
    required this.toggleEdit,
    required this.save,
  });
}

void profileMessage(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}

Future<bool> confirmProfileAction(
  BuildContext context,
  String title,
  String action,
) async {
  return await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(title),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(action, style: const TextStyle(color: profileAccent)),
            ),
          ],
        ),
      ) ??
      false;
}

Future<String?> pickProfileImage(BuildContext context) async {
  try {
    final image = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      requestFullMetadata: false,
    );
    return image?.path;
  } catch (_) {
    if (context.mounted) {
      profileMessage(context, 'Could not open the photo library.');
    }
    return null;
  }
}

class ProfileImage extends StatelessWidget {
  final String? url;
  final String? localPath;

  const ProfileImage({super.key, this.url, this.localPath});

  @override
  Widget build(BuildContext context) {
    if (localPath != null) {
      return Image.file(
        File(localPath!),
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => const Icon(Icons.broken_image_outlined),
      );
    }
    return buildImageWidget(url ?? '', fit: BoxFit.cover);
  }
}

class ProfileButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool secondary;

  const ProfileButton(
    this.label, {
    super.key,
    this.onPressed,
    this.icon,
    this.secondary = false,
  });

  @override
  Widget build(BuildContext context) {
    final w = context.profileWidth;
    return Material(
      color: Colors.transparent,
      shape: const StadiumBorder(),
      clipBehavior: Clip.antiAlias,
      child: Ink(
        decoration: ShapeDecoration(
          shape: const StadiumBorder(),
          gradient: secondary ? null : GradientColors.primaryGradient,
          color: secondary ? profileGrey : null,
        ),
        child: InkWell(
          onTap: onPressed,
          child: Container(
            constraints: BoxConstraints(
              minWidth:
                  w *
                  (icon != null
                      ? .17
                      : secondary
                      ? .24
                      : .26),
              minHeight: context.profileTouchSize,
            ),
            padding: EdgeInsets.symmetric(
              horizontal: w * .035,
              vertical: w * .015,
            ),
            child: Center(
              widthFactor: 1,
              heightFactor: 1,
              child: icon == null
                  ? Text(
                      label,
                      style: TextStyle(
                        fontSize: context.profileFont * 1.06,
                        color: Colors.white,
                      ),
                    )
                  : Icon(
                      icon,
                      semanticLabel: label,
                      color: Colors.white,
                      size: context.profileFont * 1.3,
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

class ProfileActions extends StatelessWidget {
  final ProfileEditor editor;
  final VoidCallback onSave;
  final VoidCallback? onDelete;

  const ProfileActions({
    super.key,
    required this.editor,
    required this.onSave,
    this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final actions = Wrap(
      alignment: WrapAlignment.center,
      spacing: context.profileWidth * .045,
      runSpacing: context.profileInset,
      children: [
        ProfileButton(
          editor.editing ? 'Cancel' : 'Edit',
          secondary: true,
          onPressed: editor.toggleEdit,
        ),
        ProfileButton(
          'Save',
          onPressed: editor.editing
              ? onSave
              : () =>
                    profileMessage(context, 'Tap Edit to make changes first.'),
        ),
      ],
    );
    return Padding(
      padding: EdgeInsets.symmetric(vertical: context.profileGap),
      child: onDelete == null
          ? Center(child: actions)
          : Row(
              children: [
                ProfileButton(
                  'Delete journey',
                  icon: Icons.delete_outline,
                  onPressed: onDelete,
                ),
                Expanded(
                  child: Align(
                    alignment: Alignment.centerRight,
                    child: actions,
                  ),
                ),
              ],
            ),
    );
  }
}

InputDecoration profileDecoration(BuildContext context, String label) {
  final border = OutlineInputBorder(
    borderRadius: BorderRadius.circular(context.profileWidth * .027),
    borderSide: const BorderSide(color: Color(0xFFCCCCCC)),
  );
  return InputDecoration(
    labelText: label,
    labelStyle: TextStyle(
      fontSize: context.profileFont * 1.15,
      color: const Color(0xFF707070),
    ),
    floatingLabelBehavior: FloatingLabelBehavior.always,
    contentPadding: EdgeInsets.symmetric(
      horizontal: context.profileWidth * .055,
      vertical: context.profileWidth * .039,
    ),
    border: border,
    enabledBorder: border,
    focusedBorder: border.copyWith(
      borderSide: const BorderSide(color: profileAccent),
    ),
    errorMaxLines: 2,
  );
}

class ProfileField extends StatelessWidget {
  final String label;
  final TextEditingController controller;
  final bool readOnly;
  final VoidCallback? onTap;
  final String? Function(String?)? validator;
  final int? digits;
  final String? dialCode;
  final bool multiline;
  final bool obscure;

  const ProfileField(
    this.label,
    this.controller, {
    super.key,
    required this.readOnly,
    this.onTap,
    this.validator,
    this.digits,
    this.dialCode,
    this.multiline = false,
    this.obscure = false,
  });

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      readOnly: readOnly,
      onTap: onTap,
      obscureText: obscure,
      autocorrect: !obscure,
      enableSuggestions: !obscure,
      maxLines: multiline ? null : 1,
      keyboardType: dialCode != null
          ? TextInputType.phone
          : digits != null
          ? TextInputType.number
          : null,
      inputFormatters: digits == null
          ? null
          : [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(digits),
            ],
      style: TextStyle(
        fontSize: context.profileFont,
        fontWeight: FontWeight.w600,
      ),
      cursorColor: profileAccent,
      decoration: profileDecoration(context, label).copyWith(
        prefixText: dialCode?.isNotEmpty == true ? '$dialCode ' : null,
      ),
      validator: validator,
    );
  }
}
