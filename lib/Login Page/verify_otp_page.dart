import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:gen_tentra_mobile_application/Login%20Page/Login%20Bloc/login_bloc.dart';
import 'package:gen_tentra_mobile_application/Login%20Page/Login%20Bloc/login_state.dart';
import 'package:gen_tentra_mobile_application/Login%20Page/Sign%20up/address_page.dart';
import 'package:gen_tentra_mobile_application/Login%20Page/Sign%20up/signup_page.dart';
import 'package:gen_tentra_mobile_application/Login%20Page/password_verification_page.dart';
import 'package:gen_tentra_mobile_application/Reusable%20Functions/reusable_functions.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../Reusable Functions/Bottom Navigation/bloc_conde_in_one_navigation.dart';
import '../Reusable Functions/Bottom Navigation/main_page.dart';
import '../Reusable Functions/Drawer/bloc_code_in_one.dart';
import 'Login Bloc/login_event.dart';
import 'login_apis.dart';
import 'login_pages_data.dart';
import 'politician_link.dart';
import 'package:flutter/services.dart';
class VerifyOtpPage extends StatefulWidget {
  String fromWhereICame;
   VerifyOtpPage({super.key, required this.fromWhereICame});

  @override
  State<VerifyOtpPage> createState() => _VerifyOtpPageState();
}

class _VerifyOtpPageState extends State<VerifyOtpPage> {
  late final List<TextEditingController> otpControllers;
  late LoginBloc loginBloc;

