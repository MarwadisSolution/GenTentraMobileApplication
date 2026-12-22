import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show MethodChannel;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gen_tentra_mobile_application/Login%20Page/Refresh%20Token/refresh_token.dart'
    show apiClient, AuthService, DioClient;
import 'package:gen_tentra_mobile_application/Login%20Page/politician_link.dart';
import 'package:gen_tentra_mobile_application/Reusable%20Functions/Drawer/bloc_code_in_one.dart';
import 'package:gen_tentra_mobile_application/Reusable%20Functions/Drawer/drawer.dart';
import 'package:gen_tentra_mobile_application/Reusable%20Functions/rich_text_editor.dart';
import 'package:gen_tentra_mobile_application/UserProfile/ResuableFunctions.dart'
    show ProfileImage;
import 'package:gen_tentra_mobile_application/UserProfile/UserProfile_Api.dart';
import 'package:gen_tentra_mobile_application/UserProfile/UserProfile_Modal.dart';
import 'package:gen_tentra_mobile_application/UserProfile/UserProfile_Screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _politicianSession = <String, Object>{
  'isLogged': true,
  'role': 'ROLE_POLITICIAN',
  'accessToken': 'session',
  'politicianId': '37',
};

Map<String, dynamic> _data() => {
  'politician': <String, dynamic>{
    'id': 37,
    'uniqueCode': 'test-code',
    'name': 'Dev',
    'surname': 'Rao',
    'gender': 'MALE',
    'dateOfBirth': '1989-11-04',
    'birthPlace': 'Pune',
    'address': 'Old address',
    'phone': '+910123456789',
    'info': '{"text":"About me","styles":[]}',
    'designation': 'Member',
    'locked': false,
    'hidden': true,
    'blocked': false,
    'party': {'id': 8},
    'bannerImages': ['/api/banner'],
  },
  'journeys': [
    {
      'title': 'First',
      'year': 2005,
      'body': 'First post',
      'mediaUrl': '/api/image',
    },
    {'title': 'Second', 'year': 2012, 'body': 'Second post', 'mediaUrl': null},
  ],
};

class _RefreshingAuth implements AuthService {
  final String role;
  _RefreshingAuth({this.role = 'ROLE_POLITICIAN'});

  @override
  Future<bool> refreshAccessToken() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('role', role);
    return prefs.setString('accessToken', 'updated-session');
  }
}

// Read and consume the actual Dio multipart streams before asking for a retry.
class _RetryAdapter implements HttpClientAdapter {
  final bodies = <String>[];
  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    if (options.path.endsWith('/me')) {
      return ResponseBody.fromString(
        '{"data":{"role":"ROLE_POLITICIAN","politicianId":37}}',
        200,
        headers: {
          Headers.contentTypeHeader: [Headers.jsonContentType],
        },
      );
    }
    expect(options.contentType, startsWith('multipart/form-data; boundary='));
    bodies.add(await utf8.decoder.bind(requestStream!).join());
    final refreshed =
        options.headers['Authorization'] == 'Bearer updated-session';
    return ResponseBody.fromString('{}', refreshed ? 200 : 403);
  }

  @override
  void close({bool force = false}) {}
}

class _Backend {
  final requests = <RequestOptions>[];
  final data = _data();
  final account = <String, dynamic>{
    'id': 93,
    'role': 'ROLE_POLITICIAN',
    'politicianId': 37,
  };

  Iterable<String> get profileMethods => requests
      .where(
        (request) =>
            request.path.contains('/politicians/') &&
            (request.path.endsWith('/full') ||
                request.path.endsWith('/save-all')),
      )
      .map((request) => request.method);
  bool reject = false;
  bool failRefresh = false;
  Map<String, dynamic>? lastPayload;
  late final api = UserProfileApi(
    dio: Dio()
      ..interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) {
            requests.add(options);
            final patch = options.method == 'PATCH';
            if (patch) {
              final form = options.data as FormData;
              lastPayload = jsonDecode(form.fields.single.value);
              if (!reject) {
                data['politician'].addAll(lastPayload!['politician']);
                data['journeys'] = lastPayload!['journeys'];
              }
            }
            final error = patch
                ? reject
                : failRefresh &&
                      lastPayload != null &&
                      options.path.endsWith('/full');
            handler.resolve(
              Response(
                statusCode: patch ? 201 : 200,
                requestOptions: options,
                data: {
                  'success': !error,
                  if (error) 'error': {'message': 'Update rejected'},
                  'data': options.path.endsWith('/me') ? account : data,
                },
              ),
            );
          },
        ),
      ),
  );
}

