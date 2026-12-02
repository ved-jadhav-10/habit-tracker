import 'package:material_ui/material_ui.dart';

import '../theme/colors.dart';
import 'app_icons.dart';

/// Bottom sheet grid of icons. Returns the chosen icon key.
Future<String?> showIconPicker(BuildContext context, {String? selected}) {
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    builder: (_) => _IconPickerSheet(selected: selected),
  );
}

class _IconPickerSheet extends StatelessWidget {
  const _IconPickerSheet({this.selected});
  final String? selected;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return SafeArea(
      child: SizedBox(
        height: MediaQuery.sizeOf(context).height * 0.5,
        child: GridView.count(
          crossAxisCount: 6,
          padding: const EdgeInsets.all(16),
          mainAxisSpacing: 8,
          crossAxisSpacing: 8,
          children: [
            for (final entry in appIcons.entries)
              Semantics(
                label: entry.key,
                button: true,
                child: InkWell(
                  borderRadius: BorderRadius.circular(6),
                  onTap: () => Navigator.pop(context, entry.key),
                  child: Container(
                    decoration: BoxDecoration(
                      color: entry.key == selected ? c.hover : null,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Icon(entry.value, color: c.text),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
