import 'package:flutter_i18n/flutter_i18n.dart';
import 'package:material_ui/material_ui.dart';

/// Date of the release: today, yesterday or a past date chosen in the calendar. Scheduling (a
/// future date) is not available yet.
class ReleaseDateChipsWidget extends StatelessWidget {
  final DateTime selected;
  final DateTime today;
  final Color color;
  final ValueChanged<DateTime> onSelected;
  const ReleaseDateChipsWidget({ super.key, required this.selected, required this.today, required this.color, required this.onSelected });

  /// Oldest date offered by the calendar.
  static const int maxPastYears = 5;

  DateTime get _yesterday => DateTime(today.year, today.month, today.day - 1);

  bool _isSameDay( DateTime a, DateTime b ) => a.year == b.year && a.month == b.month && a.day == b.day;

  Future<void> _pickDate( BuildContext context ) async {
    final date = await showDatePicker(
      context: context,
      initialDate: selected,
      firstDate: DateTime(today.year - maxPastYears),
      lastDate: today,
    );

    if ( date != null ) {
      onSelected(date);
    }
  }

  @override
  Widget build(BuildContext context) {

    final isToday = _isSameDay(selected, today);
    final isYesterday = _isSameDay(selected, _yesterday);
    final isOther = !isToday && !isYesterday;
    final localizations = MaterialLocalizations.of(context);

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [

        _DateChip(
          label: FlutterI18n.translate(context, "pages.releases.today"),
          isSelected: isToday,
          color: color,
          onTap: () => onSelected(today),
        ),

        _DateChip(
          label: FlutterI18n.translate(context, "pages.releases.yesterday"),
          isSelected: isYesterday,
          color: color,
          onTap: () => onSelected(_yesterday),
        ),

        _DateChip(
          label: ( isOther ) ? localizations.formatMediumDate(selected) : FlutterI18n.translate(context, "pages.releases.choose_date"),
          icon: Icons.calendar_today_outlined,
          isSelected: isOther,
          color: color,
          onTap: () => _pickDate(context),
        ),

        _DateChip(
          label: "${FlutterI18n.translate(context, "pages.releases.schedule")} (${FlutterI18n.translate(context, "pages.releases.coming_soon")})",
          isSelected: false,
          color: color,
        ),

      ],
    );
  }
}

class _DateChip extends StatelessWidget {
  final String label;
  final IconData? icon;
  final bool isSelected;
  final Color color;
  final VoidCallback? onTap;
  const _DateChip({ required this.label, required this.isSelected, required this.color, this.icon, this.onTap });

  @override
  Widget build(BuildContext context) {

    final theme = Theme.of(context);
    final onTap = this.onTap;
    final icon = this.icon;

    return ChoiceChip(
      avatar: ( icon == null ) ? null : Icon(icon, size: 16),
      label: Text(label),
      selected: isSelected,
      showCheckmark: false,
      onSelected: ( onTap == null ) ? null : ( _ ) => onTap(),
      labelStyle: theme.textTheme.bodyMedium?.copyWith(
        color: ( isSelected ) ? color : null,
        fontWeight: ( isSelected ) ? FontWeight.w600 : null,
      ),
      selectedColor: color.withValues(alpha: 0.2),
      side: BorderSide(
        color: ( isSelected ) ? color : theme.colorScheme.onSurface.withValues(alpha: 0.2),
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
      ),
    );
  }
}
