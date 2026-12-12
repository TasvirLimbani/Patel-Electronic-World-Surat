import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../core/theme/app_colors.dart';

/// A grey placeholder block with a shimmer sweep.
class SkeletonBox extends StatelessWidget {
  const SkeletonBox({super.key, this.width, this.height = 14, this.radius = 8});

  final double? width;
  final double height;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: const Color(0xFFECEEF5),
        borderRadius: BorderRadius.circular(radius),
      ),
    )
        .animate(onPlay: (c) => c.repeat())
        .shimmer(duration: 1200.ms, color: Colors.white.withValues(alpha: 0.7));
  }
}

/// Card-shaped skeleton used for list loading states.
class SkeletonCard extends StatelessWidget {
  const SkeletonCard({super.key, this.height = 92});

  final double height;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border.withValues(alpha: 0.7)),
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            SkeletonBox(width: 80),
            Spacer(),
            SkeletonBox(width: 60),
          ]),
          SizedBox(height: 10),
          SkeletonBox(width: 180),
          SizedBox(height: 8),
          SkeletonBox(width: 130, height: 12),
        ],
      ),
    );
  }
}

class SkeletonList extends StatelessWidget {
  const SkeletonList({
    super.key,
    this.count = 6,
    this.padding = const EdgeInsets.all(16),
    this.item = const SkeletonCard(),
  });

  /// Job cards, same shape as `JobCard`.
  const SkeletonList.jobs({super.key, this.count = 6, this.padding = const EdgeInsets.fromLTRB(16, 12, 16, 16)})
      : item = const JobCardSkeleton();

  /// Customer cards, same shape as `CustomerCard`.
  const SkeletonList.customers({super.key, this.count = 7, this.padding = const EdgeInsets.fromLTRB(16, 12, 16, 16)})
      : item = const CustomerCardSkeleton();

  final int count;
  final EdgeInsetsGeometry padding;
  final Widget item;

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      padding: padding,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: count,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (_, _) => item,
    );
  }
}

BoxDecoration _cardDecoration() => BoxDecoration(
      color: AppColors.white,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: AppColors.border.withValues(alpha: 0.7)),
      boxShadow: AppColors.softShadow,
    );

/// White card shell used by the shaped skeletons.
class SkeletonPanel extends StatelessWidget {
  const SkeletonPanel({super.key, required this.child, this.padding = const EdgeInsets.all(16)});

  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) =>
      Container(padding: padding, decoration: _cardDecoration(), child: child);
}

/// Placeholder with the exact layout of `JobCard`.
class JobCardSkeleton extends StatelessWidget {
  const JobCardSkeleton({super.key, this.dense = false});

  final bool dense;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: _cardDecoration(),
      clipBehavior: Clip.antiAlias,
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(width: 4, color: const Color(0xFFE2E5EE)),
            Expanded(
              child: Padding(
                padding: EdgeInsets.fromLTRB(14, dense ? 10 : 13, 14, dense ? 10 : 13),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(children: [
                      SkeletonBox(width: 74, height: 13),
                      Spacer(),
                      SkeletonBox(width: 96, height: 11),
                    ]),
                    const SizedBox(height: 7),
                    const SkeletonBox(width: 150, height: 14),
                    const SizedBox(height: 6),
                    const SkeletonBox(width: 190, height: 11),
                    SizedBox(height: dense ? 8 : 10),
                    const Row(children: [
                      SkeletonBox(width: 64, height: 15),
                      Spacer(),
                      SkeletonBox(width: 66, height: 22, radius: 11),
                    ]),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Placeholder with the layout of `CustomerCard`.
class CustomerCardSkeleton extends StatelessWidget {
  const CustomerCardSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return const SkeletonPanel(
      padding: EdgeInsets.fromLTRB(14, 12, 12, 12),
      child: Row(
        children: [
          SkeletonBox(width: 44, height: 44, radius: 22),
          SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SkeletonBox(width: 140, height: 14),
                SizedBox(height: 6),
                SkeletonBox(width: 100, height: 11),
              ],
            ),
          ),
          SkeletonBox(width: 32, height: 32, radius: 16),
          SizedBox(width: 8),
          SkeletonBox(width: 32, height: 32, radius: 16),
        ],
      ),
    );
  }
}

