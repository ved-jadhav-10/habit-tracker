import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/db/app_database.dart';
import '../../../core/theme/colors.dart';
import '../../../core/theme/typography.dart';
import '../../../core/utils/dates.dart';
import '../domain/body_logic.dart';
import '../providers.dart';

/// Log or edit weight and measurements for [day].
Future<void> showBodyForm(BuildContext context, {required DateTime day, BodyLog? existing}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (_) => BodyFormSheet(day: day, existing: existing),
  );
}

class BodyFormSheet extends ConsumerStatefulWidget {
  const BodyFormSheet({super.key, required this.day, this.existing});

  final DateTime day;
  final BodyLog? existing;

  @override
  ConsumerState<BodyFormSheet> createState() => _BodyFormSheetState();
}

class _BodyFormSheetState extends ConsumerState<BodyFormSheet> {
  late final _weight = _field(widget.existing?.weight);
  late final _bodyFat = _field(widget.existing?.bodyFat);
  late final _waist = _field(widget.existing?.waist);
  late final _chest = _field(widget.existing?.chest);
  late final _hips = _field(widget.existing?.hips);
  late final _arms = _field(widget.existing?.arms);

  TextEditingController _field(double? v) => TextEditingController(text: v == null ? '' : formatNumber(v));

  @override
  void dispose() {
    for (final c in [_weight, _bodyFat, _waist, _chest, _hips, _arms]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    await ref.read(bodyRepositoryProvider).save(
          day: dayKey(widget.day),
          weight: parseNumber(_weight.text),
          bodyFat: parseNumber(_bodyFat.text),
          waist: parseNumber(_waist.text),
          chest: parseNumber(_chest.text),
          hips: parseNumber(_hips.text),
          arms: parseNumber(_arms.text),
        );
    if (mounted) Navigator.pop(context);
  }

  Future<void> _delete() async {
    await ref.read(bodyRepositoryProvider).delete(dayKey(widget.day));
    if (mounted) Navigator.pop(context);
  }

  Widget _input(String label, TextEditingController controller, String unit) {
    return TextField(
      controller: controller,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      decoration: InputDecoration(labelText: label, suffixText: unit),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(DateFormat('EEEE, d MMM').format(widget.day), style: AppText.h2.copyWith(color: c.text)),
              const SizedBox(height: 16),
              Row(children: [
                Expanded(child: _input('Weight', _weight, 'kg')),
                const SizedBox(width: 12),
                Expanded(child: _input('Body fat', _bodyFat, '%')),
              ]),
              const SizedBox(height: 12),
              Row(children: [
                Expanded(child: _input('Waist', _waist, 'cm')),
                const SizedBox(width: 12),
                Expanded(child: _input('Chest', _chest, 'cm')),
              ]),
              const SizedBox(height: 12),
              Row(children: [
                Expanded(child: _input('Hips', _hips, 'cm')),
                const SizedBox(width: 12),
                Expanded(child: _input('Arms', _arms, 'cm')),
              ]),
              const SizedBox(height: 20),
              Row(children: [
                if (widget.existing != null)
                  TextButton.icon(
                    onPressed: _delete,
                    icon: Icon(LucideIcons.trash2, size: 16, color: c.tag(TagColor.red).foreground),
                    label: Text('Delete',
                        style: AppText.bodyMedium.copyWith(color: c.tag(TagColor.red).foreground)),
                  ),
                const Spacer(),
                FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: c.text,
                    foregroundColor: c.background,
                    padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                  ),
                  onPressed: _save,
                  child: const Text('Save'),
                ),
              ]),
            ],
          ),
        ),
      ),
    );
  }
}
