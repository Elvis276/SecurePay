import 'package:flutter/material.dart';
import 'package:securepay/widgets/app_navigation.dart';
import 'package:securepay/home.dart';
import 'package:securepay/history.dart';
import 'package:securepay/card_page.dart';
import 'package:securepay/profile.dart';

class MainNavigationWrapper extends StatefulWidget {
  const MainNavigationWrapper({super.key});

  @override
  State<MainNavigationWrapper> createState() => _MainNavigationWrapperState();
}

class _MainNavigationWrapperState extends State<MainNavigationWrapper> {
  int _selectedIndex = 0;

  // All pages are kept in memory - NO MORE REBUILDING!
  final List<Widget> _pages = [
    const HomePageWidget(),
    const HistoryPageWidget(),
    const CardPageWidget(),
    const ProfilepageWidget(),
  ];

  void _onTabTapped(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _selectedIndex,
        children: _pages,
      ),
      bottomNavigationBar: CustomBottomNavBar(
        selectedIndex: _selectedIndex,
        onTabTapped: _onTabTapped,
      ),
    );
  }
}
