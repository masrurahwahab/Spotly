import 'package:flutter/material.dart';
import '../theme.dart';

class SharedAppBar extends StatelessWidget implements PreferredSizeWidget {
  final String? title;
  final Widget? rightIcon;
  final VoidCallback? onRightIconPressed;

  const SharedAppBar({
    super.key,
    this.title,
    this.rightIcon,
    this.onRightIconPressed,
  });

  @override
  Widget build(BuildContext context) {
    return AppBar(
      backgroundColor: Colors.transparent,
      elevation: 0,
      leading: IconButton(
        icon: const Icon(Icons.menu, color: Colors.white),
        onPressed: () {},
      ),
      title: Text(
        title ?? 'Spotly',
        style: const TextStyle(
          fontWeight: FontWeight.bold,
          color: SpotlyTheme.brandLavender,
        ),
      ),
      actions: [
        if (rightIcon != null)
          IconButton(
            icon: rightIcon!,
            onPressed: onRightIconPressed ?? () {},
          )
        else
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: CircleAvatar(
              backgroundColor: Colors.white.withOpacity(0.2),
            ),
          ),
      ],
    );
  }

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);
}
