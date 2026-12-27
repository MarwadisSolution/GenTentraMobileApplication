import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../ElectionPage/ElectionPage.dart';
import '../../EventPage/EventPage.dart';
import '../../Favourite/favourite_page.dart';
import '../../Home Page/home_page.dart';
import '../Drawer/drawer.dart';
import 'bloc_conde_in_one_navigation.dart';
import 'bottom_navigation_page.dart';

class MainPage extends StatelessWidget {
  MainPage({super.key});

  final GlobalKey<ScaffoldState> scaffoldKey = GlobalKey<ScaffoldState>();

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<BottomNavBloc, BottomNavState>(
      builder: (context, state) {
        final isFavourite = state.selectedIndex == 1;
        const navigation = BottomNavigationPage();
        return Scaffold(
          key: scaffoldKey,
          drawer: const DrawerPage(),
          extendBody: true,
          body: IndexedStack(
            index: state.selectedIndex,
            children: [
              HomePage(scaffoldKey: scaffoldKey),
              FavouritePage(
                scaffoldKey: scaffoldKey,
                bottomNavigationBar: isFavourite ? navigation : null,
              ),
              const SizedBox.shrink(),
              EventPage(scaffoldKey: scaffoldKey),
              ElectionPage(scaffoldKey: scaffoldKey),
            ],
          ),
          bottomNavigationBar: isFavourite ? null : navigation,
        );
      },
    );
  }
}
