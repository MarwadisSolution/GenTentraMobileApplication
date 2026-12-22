import 'package:flutter/material.dart';

import '../../Reusable Functions/reusable_functions.dart' show GradientColors;
import '../ResuableFunctions.dart';
import '../UserProfile_Data.dart';

class ProfileInfoTab extends StatefulWidget {
  final ProfileEditor editor;
  const ProfileInfoTab({super.key, required this.editor});

  @override
  State<ProfileInfoTab> createState() => _ProfileInfoTabState();
}

class _ProfileInfoTabState extends State<ProfileInfoTab> {
  final _form = GlobalKey<FormState>();
  late final _profile = widget.editor.profile;
  late String? _gender = _profile.gender?.toUpperCase();
  late String? _date = _profile.dateOfBirth;
  late final _dob = TextEditingController(text: _formatDate(_date));
  late final _birthPlace = TextEditingController(text: _profile.birthPlace);
  late final _constituency = TextEditingController(text: _profile.constituency);
  late final _phone = TextEditingController(text: _profile.mobileNumber);
  late final _address = TextEditingController(text: _profile.address);
  final _password = TextEditingController();

  @override
  void dispose() {
    for (final field in [
      _dob,
      _birthPlace,
      _constituency,
      _phone,
      _address,
      _password,
    ]) {
      field.dispose();
    }
    super.dispose();
  }

  String? _formatDate(String? value) {
    if (value == null) return null;
    final date = DateTime.tryParse(value);
    if (date == null) return value;
    return '${date.day.toString().padLeft(2, '0')} / ${date.month.toString().padLeft(2, '0')} / ${date.year}';
  }

  Future<void> _chooseDate() async {
    final now = DateTime.now();
    final first = DateTime(now.year - 130);
    final initial = DateTime.tryParse(_date ?? '');
    final date = await showDatePicker(
      context: context,
      firstDate: first,
      lastDate: now,
      initialDate:
          initial != null && !initial.isBefore(first) && !initial.isAfter(now)
          ? initial
          : null,
    );
    if (date == null || !mounted) return;
    _date = date.toIso8601String().split('T').first;
    _dob.text = _formatDate(_date)!;
  }

  void _save() {
    if (!_form.currentState!.validate()) return;
    if (_gender == null || _gender!.isEmpty) {
      profileMessage(context, 'Please select your gender.');
      return;
    }
    widget.editor.save(
      _profile.withInfo(
        gender: _gender!,
        dateOfBirth: _date,
        birthPlace: _birthPlace.text.trim(),
        constituency: _constituency.text.trim(),
        address: _address.text.trim(),
      ),
      phoneChange: _phone.text == _profile.mobileNumber
          ? null
          : (mobile: _phone.text, password: _password.text),
    );
  }

  @override
  Widget build(BuildContext context) {
    final readOnly = !widget.editor.editing;
    final gap = SizedBox(height: context.profileGap);
    return Form(
      key: _form,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: context.profileWidth * .024,
            runSpacing: context.profileInset,
            children: [
              Text.rich(
                TextSpan(
                  text: 'Gender',
                  children: const [
                    TextSpan(
                      text: '*',
                      style: TextStyle(color: profileAccent),
                    ),
                  ],
                ),
                style: TextStyle(
                  fontSize: context.profileFont * .85,
                  color: Colors.grey.shade600,
                ),
              ),
              for (final entry in UserProfileData.genders.entries)
                _genderOption(entry, readOnly),
            ],
          ),
          gap,
          ProfileField(
            UserProfileData.dob,
            _dob,
            readOnly: true,
            onTap: readOnly ? null : _chooseDate,
          ),
          gap,
          ProfileField(
            UserProfileData.birthPlace,
            _birthPlace,
            readOnly: readOnly,
          ),
          gap,
          ProfileField(
            UserProfileData.constituency,
            _constituency,
            readOnly: readOnly,
          ),
          gap,
          ProfileField(
            UserProfileData.mobile,
            _phone,
            readOnly: readOnly,
            dialCode: _profile.dialCode,
            validator: (value) {
              if (value == _profile.mobileNumber) return null;
              final pattern = _profile.dialCode.isEmpty
                  ? RegExp(r'^\+?\d+$')
                  : RegExp(r'^\d+$');
              return pattern.hasMatch(value ?? '')
                  ? null
                  : 'Enter a valid mobile number.';
            },
          ),
          ValueListenableBuilder(
            valueListenable: _phone,
            builder: (context, value, _) {
              if (value.text == _profile.mobileNumber) {
                return const SizedBox.shrink();
              }
              return Padding(
                padding: EdgeInsets.only(top: context.profileGap),
                child: ProfileField(
                  'PASSWORD',
                  _password,
                  readOnly: readOnly,
                  obscure: true,
                  validator: (text) => text == null || text.trim().isEmpty
                      ? 'Enter your password to change the mobile number.'
                      : null,
                ),
              );
            },
          ),
          gap,
          ProfileField(
            UserProfileData.address,
            _address,
            readOnly: readOnly,
            multiline: true,
          ),
          SizedBox(height: context.profileGap * .6),
          ProfileActions(editor: widget.editor, onSave: _save),
        ],
      ),
    );
  }

  Widget _genderOption(MapEntry<String, String> option, bool readOnly) {
    final selected = option.key == _gender;
    final w = context.profileWidth;
    return Semantics(
      selected: selected,
      button: true,
      child: GestureDetector(
        onTap: readOnly ? null : () => setState(() => _gender = option.key),
        child: Container(
          padding: EdgeInsets.symmetric(
            horizontal: w * .049,
            vertical: w * .015,
          ),
          decoration: ShapeDecoration(
            shape: const StadiumBorder(),
            gradient: selected ? GradientColors.primaryGradient : null,
            color: selected ? null : const Color(0xFFBDBDBD),
          ),
          child: Text(
            option.value,
            style: TextStyle(
              color: Colors.white,
              fontSize: context.profileFont * .96,
            ),
          ),
        ),
      ),
    );
  }
}
