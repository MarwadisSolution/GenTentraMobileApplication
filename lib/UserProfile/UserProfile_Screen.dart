// ignore_for_file: file_names

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'ResuableFunctions.dart';
import 'Tabs/description_tab.dart';
import 'Tabs/info_tab.dart';
import 'Tabs/journey_tab.dart';
import 'UserProfile_Api.dart';
import 'UserProfile_Block.dart';
import 'UserProfile_Data.dart';
import 'UserProfile_Event.dart';
import 'UserProfile_Modal.dart';
import 'UserProfile_State.dart';
import 'profile_header.dart';

class UserProfileScreen extends StatelessWidget {
  final UserProfileApi? api;

  const UserProfileScreen({super.key, this.api});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) =>
          UserProfileBloc(api ?? UserProfileApi())
            ..add(const LoadUserProfile()),
      child: const _ProfileView(),
    );
  }
}

class _ProfileView extends StatefulWidget {
  const _ProfileView();

  @override
  State<_ProfileView> createState() => _ProfileViewState();
}

class _ProfileViewState extends State<_ProfileView> {
  int _tab = 0;
  int? _journeyIndex;
  int _journeyRevision = 0;
  bool _editing = false;
  String? _photoPath;

  void _resetEditor() {
    _editing = false;
    _photoPath = null;
    _journeyIndex = null;
    FocusScope.of(context).unfocus();
  }

  Future<bool> _canLeave() async {
    if (!_editing) return true;
    final discard = await confirmProfileAction(
      context,
      'Discard unsaved changes?',
      'Discard',
    );
    return mounted && discard;
  }

  Future<void> _select(
    int tab, {
    int? journeyIndex,
    bool adding = false,
  }) async {
    if (tab == _tab && journeyIndex == _journeyIndex) return;
    if (!await _canLeave() || !mounted) return;
    setState(() {
      _resetEditor();
      _tab = tab;
      _journeyIndex = journeyIndex;
      _editing = adding;
    });
  }

  Future<void> _back() async {
    if (!_editing && _journeyIndex == null) {
      Navigator.of(context).maybePop();
      return;
    }
    if (await _canLeave() && mounted) setState(_resetEditor);
  }

  Future<void> _changePhoto() async {
    final path = await pickProfileImage(context);
    if (path == null || !mounted) return;
    setState(() {
      if (_tab == 2 && _journeyIndex == null) _tab = 0;
      _editing = true;
      _photoPath = path;
    });
  }

  ProfileEditor _editor(UserProfile profile) => ProfileEditor(
    profile: profile,
    editing: _editing,
    toggleEdit: () => setState(() {
      FocusScope.of(context).unfocus();
      _editing = !_editing;
      _photoPath = null;
      if (!_editing && _journeyIndex != null) {
        // Keep a photo selected from view mode. Only Cancel resets the draft.
        _journeyRevision++;
        if (_journeyIndex == profile.journeys.length) _journeyIndex = null;
      }
    }),
    save: (changes, {phoneChange}) {
      FocusScope.of(context).unfocus();
      context.read<UserProfileBloc>().add(
        SaveUserProfile(
          changes,
          photoPath: _photoPath,
          phoneChange: phoneChange,
        ),
      );
    },
  );

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<UserProfileBloc, UserProfileState>(
      listener: (context, state) {
        if (state.status == UserProfileStatus.saved) {
          _resetEditor();
          profileMessage(context, UserProfileData.saved);
        } else if (state.profile == null) {
          _resetEditor();
        } else if (state.error != null) {
          profileMessage(context, state.error!);
        }
      },
      builder: (context, state) {
        final saving = state.status == UserProfileStatus.saving;
        final profile = state.profile;
        return PopScope(
          canPop: !saving && !_editing && _journeyIndex == null,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop && !saving && (_editing || _journeyIndex != null)) {
              _back();
            }
          },
          child: Scaffold(
            backgroundColor: Colors.white,
            body: SafeArea(
              child: Center(
                child: SizedBox(
                  width: context.profileWidth,
                  child: profile == null
                      ? _loadingOrError(state)
                      : Stack(
                          children: [
                            AbsorbPointer(
                              absorbing: saving,
                              child: _content(profile),
                            ),
                            if (saving)
                              const LinearProgressIndicator(
                                color: profileAccent,
                              ),
                          ],
                        ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _loadingOrError(UserProfileState state) {
    return Stack(
      children: [
        const BackButton(color: profileAccent),
        Center(
          child: state.error == null
              ? const CircularProgressIndicator(color: profileAccent)
              : Padding(
                  padding: EdgeInsets.all(context.profileGap),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(state.error!, textAlign: TextAlign.center),
                      if (state.status != UserProfileStatus.denied) ...[
                        SizedBox(height: context.profileGap),
                        ProfileButton(
                          'Retry',
                          onPressed: () => context.read<UserProfileBloc>().add(
                            const LoadUserProfile(),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
        ),
      ],
    );
  }

  Widget _content(UserProfile profile) {
    final w = context.profileWidth;
    final list = _tab == 2 && _journeyIndex == null;
    final editor = _editor(profile);
    return Stack(
      alignment: Alignment.bottomCenter,
      children: [
        CustomScrollView(
          key: ValueKey((_tab, _journeyIndex)),
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          slivers: [
            SliverToBoxAdapter(
              child: ProfileHeader(
                profile: profile,
                photoPath: _photoPath,
                tab: _tab,
                journeyIndex: _journeyIndex,
                onSelectTab: _select,
                onBack: _back,
                onPhoto: _changePhoto,
                onOpenJourney: (index) => _select(2, journeyIndex: index),
              ),
            ),
            if (list) ...[
              ProfileJourneyList(
                profile: profile,
                onOpen: (index) => _select(2, journeyIndex: index),
              ),
              SliverToBoxAdapter(child: SizedBox(height: w * .28)),
            ] else
              SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.fromLTRB(
                    w * .055,
                    context.profileGap,
                    w * .055,
                    context.profileGap,
                  ),
                  child: KeyedSubtree(
                    key: _journeyIndex == null
                        ? ValueKey((profile, _editing))
                        : ValueKey((profile, _journeyRevision)),
                    child: switch (_tab) {
                      0 => ProfileInfoTab(editor: editor),
                      1 => ProfileDescriptionTab(editor: editor),
                      _ => ProfileJourneyEditor(
                        editor: editor,
                        index: _journeyIndex!,
                      ),
                    },
                  ),
                ),
              ),
          ],
        ),
        if (list)
          Padding(
            padding: EdgeInsets.only(bottom: context.profileGap),
            child: SizedBox(
              width: w * .43,
              child: ProfileButton(
                UserProfileData.addJourney,
                onPressed: () => _select(
                  2,
                  journeyIndex: profile.journeys.length,
                  adding: true,
                ),
              ),
            ),
          ),
      ],
    );
  }
}
