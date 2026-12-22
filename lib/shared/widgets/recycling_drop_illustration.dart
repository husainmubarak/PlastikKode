import 'package:flutter/material.dart';

import '../../app/app_config.dart';

class RecyclingDropIllustration extends StatefulWidget {
  const RecyclingDropIllustration({
    super.key,
    this.width = 280,
    this.height = 280,
  });

  final double width;
  final double height;

  @override
  State<RecyclingDropIllustration> createState() =>
      _RecyclingDropIllustrationState();
}

class _RecyclingDropIllustrationState extends State<RecyclingDropIllustration>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SizedBox(
    width: widget.width,
    height: widget.height,
    child: FittedBox(
      fit: BoxFit.contain,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          final progress = _controller.value;
          final handLowering = Curves.easeInOut.transform(
            (progress / .46).clamp(0.0, 1.0).toDouble(),
          );
          final handRetracting = Curves.easeInOut.transform(
            ((progress - .46) / .34).clamp(0.0, 1.0).toDouble(),
          );
          final handTop = -5 + 18 * handLowering - 18 * handRetracting;
          final bottleDropProgress = Curves.easeIn.transform(
            ((progress - .46) / .27).clamp(0.0, 1.0).toDouble(),
          );
          final bottleTop = progress < .46
              ? handTop + 25
              : 38 + 18 * bottleDropProgress;
          final handOpacity = (1 - ((progress - .74) / .12))
              .clamp(0.0, 1.0)
              .toDouble();
          final bottleOpacity = (1 - ((progress - .58) / .19))
              .clamp(0.0, 1.0)
              .toDouble();

          return SizedBox(
            width: 96,
            height: 104,
            child: Stack(
              alignment: Alignment.center,
              clipBehavior: Clip.none,
              children: [
                Container(
                  width: 88,
                  height: 88,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white.withValues(alpha: .1),
                  ),
                ),
                Positioned(
                  top: 10,
                  right: 7,
                  child: Icon(
                    Icons.auto_awesome_rounded,
                    color: Colors.white.withValues(alpha: .8),
                    size: 15,
                  ),
                ),
                Positioned(
                  top: handTop,
                  left: 31,
                  child: Opacity(
                    opacity: handOpacity,
                    child: const _RecyclingHand(
                      key: ValueKey('recycling-drop-hand'),
                    ),
                  ),
                ),
                Positioned(
                  top: bottleTop,
                  left: 38,
                  child: Opacity(
                    opacity: bottleOpacity,
                    child: Transform.rotate(
                      angle: -.35 + .5 * bottleDropProgress,
                      child: const _PlasticBottle(
                        key: ValueKey('recycling-drop-bottle'),
                      ),
                    ),
                  ),
                ),
                Positioned(
                  left: 24,
                  bottom: 8,
                  child: Container(
                    width: 48,
                    height: 42,
                    decoration: BoxDecoration(
                      color: const Color(0xFFDDF5E8),
                      borderRadius: const BorderRadius.vertical(
                        bottom: Radius.circular(12),
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.forest.withValues(alpha: .18),
                          blurRadius: 8,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: const Icon(
                      Icons.recycling_rounded,
                      color: AppColors.primary,
                      size: 27,
                    ),
                  ),
                ),
                Positioned(
                  left: 18,
                  bottom: 47,
                  child: Container(
                    width: 60,
                    height: 8,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(5),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.forest.withValues(alpha: .18),
                          blurRadius: 5,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                  ),
                ),
                Positioned(
                  left: 36,
                  bottom: 55,
                  child: Container(
                    width: 24,
                    height: 5,
                    decoration: BoxDecoration(
                      color: const Color(0xFFDDF5E8),
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
                Positioned(
                  right: 1,
                  bottom: 1,
                  child: Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: const Color(0xFFDDF5E8),
                        width: 2,
                      ),
                    ),
                    child: const Icon(
                      Icons.center_focus_strong_rounded,
                      color: AppColors.primary,
                      size: 19,
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    ),
  );
}

class _RecyclingHand extends StatelessWidget {
  const _RecyclingHand({super.key});

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 34,
    height: 38,
    child: Stack(
      children: [
        Positioned(
          top: 0,
          left: 11,
          child: Container(
            width: 12,
            height: 17,
            decoration: const BoxDecoration(
              color: Color(0xFFBDEBD2),
              borderRadius: BorderRadius.vertical(top: Radius.circular(5)),
            ),
          ),
        ),
        Positioned(
          top: 7,
          left: 1,
          child: Transform.rotate(
            angle: 3.1416,
            child: const Icon(
              Icons.back_hand_rounded,
              color: Color(0xFFF0B28B),
              size: 32,
            ),
          ),
        ),
      ],
    ),
  );
}

class _PlasticBottle extends StatelessWidget {
  const _PlasticBottle({super.key});

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 20,
    height: 26,
    child: Stack(
      alignment: Alignment.topCenter,
      children: [
        Positioned(
          top: 0,
          child: Container(
            width: 8,
            height: 5,
            decoration: BoxDecoration(
              color: const Color(0xFFFFD166),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
        ),
        Positioned(
          top: 4,
          child: Container(
            width: 17,
            height: 21,
            decoration: BoxDecoration(
              color: const Color(0xFFE6F5FF),
              border: Border.all(color: Colors.white, width: 1.5),
              borderRadius: BorderRadius.circular(6),
              boxShadow: [
                BoxShadow(
                  color: AppColors.forest.withValues(alpha: .2),
                  blurRadius: 4,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: const Icon(
              Icons.water_drop_rounded,
              color: AppColors.primary,
              size: 11,
            ),
          ),
        ),
      ],
    ),
  );
}
