import 'package:flutter/material.dart';

import '../../core/theme/typography.dart';

/// Profile photo (Google) or initials, inside a gradient ring.
class Avatar extends StatelessWidget {
  const Avatar({super.key, required this.initials, this.photoUrl, this.size = 44});

  final String initials;
  final String? photoUrl;
  final double size;

  @override
  Widget build(BuildContext context) {
    final fallback = DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFF2A8F60), Color(0xFF1C5F86)]),
      ),
      child: Center(
        child: Text(initials, style: NTType.headline.copyWith(color: Colors.white, fontSize: size * 0.36)),
      ),
    );
    return Semantics(
      image: true,
      label: 'Profile picture',
      child: Container(
        width: size,
        height: size,
        padding: const EdgeInsets.all(2),
        decoration: const ShapeDecoration(
          shape: CircleBorder(),
          gradient: LinearGradient(colors: [Color(0xFF8CCBF5), Color(0xFF7BD49A)]),
        ),
        child: ClipOval(
          child: SizedBox.expand(
            child: photoUrl == null
                ? fallback
                : Image.network(photoUrl!, fit: BoxFit.cover, errorBuilder: (_, _, _) => fallback),
          ),
        ),
      ),
    );
  }
}
