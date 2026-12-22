import 'package:flutter/material.dart';

import '../../app/app_config.dart';

class RicIllustration extends StatelessWidget {
  const RicIllustration({super.key, this.compact = false});
  final bool compact;
  @override
  Widget build(BuildContext context) {
    final size = compact ? 130.0 : 280.0;
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(
            width: size * .84,
            height: size * .84,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white.withValues(alpha: .12),
            ),
          ),
          Positioned(
            left: size * .1,
            top: size * .13,
            child: _bubble(Icons.recycling, compact ? 32 : 44),
          ),
          Transform.rotate(
            angle: -.08,
            child: Container(
              width: size * .48,
              height: size * .6,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(24),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.forest.withValues(alpha: .2),
                    blurRadius: 24,
                    offset: const Offset(0, 12),
                  ),
                ],
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.change_history_rounded,
                    size: compact ? 23 : size * .28,
                    color: AppColors.primary,
                  ),
                  Text(
                    '1',
                    style: TextStyle(
                      fontSize: compact ? 16 : size * .22,
                      height: .9,
                      fontWeight: FontWeight.w900,
                      color: AppColors.forest,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    'PET',
                    style: TextStyle(
                      fontSize: compact ? 8 : 15,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.3,
                      color: AppColors.secondary,
                    ),
                  ),
                ],
              ),
            ),
          ),
          Positioned(
            right: size * .09,
            bottom: size * .15,
            child: _bubble(Icons.eco_outlined, compact ? 28 : 38),
          ),
        ],
      ),
    );
  }

  Widget _bubble(IconData icon, double iconSize) => Container(
    width: iconSize * 1.75,
    height: iconSize * 1.75,
    decoration: const BoxDecoration(
      color: Color(0xFFDDF5E8),
      shape: BoxShape.circle,
    ),
    child: Icon(icon, color: AppColors.primary, size: iconSize),
  );
}
