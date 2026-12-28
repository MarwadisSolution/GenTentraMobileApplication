import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';
import 'package:gal/gal.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';
import '../Login Page/politician_link.dart';
// String temporarySavingOtp="";
String api = "https://gentantrabackend-production.up.railway.app";


class AdminChecking {
  static Future<bool> isAdmin(int partyId) async {
    final prefs = await SharedPreferences.getInstance();

    final String? adminPartyId = prefs.getString("AdminOfParty");

    return adminPartyId == partyId.toString();
  }
}

Future<String?> getAccessToken() async {
  final prefs = await SharedPreferences.getInstance();
  return prefs.getString("accessToken");
}
///--------------For background color----------------
class GradientColors {
  static const LinearGradient primaryGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.topRight,
    colors: [ Color(0xFFFE3A31),Color(0xFFFD8454),],
  );
}
class GradientColorsForBellowAppbar {
  static const LinearGradient gradientBelowAppbar = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.topRight,
    colors: [ Color(0xFFFE3A31),Color(0xFFFD8454),],
  );
}
//------------------------------------------------------
const SizedBox h10 = SizedBox(height: 10);
const SizedBox h20 = SizedBox(height: 20);
const SizedBox w10 = SizedBox(width: 10);
const SizedBox w5 = SizedBox(width: 5);
const SizedBox w30 = SizedBox(width: 30);
///----------------App bar
Future<void> logoutUser() async {
  final prefs = await SharedPreferences.getInstance();

  await prefs.remove("accessToken");
  await prefs.remove("refreshToken");
  await prefs.remove("userUuid");
  await prefs.remove("politicianId");
  await PoliticianLink.clear(prefs);
  await prefs.remove("userId");
  if(prefs.getString('role')=="ROLE_PARTY_ADMIN") {
    await prefs.remove("AdminOfParty");
  }
  await prefs.remove("role");
  await prefs.remove("loginTime");
  await prefs.setBool("isLogged", false);
  // Clear Flutter's in-memory image cache.
  PaintingBinding.instance.imageCache.clear();
  PaintingBinding.instance.imageCache.clearLiveImages();


  await DefaultCacheManager().emptyCache();
}
//----------------------------------------------
class AppbarPage extends StatelessWidget implements PreferredSizeWidget {
  final String title;
  final Widget? leading;
  final bool automaticallyImplyLeading;
  const AppbarPage({
    super.key,
    required this.title,
    this.leading,
    this.automaticallyImplyLeading = false,
  });

  @override
  Size get preferredSize =>
      Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    return AppBar(
      // centerTitle: true,
      automaticallyImplyLeading: automaticallyImplyLeading,
      iconTheme: IconThemeData(color: ColorScheme.of(context).surface),

      leadingWidth: 60,
      //-------------------------------------------------------------------------------------
      elevation: 0,
      flexibleSpace: Container(
        decoration: const BoxDecoration(
          gradient: GradientColors.primaryGradient,
        ),
      ),
      title:
      Padding(
        padding: EdgeInsets.only(top: 12,bottom: 20),
        child: Text(
          title,
          style: TextStyle(
            color: ColorScheme.of(context).surface,
            fontWeight: FontWeight.bold,
            fontSize: (MediaQuery.of(context).size.width * 0.06).clamp(16.0, 20.0),
          ),
        ),
      ),
      leading: leading!=null?
      Padding(padding: EdgeInsets.only(left: 20,bottom: 20),child: leading,):null,
      actions:[
        IconButton(
          onPressed: (){},
          icon: SvgPicture.asset("Assets/appBar&NavBar/plusIcon.svg"),
        ),
        IconButton(
          onPressed: (){},
          icon: SvgPicture.asset("Assets/appBar&NavBar/bellIcon.svg"),
        )
      ]
    );
  }
}
///----------Text Field-----
class CustomTextField extends StatelessWidget {
  final TextEditingController controller;
  final String labelText;
  final bool isRequired;
  final ValueChanged<String>? onChanged;
  final TextInputType keyboardType;
  final TextStyle? textStyle;
  final int? maxLength;
  final Widget? prefixIcon;
  final List<Widget>? suffixIcons;
  final double? height;
  final int?maxLines;
final bool readOnly;
  const CustomTextField({
    super.key,
    required this.controller,
    required this.labelText,
    this.isRequired = false,
    this.onChanged,
    this.keyboardType = TextInputType.text,
    this.textStyle,
    this.maxLength,
    this.prefixIcon,
    this.suffixIcons,
    this.height,
    this.maxLines=1,
    this.readOnly=false,

  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      child: TextField(
        readOnly: readOnly,
        controller: controller,
        onChanged: onChanged,
        keyboardType: keyboardType,
        maxLines: maxLines,
        cursorColor: ColorScheme.of(context).onSurface,
        style: textStyle ??
             TextStyle(
              fontSize: (MediaQuery.of(context).size.width * 0.06).clamp(14.0, 18.0),
              fontWeight: FontWeight.w500,
            ),
        maxLength: maxLength,
        decoration: InputDecoration(
          counterText: "",
          label: RichText(
            text: TextSpan(
              children: [
                TextSpan(
                  text: labelText,
                  style: TextStyle(
                    fontSize: MediaQuery.of(context).size.width*0.044,
                    color: ColorScheme.of(context).onSurface.withValues(alpha: 0.3),
                  ),
                ),
                if (isRequired)
                  const TextSpan(
                    text: " *",
                    style: TextStyle(
                      color: Colors.red,
                    ),
                  ),
              ],
            ),
          ),
          prefixIcon: prefixIcon,
          suffixIcon: suffixIcons == null
              ? null
              : Row(
            mainAxisSize: MainAxisSize.min,
            children: suffixIcons!,
          ),
          labelStyle: TextStyle(
            color: ColorScheme.of(context).onSurface.withValues(alpha: 0.3),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(
              color: ColorScheme.of(context).onSurface.withValues(alpha: 0.3),
              width: 1,
            ),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(
              color: ColorScheme.of(context).onSurface.withValues(alpha: 0.3),
              width: 1,
            ),
          ),
        ),
      ),
    );
  }
}
///---------------Image Download----
Future<void> downloadImage(String imageUrl, BuildContext context) async {
  try {
    final response = await Dio().get(
      imageUrl,
      options: Options(responseType: ResponseType.bytes),
    );

    await Gal.putImageBytes(
      response.data,
      name: "logo_${DateTime.now().millisecondsSinceEpoch}",
    );
ScaffoldMessenger.of(context).showSnackBar(SnackBar(
    backgroundColor: Colors.green,
    content: Text("Image downloaded successfully",style: TextStyle(color: Colors.white),)));
    print("Image saved successfully");
  } catch (e) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        backgroundColor: Colors.red,
        content: Text("Downloading Failed. Please try again",style: TextStyle(color: Colors.white),)));
    print("Error: $e");
  }
}

