import 'package:material_ui/material_ui.dart';

/// A page pushed on top of a tab: back button, and a scrolling body.
class SubPageScaffold extends StatelessWidget {
  const SubPageScaffold({super.key, required this.children, this.actions, this.floatingActionButton});

  final List<Widget> children;
  final List<Widget>? actions;
  final Widget? floatingActionButton;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(actions: actions),
      floatingActionButton: floatingActionButton,
      body: SafeArea(
        child: ListView(padding: const EdgeInsets.only(bottom: 96), children: children),
      ),
    );
  }
}