Future<void> _open(
  WidgetTester tester,
  _Backend backend, {
  Size size = const Size(390, 844),
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(home: UserProfileScreen(api: backend.api)),
  );
  await tester.pumpAndSettle();
}

Future<void> _tap(WidgetTester tester, String text) async {
  final target = find.text(text);
  await tester.ensureVisible(target);
  await tester.pumpAndSettle();
  await tester.tap(target);
  await tester.pumpAndSettle();
}

Future<void> _openJourneyImageMenu(WidgetTester tester) async {
  final button = find.byTooltip('Journey image');
  await tester.ensureVisible(button);
  await tester.pumpAndSettle();
  await tester.tap(button);
  await tester.pumpAndSettle();
  expect(
    find.widgetWithText(PopupMenuItem<String>, 'UPLOAD IMAGE'),
    findsOneWidget,
  );
  expect(
    find.widgetWithText(PopupMenuItem<String>, 'DELETE IMAGE'),
    findsOneWidget,
  );
}

Future<GlobalKey<ScaffoldState>> _openDrawer(
  WidgetTester tester, {
  String? accountRole,
  Map<String, dynamic>? account,
  List<String>? paths,
}) async {
  final mock = InterceptorsWrapper(
    onRequest: (options, handler) {
      paths?.add(options.uri.path);
      handler.resolve(
        Response(
          requestOptions: options,
          statusCode: 200,
          data: {
            'data': options.path.endsWith('/me')
                ? account ??
                      {
                        ..._Backend().account,
                        'firstName': 'Dev',
                        'role': ?accountRole,
                      }
                : _data(),
          },
        ),
      );
    },
  );
  apiClient.interceptors.add(mock);
  addTearDown(() => apiClient.interceptors.remove(mock));
  final scaffold = GlobalKey<ScaffoldState>();
  await tester.pumpWidget(
    MaterialApp(
      home: BlocProvider(
        create: (_) => DrawerBloc(),
        child: Scaffold(
          key: scaffold,
          drawer: const DrawerPage(),
          body: const Text('Start'),
        ),
      ),
    ),
  );
  scaffold.currentState!.openDrawer();
  await tester.pumpAndSettle();
  await tester.drag(find.byType(ListView), const Offset(0, -900));
  await tester.pumpAndSettle();
  return scaffold;
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({..._politicianSession}));

  testWidgets(
    'Settings never displays the generic account as a politician profile',
    (tester) async {
      final paths = <String>[];
      final me = <String, dynamic>{
        'firstName': 'User 93',
        'surname': null,
        'gender': null,
        'coverUrl': null,
        'area': null,
        'city': null,
        'state': null,
        'country': null,
      };
      await _openDrawer(tester, account: me, paths: paths);
      await _tap(tester, 'Settings');
      expect(find.byType(UserProfileScreen), findsOneWidget);
      expect(find.text('User 93'), findsNothing);
      expect(find.textContaining('which politician profile'), findsOneWidget);
      expect(find.text('Edit'), findsNothing);
      expect(find.text('Save'), findsNothing);
      expect(
        paths,
        isNot(anyElement(contains('/api/v1/profile/politicians/'))),
      );
      expect(paths, ['/api/v1/profile/me', '/api/v1/profile/me', '/api/v1/me/logins']);

      me['politicianId'] = 37;
      await tester.tap(find.text('Retry'));
      await tester.pumpAndSettle();
      expect(find.text('Dev Rao'), findsOneWidget);
      expect(find.text('INFO'), findsOneWidget);
      expect(paths.last, '/api/v1/profile/politicians/37/full');
    },
  );

  testWidgets(
    'Settings uses the login link to open all three editor tabs when /me has only a name',
    (tester) async {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('userUuid', 'current');
      await prefs.setString('politicianId', '222');
      await PoliticianLink.capture(prefs, {
        'auth': {'role': 'ROLE_POLITICIAN', 'userUuid': 'current'},
        'politicianId': 37,
      });
      final paths = <String>[];
      await _openDrawer(
        tester,
        account: {'firstName': 'User 93', 'id': 93},
        paths: paths,
      );
      await _tap(tester, 'Settings');
      expect(paths.last, '/api/v1/profile/politicians/37/full');
      expect(find.text('Dev Rao'), findsOneWidget);
      expect(find.text('User 93'), findsNothing);
      for (final tab in ['INFO', 'DESCRIPTION', 'JOURNEY']) {
        expect(find.text(tab), findsOneWidget);
      }
      await _tap(tester, 'DESCRIPTION');
      await _tap(tester, 'Edit');
      await _tap(tester, 'Save');
      expect(paths, contains('/api/v1/profile/politicians/37/save-all'));
      expect(paths.last, '/api/v1/profile/politicians/37/full');
      await _tap(tester, 'JOURNEY');
      expect(find.text('Add Journey'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  test(
    'a login link is scoped to its owner and revoked by an explicit unlink',
    () async {
      final prefs = await SharedPreferences.getInstance();
      const auth = {'userUuid': 'owner', 'role': 'ROLE_POLITICIAN'};
      await prefs.setString('userUuid', 'owner');
      await PoliticianLink.capture(prefs, {
        'auth': {...auth, 'politicianId': 37},
      });
      await PoliticianLink.capture(prefs, auth, refresh: true);
      final backend = _Backend();
      backend.account.remove('politicianId');
      final profile = await backend.api.fetchProfile();
      await prefs.setString('userUuid', 'new-user');
      await expectLater(
        backend.api.patchPolitician(profile),
        throwsA(isA<ProfileAccessDenied>()),
      );
      await prefs.setString('userUuid', 'owner');
      backend.account['politicianId'] = null;
      await expectLater(
        backend.api.patchPolitician(profile),
        throwsA(isA<ProfileAccessDenied>()),
      );
      backend.account.remove('politicianId');
      await expectLater(
        backend.api.fetchProfile(),
        throwsA(isA<UserProfileException>()),
      );
      expect(backend.profileMethods, ['GET']);
    },
  );

  test(
    'refresh can supply an explicit link and a new login clears it',
    () async {
      final prefs = await SharedPreferences.getInstance();
      const auth = {'userUuid': 'owner', 'role': 'ROLE_POLITICIAN'};
      await prefs.setString('userUuid', 'owner');
      await PoliticianLink.capture(prefs, {
        ...auth,
        'politicianId': '37',
      }, refresh: true);
      expect(await PoliticianLink.resolve(prefs, {}), 37);
      await PoliticianLink.capture(prefs, {'auth': auth});
      expect(await PoliticianLink.resolve(prefs, {}), isNull);
    },
  );

  test('unlinked accounts can never submit a politician save', () async {
    final backend = _Backend();
    for (final id in [null, 'bad', 0, -1]) {
      backend.account['politicianId'] = id;
      await expectLater(
        backend.api.fetchProfile(),
        throwsA(isA<UserProfileException>()),
      );
      await expectLater(
        backend.api.patchPolitician(UserProfile.fromJson(_data())),
        throwsA(isA<ProfileAccessDenied>()),
      );
    }
    expect(backend.profileMethods, isEmpty);
  });

  test('a nested politician link is verified again before saving', () async {
    final backend = _Backend();
    backend.account
      ..remove('politicianId')
      ..['politician'] = {'id': '37'};
    final profile = await backend.api.fetchProfile();
    expect(profile.id, 37);
    backend.account.remove('politician');
    await expectLater(
      backend.api.patchPolitician(profile),
      throwsA(isA<ProfileAccessDenied>()),
    );
    expect(backend.profileMethods, ['GET']);
  });

  test(
    'a response for a different account cannot open Settings details',
    () async {
      SharedPreferences.setMockInitialValues({
        ..._politicianSession,
        'userUuid': 'current',
      });
      final backend = _Backend();
      backend.account
        ..remove('politicianId')
        ..['userUuid'] = 'other';
      await expectLater(
        backend.api.fetchProfile(),
        throwsA(isA<ProfileAccessDenied>()),
      );
      expect(backend.profileMethods, isEmpty);
    },
  );

  testWidgets(
    'Settings opens the profile, preserves login and returns to the same page',
    (tester) async {
      final scaffold = await _openDrawer(tester);
      await _tap(tester, 'Settings');
      expect(find.byType(UserProfileScreen), findsOneWidget);
      expect(find.text('Dev Rao'), findsOneWidget);
      expect(
        (await SharedPreferences.getInstance()).getString('accessToken'),
        'session',
      );
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.text('Start'), findsOneWidget);
      expect(scaffold.currentState!.isDrawerOpen, isFalse);
    },
  );

  for (final role in ['ROLE_USER', 'ROLE_ADMIN', 'ROLE_PARTY_ADMIN', null]) {
    testWidgets('a saved politician ID cannot grant Settings to $role', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({
        'politicianId': '37',
        'accessToken': 'session',
        'role': ?role,
      });
      await _openDrawer(tester, accountRole: 'ROLE_POLITICIAN');
      expect(find.text('Privacy Policy'), findsOneWidget);
      expect(find.text('Settings'), findsNothing);
      final backend = _Backend();
      await _open(tester, backend);
      expect(find.text('Dev Rao'), findsNothing);
      expect(find.text('INFO'), findsNothing);
      expect(find.textContaining('Only politicians'), findsOneWidget);
      await expectLater(
        backend.api.patchPolitician(UserProfile.fromJson(_data())),
        throwsA(isA<ProfileAccessDenied>()),
      );
      expect(backend.requests, isEmpty);
    });
  }

  testWidgets(
    'a conflicting account role hides Settings and blocks the profile',
    (tester) async {
      await _openDrawer(tester, accountRole: 'ROLE_USER');
      expect(find.text('Settings'), findsNothing);
      final backend = _Backend();
      backend.account['role'] = 'ROLE_USER';
      await _open(tester, backend);
      expect(find.textContaining('Only politicians'), findsOneWidget);
      expect(backend.profileMethods, isEmpty);
    },
  );

  testWidgets('revoked access clears the editor without sending a PATCH', (
    tester,
  ) async {
    final backend = _Backend();
    await _open(tester, backend);
    await _tap(tester, 'Edit');
    backend.account['role'] = 'ROLE_USER';
    await _tap(tester, 'Save');
    expect(find.text('Dev Rao'), findsNothing);
    expect(find.textContaining('Only politicians'), findsOneWidget);
    expect(backend.profileMethods, ['GET']);
  });

  test(
    'an account switch cannot save the previous politician profile',
    () async {
      final backend = _Backend();
      final profile = await backend.api.fetchProfile();
      backend.account['politicianId'] = 38;
      await expectLater(
        backend.api.patchPolitician(profile),
        throwsA(isA<ProfileAccessDenied>()),
      );
      expect(backend.profileMethods, ['GET']);
    },
  );

  test('a role change during token refresh stops a multipart retry', () async {
    final adapter = _RetryAdapter();
    final client = DioClient(_RefreshingAuth(role: 'ROLE_USER')).dio
      ..httpClientAdapter = adapter;
    await expectLater(
      UserProfileApi(
        dio: client,
      ).patchPolitician(UserProfile.fromJson(_data())),
      throwsA(isA<ProfileAccessDenied>()),
    );
    expect(adapter.bodies, hasLength(1));
  });

  test('a token refresh replays the full multipart body once', () async {
    final adapter = _RetryAdapter();
    final dio = DioClient(_RefreshingAuth()).dio..httpClientAdapter = adapter;
    final folder = await Directory.systemTemp.createTemp('profile_retry');
    addTearDown(() => folder.delete(recursive: true));
    final file = await File(
      '${folder.path}/avatar.png',
    ).writeAsString('image-data');
    await UserProfileApi(
      dio: dio,
    ).patchPolitician(UserProfile.fromJson(_data()), photoPath: file.path);
    expect(adapter.bodies, hasLength(2));
    expect(adapter.bodies.last, contains('image-data'));
    expect(adapter.bodies.last, adapter.bodies.first);
  });

  test('resolves the linked politician instead of using the user ID', () async {
    SharedPreferences.setMockInitialValues(
      {..._politicianSession, 'userId': '93'}..remove('politicianId'),
    );
    final backend = _Backend();
    final profile = await backend.api.fetchProfile();
    expect(backend.requests.first.path, endsWith('/profile/me'));
    expect(backend.requests.last.path, endsWith('/politicians/37/full'));
    expect(profile.fullName, 'Dev Rao');
    expect(profile.constituency, isNull);
    expect(profile.mobileNumber, '0123456789');
  });

  test(
    'save-all preserves remote media and sends only selected files as multipart',
    () async {
      final backend = _Backend();
      final profile = await backend.api.fetchProfile();
      final folder = await Directory.systemTemp.createTemp('profile_test');
      addTearDown(() => folder.delete(recursive: true));
      final file = await File(
        '${folder.path}/photo.png',
      ).writeAsBytes([1, 2, 3]);
      await backend.api.patchPolitician(
        profile.withJourneys([
          ...profile.journeys,
          ProfileJourney(title: 'New', year: 2020, uploadPath: file.path),
        ]),
        photoPath: file.path,
        bannerPaths: [file.path],
        phoneChange: (mobile: '0123456780', password: 'test-password'),
      );
      final patch = backend.requests.last;
      expect(patch.path, endsWith('/politicians/37/save-all'));
      final form = patch.data as FormData;
      expect(form.fields.single.key, 'data');
      expect(form.files.map((e) => e.key), [
        'photo',
        'banners',
        'journeyFiles',
      ]);
      final person = backend.lastPayload!['politician'];
      expect(person['phone'], '+910123456780');
      expect(person['password'], 'test-password');
      expect(person['uniqueCode'], 'test-code');
      expect(person['position'], 'Member');
      expect(person['partyId'], 8);
      expect(person['hidden'], true);
      expect(person['bannerImages'], ['/api/banner']);
      expect(backend.lastPayload!['journeys'][0]['mediaUrl'], '/api/image');
    },
  );

  test('missing journeys cannot silently become an empty save-all list', () {
    expect(
      () => UserProfile.fromJson(_data()..remove('journeys')),
      throwsFormatException,
    );
  });

  test('formatting a selection preserves the rest of the style range', () {
    final controller = RichTextEditingController(text: 'hello');
    addTearDown(controller.dispose);
    controller.selection = const TextSelection(baseOffset: 0, extentOffset: 5);
    controller.toggleBold();
    controller.selection = const TextSelection(baseOffset: 1, extentOffset: 3);
    controller.applyColor(const Color(0xFF123456));
    controller.toggleItalic();
    controller.selection = const TextSelection.collapsed(offset: 0);
    controller.value = const TextEditingValue(text: 'Ahello');
    final decoded = RichTextValue.decode(controller.jsonValue);
    expect(decoded.styles.length, 3);
    expect(decoded.styles.every((e) => e.bold), isTrue);
    expect(decoded.styles[1].start, 2);
    expect(decoded.styles[1].end, 4);
    expect(decoded.styles[1].italic, isTrue);
    expect(decoded.styles[1].color, const Color(0xFF123456));
  });

  testWidgets(
    'edits info, keeps draft on server rejection and reloads after retry',
    (tester) async {
      final backend = _Backend()..reject = true;
      await _open(tester, backend);
      expect(find.text('Dev Rao'), findsOneWidget);
      expect(find.text('04 / 11 / 1989'), findsOneWidget);
      expect(find.text('0123456789'), findsOneWidget);
      await _tap(tester, 'Edit');
      await _tap(tester, 'Female');
      await tester.enterText(find.widgetWithText(TextField, 'Pune'), 'Mumbai');
      await _tap(tester, 'Save');
      expect(find.text('Update rejected'), findsOneWidget);
      expect(find.text('Mumbai'), findsOneWidget);
      expect(find.text('Cancel'), findsOneWidget);
      final person = backend.lastPayload!['politician'] as Map;
      expect(person['gender'], 'FEMALE');
      expect(person['birthPlace'], 'Mumbai');
      expect(person.containsKey('phone'), isFalse);
      expect(person.containsKey('password'), isFalse);
      expect(backend.lastPayload!['journeys'], hasLength(2));
      backend.reject = false;
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      await _tap(tester, 'Save');
      expect(find.text('Edit'), findsOneWidget);
      expect(backend.profileMethods, ['GET', 'PATCH', 'PATCH', 'GET']);
    },
  );

  testWidgets('mobile changes require a password and are discarded on cancel', (
    tester,
  ) async {
    final backend = _Backend();
    await _open(tester, backend);
    await _tap(tester, 'Edit');
    await tester.enterText(
      find.widgetWithText(TextField, '0123456789'),
      '9876543210',
    );
    await tester.pumpAndSettle();
    await _tap(tester, 'Save');
    expect(find.textContaining('Enter your password'), findsOneWidget);
    expect(backend.lastPayload, isNull);
    await _tap(tester, 'Cancel');
    expect(find.text('0123456789'), findsOneWidget);
    expect(find.text('PASSWORD'), findsNothing);
  });

  testWidgets('changing tabs asks before dropping a draft', (tester) async {
    final backend = _Backend();
    await _open(tester, backend);
    await _tap(tester, 'DESCRIPTION');
    await _tap(tester, 'Edit');
    await tester.enterText(find.byType(TextField), 'Unsaved');
    await _tap(tester, 'JOURNEY');
    await _tap(tester, 'Discard');
    expect(find.text('Add Journey'), findsOneWidget);
    await _tap(tester, 'DESCRIPTION');
    expect(find.text('About me'), findsOneWidget);
    expect(backend.lastPayload, isNull);
  });

  testWidgets(
    'description edits are encoded and a refresh retry never patches twice',
    (tester) async {
      final backend = _Backend()..failRefresh = true;
      await _open(tester, backend);
      await _tap(tester, 'DESCRIPTION');
      expect(find.text('About me'), findsOneWidget);
      await _tap(tester, 'Edit');
      await tester.enterText(find.byType(TextField), 'About us');
      await _tap(tester, 'Save');
      final info = jsonDecode(backend.lastPayload!['politician']['info']);
      expect(info['text'], 'About us');
      expect(find.textContaining('Changes saved.'), findsOneWidget);
      backend.failRefresh = false;
      await _tap(tester, 'Retry');
      expect(find.text('About us'), findsOneWidget);
      expect(backend.profileMethods, ['GET', 'PATCH', 'GET', 'GET']);
    },
  );

  testWidgets('journey photo menu removes only the image on Save', (
    tester,
  ) async {
    final backend = _Backend();
    backend.data['journeys'][0]['mediaUrl'] = 'Assets/appLogo.png';
    await _open(tester, backend, size: const Size(320, 640));
    await _tap(tester, 'JOURNEY');
    await _tap(tester, 'First');
    expect(find.text('Edit'), findsOneWidget);
    await _openJourneyImageMenu(tester);
    await _tap(tester, 'DELETE IMAGE');
    expect(find.text('UPLOAD IMAGE'), findsOneWidget);
    expect(backend.lastPayload, isNull);
    await _tap(tester, 'Cancel');
    expect(find.text('UPLOAD IMAGE'), findsNothing);
    expect(backend.lastPayload, isNull);

    await _openJourneyImageMenu(tester);
    await _tap(tester, 'DELETE IMAGE');
    await _tap(tester, 'Save');
    final journeys = backend.lastPayload!['journeys'] as List;
    expect(journeys, hasLength(2));
    expect(journeys[0]['mediaUrl'], isNull);
    expect(journeys[0]['title'], 'First');
    expect(journeys[1], _data()['journeys'][1]);
  });

  testWidgets(
    'journey upload from view mode keeps the selected image until Cancel',
    (tester) async {
      const picker = MethodChannel('plugins.flutter.io/image_picker');
      final messenger = tester.binding.defaultBinaryMessenger;
      String? selection;
      messenger.setMockMethodCallHandler(picker, (call) async {
        expect(call.method, 'pickImage');
        return selection;
      });
      addTearDown(() => messenger.setMockMethodCallHandler(picker, null));
      final backend = _Backend();
      await _open(tester, backend);
      await _tap(tester, 'JOURNEY');
      await _tap(tester, 'Second');
      expect(find.text('UPLOAD IMAGE'), findsOneWidget);
      await _tap(tester, 'UPLOAD IMAGE');
      expect(find.text('Edit'), findsOneWidget);
      await _openJourneyImageMenu(tester);
      final remove = find.widgetWithText(PopupMenuItem<String>, 'DELETE IMAGE');
      expect(tester.widget<PopupMenuItem<String>>(remove).enabled, isFalse);
      selection = 'Assets/appLogo.png';
      await tester.tap(
        find.widgetWithText(PopupMenuItem<String>, 'UPLOAD IMAGE'),
      );
      await tester.pumpAndSettle();
      expect(find.text('Cancel'), findsOneWidget);
      expect(
        tester.widget<ProfileImage>(find.byType(ProfileImage).last).localPath,
        selection,
      );
      await tester.enterText(find.byType(TextField).first, 'Draft');
      await _openJourneyImageMenu(tester);
      selection = 'Assets/CountryPage/indian_flag.png';
      await _tap(tester, 'UPLOAD IMAGE');
      expect(
        tester.widget<ProfileImage>(find.byType(ProfileImage).last).localPath,
        selection,
      );
      expect(find.text('Draft'), findsOneWidget);
      await _tap(tester, 'Cancel');
      expect(find.text('UPLOAD IMAGE'), findsOneWidget);
      expect(find.text('Second'), findsOneWidget);
      expect(backend.lastPayload, isNull);
    },
  );

  testWidgets(
    'adds, edits and deletes the selected journey on a small screen',
    (tester) async {
      final backend = _Backend();
      await _open(tester, backend, size: const Size(320, 640));
      await _tap(tester, 'JOURNEY');
      await _tap(tester, 'Add Journey');
      await tester.enterText(find.byType(TextField).at(0), 'Third');
      await tester.enterText(find.byType(TextField).at(1), '2020');
      await tester.enterText(find.byType(TextField).at(2), 'Third post');
      await _tap(tester, 'Save');
      expect(backend.lastPayload!['journeys'], hasLength(3));
      expect(backend.lastPayload!['journeys'].last['year'], 2020);
      expect(backend.lastPayload!['journeys'].last['body'], 'Third post');
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      await _tap(tester, 'Third');
      await _tap(tester, 'Edit');
      await tester.enterText(find.byType(TextField).at(0), 'Renamed');
      await _tap(tester, 'Save');
      expect(backend.lastPayload!['journeys'].last['title'], 'Renamed');
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      await _tap(tester, 'Renamed');
      final delete = find.byIcon(Icons.delete_outline);
      await tester.ensureVisible(delete);
      await tester.pumpAndSettle();
      await tester.tap(delete);
      await tester.pumpAndSettle();
      await _tap(tester, 'Delete');
      expect(backend.lastPayload!['journeys'], hasLength(2));
      expect(find.text('Renamed'), findsNothing);
    },
  );

  String makeJwt(Map<String, dynamic> claims) {
    final header = base64Url.encode(utf8.encode('{"alg":"HS256","typ":"JWT"}')).replaceAll('=', '');
    final payload = base64Url.encode(utf8.encode(jsonEncode(claims))).replaceAll('=', '');
    return '$header.$payload.sig';
  }

  test(
    'resolves linked politician via /me/logins and paginated /profile/politicians when auth and /me omit politicianId',
    () async {
      SharedPreferences.setMockInitialValues({
        'isLogged': true,
        'role': 'ROLE_POLITICIAN',
        'accessToken': makeJwt({'role': 'ROLE_POLITICIAN', 'sub': 'uuid-93'}),
        'userUuid': 'uuid-93',
      });
      final requests = <String>[];
      final fullData = _data();
      final dio = Dio()
        ..interceptors.add(
          InterceptorsWrapper(
            onRequest: (options, handler) {
              final path = options.uri.path;
              requests.add(path);
              Object data;
              if (path.endsWith('/profile/me')) {
                data = {'firstName': 'Dev', 'surname': 'Rao'};
              } else if (path.endsWith('/me/logins')) {
                data = {
                  'items': [
                    {'id': 1, 'userId': 93, 'eventType': 'LOGIN'},
                  ],
                  'page': 0,
                  'size': 1,
                  'hasNext': false,
                };
              } else if (path.endsWith('/profile/politicians')) {
                final page = options.queryParameters['page'] ?? 0;
                data = page == 0
                    ? {
                        'items': [
                          {'id': 10, 'userId': 44},
                        ],
                        'page': 0,
                        'totalPages': 2,
                        'hasNext': true,
                      }
                    : {
                        'items': [
                          {'id': 37, 'userId': 93},
                        ],
                        'page': 1,
                        'totalPages': 2,
                        'hasNext': false,
                      };
              } else {
                data = fullData;
              }
              handler.resolve(
                Response(
                  requestOptions: options,
                  statusCode: 200,
                  data: {'success': true, 'data': data},
                ),
              );
            },
          ),
        );

      final profile = await UserProfileApi(dio: dio).fetchProfile();
      expect(profile.id, 37);
      expect(profile.fullName, 'Dev Rao');
      expect(requests, [
        '/api/v1/profile/me',
        '/api/v1/me/logins',
        '/api/v1/profile/politicians',
        '/api/v1/profile/politicians',
        '/api/v1/profile/politicians/37/full',
      ]);
    },
  );

  test(
    'captures politicianId from JWT on login/refresh when body omits it and rejects mismatched uuid',
    () async {
      final prefs = await SharedPreferences.getInstance();
      final goodJwt = makeJwt({
        'role': 'ROLE_POLITICIAN',
        'userUuid': 'owner',
        'politicianId': 37,
      });
      await PoliticianLink.capture(prefs, {
        'auth': {
          'role': 'ROLE_POLITICIAN',
          'userUuid': 'owner',
          'accessToken': goodJwt,
        },
      });
      await prefs.setString('userUuid', 'owner');
      expect(await PoliticianLink.resolve(prefs, {}), 37);

      final wrongUuidJwt = makeJwt({
        'role': 'ROLE_POLITICIAN',
        'userUuid': 'other',
        'politicianId': 99,
      });
      await PoliticianLink.capture(prefs, {
        'auth': {
          'role': 'ROLE_POLITICIAN',
          'userUuid': 'owner',
          'accessToken': wrongUuidJwt,
        },
      });
      expect(await PoliticianLink.resolve(prefs, {}), isNull);
    },
  );

  test(
    'falls back to /api/v1/events when /profile/politicians omits userId, and explicit null /me still denies',
    () async {
      final jwt = makeJwt({
        'role': 'ROLE_POLITICIAN',
        'userUuid': 'uuid-93',
        'userId': 93,
      });
      SharedPreferences.setMockInitialValues({
        'isLogged': true,
        'role': 'ROLE_POLITICIAN',
        'accessToken': jwt,
        'userUuid': 'uuid-93',
      });
      bool explicitNull = false;
      final dio = Dio()
        ..interceptors.add(
          InterceptorsWrapper(
            onRequest: (options, handler) {
              final path = options.uri.path;
              Object data;
              if (path.endsWith('/profile/me')) {
                data = {
                  'firstName': 'Dev',
                  if (explicitNull) 'politicianId': null,
                };
              } else if (path.endsWith('/profile/politicians')) {
                data = {
                  'items': [
                    {'id': 37},
                  ],
                  'page': 0,
                  'hasNext': false,
                };
              } else if (path.endsWith('/events')) {
                data = {
                  'items': [
                    {
                      'authorUserId': 93,
                      'author': {'kind': 'POLITICIAN', 'id': 37},
                    },
                  ],
                  'page': 0,
                  'hasNext': false,
                };
              } else {
                data = _data();
              }
              handler.resolve(
                Response(
                  requestOptions: options,
                  statusCode: 200,
                  data: {'success': true, 'data': data},
                ),
              );
            },
          ),
        );

      final api = UserProfileApi(dio: dio);
      final profile = await api.fetchProfile();
      expect(profile.id, 37);

      explicitNull = true;
      await expectLater(api.fetchProfile(), throwsA(isA<UserProfileException>()));
      await expectLater(
        api.patchPolitician(profile),
        throwsA(isA<ProfileAccessDenied>()),
      );
    },
  );

  test(
    'refuses to guess when multiple politicians share the same userId',
    () async {
      final jwt = makeJwt({
        'role': 'ROLE_POLITICIAN',
        'userUuid': 'uuid-93',
        'userId': 93,
      });
      SharedPreferences.setMockInitialValues({
        'isLogged': true,
        'role': 'ROLE_POLITICIAN',
        'accessToken': jwt,
        'userUuid': 'uuid-93',
      });
      final requests = <String>[];
      final dio = Dio()
        ..interceptors.add(
          InterceptorsWrapper(
            onRequest: (options, handler) {
              final path = options.uri.path;
              requests.add(path);
              final data = path.endsWith('/profile/me')
                  ? {'firstName': 'Dev'}
                  : path.endsWith('/profile/politicians')
                  ? {
                      'items': [
                        {'id': 37, 'userId': 93},
                        {'id': 38, 'userId': 93},
                      ],
                      'page': 0,
                      'hasNext': false,
                    }
                  : {'items': [], 'page': 0, 'hasNext': false};
              handler.resolve(
                Response(
                  requestOptions: options,
                  statusCode: 200,
                  data: {'success': true, 'data': data},
                ),
              );
            },
          ),
        );

      await expectLater(
        UserProfileApi(dio: dio).fetchProfile(),
        throwsA(isA<UserProfileException>()),
      );
      expect(requests, isNot(anyElement(contains('/politicians/37'))));
      expect(requests, isNot(anyElement(contains('/politicians/38'))));
    },
  );
}