///--------------------------
///

Widget buildImageWidget(
    String imagePath, {
      double? width,
      double? height,
      BoxFit fit = BoxFit.fill,
      String? name,
      BuildContext? context,
    }) {
  final path = imagePath.trim();

  Widget image;

  // Empty image path.
  if (path.isEmpty) {
    image = _imagePlaceholder(
      width: width,
      height: height,
    );
  } else {
    // Network image check.
    final isNetwork = path.startsWith('http://') ||
        path.startsWith('https://') ||
        path.startsWith('/') ||
        path.startsWith('api/') ||
        path.startsWith('uploads/') ||
        path.startsWith('media/') ||
        path.startsWith('images/');

    if (isNetwork) {
      String imageUrl = path;

      if (!imageUrl.startsWith('http://') &&
          !imageUrl.startsWith('https://')) {
        if (imageUrl.startsWith('/')) {
          imageUrl = '$api$imageUrl';
        } else {
          imageUrl = '$api/$imageUrl';
        }
      }

      image = CachedNetworkImage(
        imageUrl: imageUrl,
        width: width,
        height: height,
        fit: fit,
        placeholder: (context, url) => _imagePlaceholder(
          width: width,
          height: height,
        ),
        errorWidget: (context, url, error) => Image.network(
          imageUrl,
          width: width,
          height: height,
          fit: fit,
          errorBuilder: (_, _, _) => _imagePlaceholder(
            width: width,
            height: height,
            showError: true,
          ),
        ),
        fadeInDuration: Duration.zero,
        fadeOutDuration: Duration.zero,
      );
    } else {
      image = Image.file(
        File(path),
        width: width,
        height: height,
        fit: fit,
        cacheWidth: 600,
        errorBuilder: (context, error, stackTrace) {
          return _imagePlaceholder(
            width: width,
            height: height,
            showError: true,
          );
        },
      );
    }
  }

  // If name is not provided, show only the image.
  if (name == null || name.trim().isEmpty) {
    return image;
  }

  final double screenWidth = MediaQueryData.fromView(
    WidgetsBinding.instance.platformDispatcher.views.first,
  ).size.width;

  // Badge dimensions.
  final double badgeBottom = (height ?? 0) * (20.0 / 339.0);
  final double badgeRight = (width ?? 0) * (20.0 / 280.0);

  final double badgeHorizontalPadding =
      (width ?? 0) * (12.0 / 280.0);

  final double badgeVerticalPadding =
      (height ?? 0) * (5.0 / 339.0);

  final double badgeRadius = (width ?? 0) * (14.0 / 280.0);

  return Stack(
    fit: StackFit.expand,
    children: [
      // Image.
      image,

      // Name badge inside image.
      Positioned(
        bottom: badgeBottom+10,
        right: badgeRight+20,
        child: Container(
          padding: EdgeInsets.symmetric(
            horizontal: badgeHorizontalPadding+10,
            vertical: badgeVerticalPadding+5,
          ),
          decoration: BoxDecoration(
            color: Colors.black.withValues(alpha: 0.5),
            borderRadius: BorderRadius.circular(
              20,
            ),
          ),
          child: Text(
            name.trim(),
            style: TextStyle(
              // fontSize: (screenWidth * (15.0 / 375.0))
              //     .clamp(14.0, 16.0),
              // fontWeight: FontWeight.w700,
       color: Colors.white,
              fontSize: (screenWidth * (13.0 / 375.0)),
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ),
    ],
  );
}

Widget _imagePlaceholder({
  double? width,
  double? height,
  bool showError = false,
}) {
  return SizedBox(
    width: width,
    height: height,
    child: ColoredBox(
      color: Colors.grey.shade200,
      child: Center(
        child: Icon(
          showError ? Icons.image : Icons.person_outline,
          color: Colors.grey,
        ),
      ),
    ),
  );
}

// Widget _imagePlaceholder({
//   double? width,
//   double? height,
//   bool showError = false,
// }) {
//   return SizedBox(
//     width: width,
//     height: height,
//     child: ColoredBox(
//       color: Colors.grey.shade200,
//       child: Center(
//         child: Icon(
//           showError ? Icons.image : Icons.person_outline,
//           color: Colors.grey,
//         ),
//       ),
//     ),
//   );
// }

Future<void> launchWebsite(String url) async {
  if (url.trim().isEmpty || url == '-') return;

  String formattedUrl = url.trim();

  if (!formattedUrl.startsWith('http://') &&
      !formattedUrl.startsWith('https://')) {
    formattedUrl = 'https://$formattedUrl';
  }

  final Uri uri = Uri.parse(formattedUrl);

  final launched = await launchUrl(
    uri,
    mode: LaunchMode.externalApplication,
  );

}

///Vertical action menu, as it is for party admin only. on tapping
///Plus button design
class VerticalActionMenu extends StatelessWidget{
  final List<ActionMenuItem>items;
  final double? width;
  final double? height;
  const VerticalActionMenu({
   super.key,
   required this.items,
   this.width,
   this.height,
});
  @override
  Widget build(BuildContext context){
    final screenWidth = MediaQuery.of(context).size.width;
    final screenHeight = MediaQuery.of(context).size.height;

    final menuWidth = width ?? screenWidth * 0.19;
    final menuHeight = height ?? screenHeight * 0.27;
    return Material(
      color: Colors.transparent,
      child: Container(
        width: menuWidth,
        height: menuHeight,
        padding: EdgeInsets.symmetric(vertical: screenHeight * 0.012),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(MediaQuery.of(context).size.height*0.053),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: items.map((item){
            return ActionMenuButton(
              imageIcon: item.imageIcon,
              title: item.title,
              onTap: item.onTap,
            );
          }).toList(),
        ),
      ),
    );
  }
}
class ActionMenuItem {
  final String imageIcon;
  final String title;
  final VoidCallback onTap;

  const ActionMenuItem({
    required this.imageIcon,
    required this.title,
    required this.onTap,
  });
}
class ActionMenuButton extends StatefulWidget {
  final String imageIcon;
  final String title;
  final VoidCallback onTap;

  const ActionMenuButton({
    super.key,
    required this.imageIcon,
    required this.title,
    required this.onTap,
  });

  @override
  State<ActionMenuButton> createState() => _ActionMenuButtonState();
}

class _ActionMenuButtonState extends State<ActionMenuButton> {
  final ValueNotifier<bool> isSelected = ValueNotifier(false);

  @override
  void dispose() {
    isSelected.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: isSelected,
      builder: (context, selected, _) {
        return InkWell(
          onTap: () {
            isSelected.value = !selected;
            widget.onTap();
          },
          child: Column(
            children: [
              SvgPicture.asset(
                widget.imageIcon,
                color: selected
                    ? Color(0xFFFE3A31)
                    :  Color(0xFF000000)
              ),
              SizedBox(height: MediaQuery.of(context).size.height*0.01),
              Text(
                widget.title,
                style: TextStyle(
                  color: selected
                      ? Colors.black
                      : const Color(0xFF000000).withValues(alpha: 0.4),
                  fontSize: MediaQuery.of(context).size.height * 0.012,
                  fontWeight: FontWeight.w400,
                  letterSpacing: 0.22,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
