import "package:material_ui/material_ui.dart";

import "../../../../core/theme/app_spacing.dart";

/// Ligne toggle générique — libellé à gauche, Switch à droite. Utilisée
/// dans les feuilles d'options (partie locale, partie en ligne…).
class AppToggleRow extends StatelessWidget {
  const AppToggleRow({
    required this.label,
    required this.value,
    required this.onChanged,
    super.key,
  });

  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.xs,
      ),
      child: Row(
        children: [
          Expanded(child: Text(label, style: tt.bodyMedium)),
          Switch(value: value, onChanged: onChanged),
        ],
      ),
    );
  }
}
