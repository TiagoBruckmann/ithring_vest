import 'package:flutter_i18n/flutter_i18n.dart';
import 'package:ithring_vest/core/domain/entities/user_entity.dart';
import 'package:ithring_vest/design_system/style/theme/app_semantic_colors.dart';
import 'package:material_ui/material_ui.dart';

/// Card with the user's initials (generated locally, no third-party avatar), name, e-mail and the
/// month the account was created.
class ProfileHeaderWidget extends StatelessWidget {
  final UserEntity user;
  const ProfileHeaderWidget({ super.key, required this.user });

  /// Up to two initials: the first letter of the first and of the last name.
  static String initialsOf( String name ) {
    final parts = name.trim().split(RegExp(r'\s+')).where((part) => part.isNotEmpty).toList();
    if ( parts.isEmpty ) {
      return "";
    }

    final first = parts.first.characters.first;
    if ( parts.length == 1 ) {
      return first.toUpperCase();
    }

    return "$first${parts.last.characters.first}".toUpperCase();
  }

  @override
  Widget build(BuildContext context) {

    final theme = Theme.of(context);
    final createdAt = user.createdAt.toLocal();
    final memberSince = FlutterI18n.translate(
      context,
      "pages.settings.profile.member_since_date",
      translationParams: {
        "month": FlutterI18n.translate(context, "shared.months.${createdAt.month}"),
        "year": createdAt.year.toString(),
      },
    );

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppSemanticColors.of(context).subtleBorder,
        ),
      ),
      child: Row(
        spacing: 16,
        children: [

          ExcludeSemantics(
            child: CircleAvatar(
              radius: 32,
              backgroundColor: theme.colorScheme.primaryContainer,
              child: Text(
                initialsOf(user.name),
                style: theme.textTheme.titleLarge?.copyWith(
                  color: theme.colorScheme.onPrimaryContainer,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 4,
              children: [

                Text(
                  user.name,
                  style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w600),
                ),

                Text(
                  user.email,
                  style: theme.textTheme.bodyMedium,
                ),

                const SizedBox(height: 4),

                Text(
                  FlutterI18n.translate(context, "pages.settings.profile.member_since"),
                  style: theme.textTheme.bodySmall,
                ),

                Text(
                  memberSince,
                  style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
                ),

              ],
            ),
          ),

        ],
      ),
    );
  }
}