/// Placeholder with the layout of the Job Details screen.
class JobDetailsSkeleton extends StatelessWidget {
  const JobDetailsSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    Widget row(double label, double value) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 11),
          child: Row(children: [
            SkeletonBox(width: label, height: 12),
            const Spacer(),
            SkeletonBox(width: value, height: 13),
          ]),
        );
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      physics: const NeverScrollableScrollPhysics(),
      children: [
        SkeletonPanel(
          padding: const EdgeInsets.fromLTRB(18, 16, 18, 10),
          child: Column(children: [
            const Row(children: [
              SkeletonBox(width: 110, height: 22),
              Spacer(),
              SkeletonBox(width: 70, height: 24, radius: 12),
            ]),
            const SizedBox(height: 8),
            const Divider(),
            row(64, 90),
            row(84, 120),
            row(48, 110),
            row(64, 50),
            row(54, 70),
            row(46, 72),
            row(84, 70),
            row(80, 140),
          ]),
        ),
        const SizedBox(height: 14),
        const SkeletonPanel(
          child: Row(children: [
            Expanded(child: SkeletonBox(height: 42, radius: 12)),
            SizedBox(width: 12),
            Expanded(child: SkeletonBox(height: 42, radius: 12)),
          ]),
        ),
        const SizedBox(height: 14),
        const SkeletonPanel(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            SkeletonBox(width: 56, height: 15),
            SizedBox(height: 12),
            SkeletonBox(height: 200, radius: 14),
          ]),
        ),
      ],
    );
  }
}

/// Placeholder with the layout of the Customer Details screen.
class CustomerDetailsSkeleton extends StatelessWidget {
  const CustomerDetailsSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    Widget stat() => const Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            SkeletonBox(width: 50, height: 11),
            SizedBox(height: 6),
            SkeletonBox(width: 70, height: 16),
          ]),
        );
    Widget summary(double title) => SkeletonPanel(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [SkeletonBox(width: title, height: 15), const Spacer()]),
            const SizedBox(height: 16),
            Row(children: [stat(), stat(), stat()]),
          ]),
        );
    return ListView(
      padding: const EdgeInsets.all(16),
      physics: const NeverScrollableScrollPhysics(),
      children: [
        const SkeletonPanel(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              SkeletonBox(width: 54, height: 54, radius: 27),
              SizedBox(width: 14),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  SkeletonBox(width: 150, height: 18),
                  SizedBox(height: 6),
                  SkeletonBox(width: 100, height: 12),
                ]),
              ),
            ]),
            SizedBox(height: 14),
            SkeletonBox(width: 200, height: 12),
            SizedBox(height: 10),
            SkeletonBox(width: 120, height: 12),
            SizedBox(height: 16),
            Row(children: [
              Expanded(child: SkeletonBox(height: 42, radius: 12)),
              SizedBox(width: 12),
              Expanded(child: SkeletonBox(height: 42, radius: 12)),
            ]),
          ]),
        ),
        const SizedBox(height: 14),
        summary(120),
        const SizedBox(height: 14),
        summary(100),
        const SizedBox(height: 14),
        const SkeletonPanel(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            SkeletonBox(width: 110, height: 15),
            SizedBox(height: 14),
            SkeletonBox(height: 44, radius: 10),
            SizedBox(height: 10),
            SkeletonBox(height: 44, radius: 10),
            SizedBox(height: 10),
            SkeletonBox(height: 44, radius: 10),
          ]),
        ),
      ],
    );
  }
}

/// Thin progress bar that always takes the same space, so showing or hiding
/// it never shifts (and re-animates) the content below.
class RefreshBar extends StatelessWidget {
  const RefreshBar({super.key, required this.active});

  final bool active;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 2,
      child: AnimatedOpacity(
        opacity: active ? 1 : 0,
        duration: const Duration(milliseconds: 200),
        child: active ? const LinearProgressIndicator(minHeight: 2) : const SizedBox.expand(),
      ),
    );
  }
}