  @override
  void initState() {
    super.initState();

    loginBloc = context.read<LoginBloc>();
    otpControllers = List.generate(6, (_) => TextEditingController());

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;


    });
  }

  @override
  void dispose() {
    //loginBloc.add(ClearOtpStatusEvent());

    for (final controller in otpControllers) {
      controller.dispose();
    }

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {

    return BlocListener<LoginBloc, LoginState>(
      listenWhen: (previous, current) {
        final newError =
            !previous.isError &&
                current.isError &&
                current.errorMessage.isNotEmpty;

        final navigationChanged =
            previous.navigateToNewUser != current.navigateToNewUser ||
                previous.navigateToOldUser != current.navigateToOldUser;

        final otpResent =
            previous.otpResent != current.otpResent;

        return newError || navigationChanged || otpResent;
      },
      listener: (context, state) async {

        if (state.otpResent) {

          context.read<LoginBloc>().add(ClearOtpResentEvent());
        }
        if (state.isError) {
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(
              SnackBar(
                content: Text(
                  state.errorMessage.contains(
                    'The status code of 401 has the following meaning:',
                  )
                      ? 'OTP is wrong'
                      : state.errorMessage.contains('has a status code of 530')
                      ? 'Please contact the owner'
                      : state.errorMessage.contains('The connection errored')
                      ? 'You are offline'
                      : state.errorMessage.contains('Failed host lookup:')
                      ? 'Please contact the owner'
                      : state.errorMessage,
                ),
                backgroundColor: Colors.red,
              ),
            );
        }

        if (state.navigateToNewUser) {
          final token = state.verificationToken;

          loginBloc.add(ResetNavigationEvent());

          if (!mounted) return;
          if (!state.requirePassword && widget.fromWhereICame=="From SignUp page") {

            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => BlocProvider.value(
                  value: loginBloc,
                  child: AddressPage(
                    verificationToken: token,
                  ),
                ),
              ),
            );
          } else {
            if (widget.fromWhereICame == "From SignUp page") {
              // The original SignupPage is still underneath VerifyOtpPage.
              // Return to it without destroying the LoginBloc.
              Navigator.pop(context);
            } else {
              // Replace only VerifyOtpPage, keeping the route that owns
              // LoginBloc alive.
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(
                  builder: (_) => BlocProvider.value(
                    value: loginBloc,
                    child: const SignupPage(),
                  ),
                ),
              );
            }
          }

          return;
        }

        if (state.navigateToOldUser && state.requirePassword == true) {
          final token = state.verificationToken;
          loginBloc.add(ResetNavigationEvent());

          if (!mounted) return;
          Navigator.pushAndRemoveUntil(
            context,
            MaterialPageRoute(
              builder: (_) =>
                  PasswordVerificationPage(verificationToken: token),
            ),
            (route) => false,
          );
          return;
        } else if (state.navigateToOldUser && !state.requirePassword) {
          loginBloc.add(ResetNavigationEvent());
          try {
            final result = await LoginApi().passwordVerification(
              state.verificationToken,
              null,
            );

            final auth = result["auth"];

            final prefs = await SharedPreferences.getInstance();

            await PoliticianLink.capture(prefs, result);
            await prefs.setString("accessToken", auth["accessToken"]);
            await prefs.setString("refreshToken", auth["refreshToken"]);
            await prefs.setString("userUuid", auth["userUuid"]);
            await prefs.setString("role", auth['role']);
            if(auth['role']=="ROLE_PARTY_ADMIN") {
              await prefs.setString("AdminOfParty", result["data"]["partyId"].toString());
            }

            await prefs.setInt(
              "loginTime",
              DateTime.now().millisecondsSinceEpoch,
            );
            await prefs.setBool("isLogged", true);

            if (!mounted) return;

            Navigator.pushAndRemoveUntil(
              context,
              MaterialPageRoute(
                builder: (_) => MultiBlocProvider(
                  providers: [
                    BlocProvider(create: (_) => BottomNavBloc()),
                    BlocProvider(create: (_) => DrawerBloc()),
                  ],
                  child: MainPage(),
                ),
              ),
              (route) => false,
            );
            return;
          } catch (e) {
            if (!context.mounted) return;

            final messenger = ScaffoldMessenger.maybeOf(context);
            // if (messenger == null) return;
            //
            // messenger.showSnackBar(
            //   SnackBar(
            //     content: Text(e.toString()),
            //     backgroundColor: Colors.green,
            //   ),
            // );
          }
        }
      },
      child: BlocBuilder<LoginBloc, LoginState>(
        buildWhen: (previous, current) {
          return previous.isVerifyingOtp != current.isVerifyingOtp ||
              previous.isSuccess != current.isSuccess ||
              previous.isError != current.isError ||
              previous.navigateToNewUser != current.navigateToNewUser ||
              previous.navigateToOldUser != current.navigateToOldUser;
        },
        builder: (context, state) {
          return GestureDetector(
            onTap: () {
              FocusScope.of(context).unfocus();
            },
            child: Scaffold(
              body: LayoutBuilder(
                builder: (context, constraint) {
                  return SingleChildScrollView(
                    child: Padding(
                      padding: EdgeInsets.only(
                        left: MediaQuery.of(context).size.width * 0.09,
                        right: MediaQuery.of(context).size.width * 0.09,
                      ),
                      child: Column(
                        children: [
                          SizedBox(
                            height: MediaQuery.of(context).size.height * 0.07,
                          ),
                          Align(
                            alignment: Alignment.topLeft,
                            child: Transform.rotate(
                              angle: 3.14159,
                              child: InkWell(
                                onTap: () {
                                  context.read<LoginBloc>().add(
                                    ClearOtpStatusEvent(),
                                  );
                                  Navigator.pop(context);
                                },
                                child: SvgPicture.asset(
                                  LoginPageData.arrowIcon,
                                  color: Color(0xFFFE3A31),
                                  width:
                                      MediaQuery.of(context).size.width * 0.05,
                                ),
                              ),
                            ),
                          ),
                          SizedBox(
                            height: MediaQuery.of(context).size.height * 0.07,
                          ),
                          Text(
                            LoginPageData.safetyStartHere,
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 24,
                              letterSpacing: 0.31,
                            ),
                          ),
                          SizedBox(
                            height: MediaQuery.of(context).size.height * 0.005,
                          ),
                          Text(
                            LoginPageData.weSentDigit,
                            style: TextStyle(
                              fontWeight: FontWeight.w400,
                              fontSize: 15,
                              letterSpacing: 0.31,
                              color: ColorScheme.of(
                                context,
                              ).onSurface.withValues(alpha: 0.6),
                            ),
                          ),
                          SizedBox(
                            height: MediaQuery.of(context).size.height * 0.04,
                          ),
                          OtpInputFields(
                            key: const ValueKey("otp_fields"),
                            otpControllers: otpControllers,
                          ),
                          SizedBox(height: 10),
                          if (state.isVerifyingOtp)
                            Padding(
                              padding: EdgeInsets.only(top: 20),
                              child: CircularProgressIndicator(
                                strokeWidth: 2.5,
                                color: Color(0xFFFE3A31),
                              ),
                            ),
                          if (state.isSuccess)
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  "Success",
                                  style: TextStyle(
                                    color: Color(0xFF6DBE45),
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                SizedBox(width: 6),
                                Icon(
                                  Icons.check_circle,
                                  color: Color(0xFF6DBE45),
                                  size: 16,
                                ),
                              ],
                            ),
                          if (state.isError)
                            Align(
                              alignment: Alignment.topLeft,
                              child: const Text(
                                "Please enter a valid code",
                                style: TextStyle(
                                  color: Colors.red,
                                  fontWeight: FontWeight.w400,
                                  fontSize: 14,
                                ),
                              ),
                            ),

                          const SizedBox(height: 20),

                          BlocBuilder<LoginBloc, LoginState>(
                            buildWhen: (p, c) =>
                                p.resendTimer != c.resendTimer ||
                                p.canResendOtp != c.canResendOtp,
                            builder: (context, state) {
                              return Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  const Text(
                                    "Didn't get a code?",
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: Color(0xFF8B8B8B),
                                    ),
                                  ),
                                  Row(
                                    children: [
                                      InkWell(
                                        onTap: state.canResendOtp
                                            ? () {
                                                context.read<LoginBloc>().add(
                                                  ResendOtpEvent(),
                                                );
                                              }
                                            : null,
                                        child: Text(
                                          state.canResendOtp
                                              ? "Request new code "
                                              : "Request new code in ",
                                        ),
                                      ),
                                      if (!state.canResendOtp)
                                        Text(
                                          state.resendTimer.toString(),
                                          style: TextStyle(color: Colors.red),
                                        ),
                                    ],
                                  ),
                                ],
                              );
                            },
                          ),
                          SizedBox(
                            height: MediaQuery.of(context).size.height * 0.04,
                          ),
                          InkWell(
                            onTap: () {
                              if (state.isSuccess) {
                                context.read<LoginBloc>().add(
                                  ResetNavigationEvent(),
                                );
                              }
                            },
                            child: Container(
                              constraints: BoxConstraints(
                                maxWidth: 122,
                                minHeight: 40,
                              ),
                              decoration: BoxDecoration(
                                color: state.isSuccess
                                    ? null
                                    : ColorScheme.of(
                                        context,
                                      ).onSurface.withValues(alpha: 0.3),
                                gradient: state.isSuccess
                                    ? GradientColors.primaryGradient
                                    : null,
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(
                                    "Next",
                                    style: TextStyle(
                                      color: ColorScheme.of(context).surface,
                                    ),
                                  ),
                                  SizedBox(
                                    width:
                                        MediaQuery.of(context).size.width *
                                        0.02,
                                  ),
                                  SvgPicture.asset(LoginPageData.arrowIcon),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          );
        },
      ),
    );
  }
}
class OtpInputFields extends StatefulWidget {
  final List<TextEditingController> otpControllers;

  const OtpInputFields({
    super.key,
    required this.otpControllers,
  });

  @override
  State<OtpInputFields> createState() => _OtpInputFieldsState();
}

class _OtpInputFieldsState extends State<OtpInputFields> {
  late final List<FocusNode> focusNodes;

  String? lastSubmittedOtp;

  @override
  void initState() {
    super.initState();

    focusNodes = List.generate(
      widget.otpControllers.length,
          (_) => FocusNode(),
    );

    // Rebuild when focus changes.
    for (final node in focusNodes) {
      node.addListener(() {
        if (mounted) {
          setState(() {});
        }
      });
    }
  }

  @override
  void dispose() {
    for (final node in focusNodes) {
      node.dispose();
    }

    super.dispose();
  }

  void _verifyOtpIfComplete() {
    final otp = widget.otpControllers
        .map((controller) => controller.text)
        .join();

    final allFilled = widget.otpControllers.every(
          (controller) => controller.text.isNotEmpty,
    );

    if (!allFilled) {
      lastSubmittedOtp = null;
      return;
    }

    if (lastSubmittedOtp == otp) {
      return;
    }

    final loginBloc = context.read<LoginBloc>();

    if (loginBloc.state.isVerifyingOtp) {
      return;
    }

    lastSubmittedOtp = otp;

    loginBloc.add(
      VerifyOtpEvent(otp),
    );
  }

  void _handleChanged(String value, int index) {
    lastSubmittedOtp = null;

    // Update underline immediately.
    setState(() {});

    // If digit was deleted, stay on this field.
    if (value.isEmpty) {
      return;
    }

    // Digit entered -> move to next field.
    if (index < focusNodes.length - 1) {
      focusNodes[index + 1].requestFocus();
    }

    _verifyOtpIfComplete();
  }

  void _handleBackspace(int index) {
    final controller = widget.otpControllers[index];

    // ------------------------------------------
    // CASE 1:
    // Current field has a digit.
    //
    // Delete the digit but STAY on this field.
    // ------------------------------------------
    if (controller.text.isNotEmpty) {
      controller.clear();

      lastSubmittedOtp = null;

      setState(() {});

      return;
    }

    // ------------------------------------------
    // CASE 2:
    // Current field is already empty.
    //
    // Move to previous field.
    // Delete previous digit if present.
    // ------------------------------------------
    if (index > 0) {
      final previousController = widget.otpControllers[index - 1];

      focusNodes[index - 1].requestFocus();

      if (previousController.text.isNotEmpty) {
        previousController.clear();
      }

      lastSubmittedOtp = null;

      setState(() {});
    }
  }

  void _handleTap(int index) {
    final controller = widget.otpControllers[index];

    controller.selection = TextSelection.fromPosition(
      TextPosition(
        offset: controller.text.length,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: List.generate(
        widget.otpControllers.length,
            (index) {
          final controller = widget.otpControllers[index];

          final hasValue = controller.text.isNotEmpty;

          return SizedBox(
            width: 35,
            child: KeyboardListener(
              focusNode: FocusNode(
                debugLabel: 'keyboard_$index',
              ),
              onKeyEvent: (KeyEvent event) {
                if (event is KeyDownEvent &&
                    event.logicalKey == LogicalKeyboardKey.backspace) {
                  _handleBackspace(index);
                }
              },
              child: TextField(
                controller: controller,
                focusNode: focusNodes[index],

                textAlign: TextAlign.center,

                keyboardType: TextInputType.number,

                textInputAction:
                index == widget.otpControllers.length - 1
                    ? TextInputAction.done
                    : TextInputAction.next,

                autofillHints: index == 0
                    ? const [AutofillHints.oneTimeCode]
                    : null,

                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(1),
                ],

                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize:
                  MediaQuery.of(context).size.width * 0.06,
                ),

                decoration: InputDecoration(
                  counterText: "",

                  enabledBorder: UnderlineInputBorder(
                    borderSide: BorderSide(
                      color: hasValue
                          ? const Color(0xFFFD8454)
                          : Colors.grey,
                      width: 1.5,
                    ),
                  ),

                  focusedBorder: UnderlineInputBorder(
                    borderSide: BorderSide(
                      color: hasValue
                          ? const Color(0xFFFD8454)
                          : Colors.grey,
                      width: 2,
                    ),
                  ),
                ),

                onTap: () {
                  _handleTap(index);
                },

                onChanged: (value) {
                  _handleChanged(value, index);
                },

                onEditingComplete: () {
                  if (index <
                      widget.otpControllers.length - 1) {
                    focusNodes[index + 1].requestFocus();
                  } else {
                    _verifyOtpIfComplete();
                  }
                },
              ),
            ),
          );
        },
      ),
    );
  }
}
