import 'package:material_ui/material_ui.dart';

import 'page_header.dart';

/// Temporary body for screens that are built in later steps.
class PlaceholderPage extends StatelessWidget {
  const PlaceholderPage({super.key, required this.title, required this.icon});

  final String title;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: ListView(children: [PageHeader(title: title, icon: icon)]),
    );
  }
}
