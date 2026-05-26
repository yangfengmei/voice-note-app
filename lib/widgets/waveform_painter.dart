import 'dart:math';
import 'package:flutter/material.dart';

/// 音量波形动画组件
class WaveformWidget extends StatefulWidget {
  final double amplitude; // 0.0 ~ 1.0
  final Color color;
  final double height;
  final int barCount;

  const WaveformWidget({
    super.key,
    required this.amplitude,
    required this.color,
    this.height = 50,
    this.barCount = 30,
  });

  @override
  State<WaveformWidget> createState() => _WaveformWidgetState();
}

class _WaveformWidgetState extends State<WaveformWidget>
    with SingleTickerProviderStateMixin {
  late AnimationController _animController;
  final List<double> _barHeights = [];

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 100),
    )..repeat();
    _barHeights.addAll(List.generate(widget.barCount, (_) => 0.1));
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _animController,
      builder: (context, _) {
        // 更新波形条高度
        for (int i = 0; i < _barHeights.length; i++) {
          final target = _getTargetHeight(i);
          // 平滑过渡
          _barHeights[i] = _barHeights[i] * 0.7 + target * 0.3;
        }

        return SizedBox(
          height: widget.height,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: _barHeights.map((h) {
              return Container(
                width: 3,
                height: widget.height * h,
                margin: const EdgeInsets.symmetric(horizontal: 1.5),
                decoration: BoxDecoration(
                  color: widget.color.withOpacity(0.6 + h * 0.4),
                  borderRadius: BorderRadius.circular(2),
                ),
              );
            }).toList(),
          ),
        );
      },
    );
  }

  double _getTargetHeight(int index) {
    final amp = widget.amplitude;
    // 中间高两边低的分布
    final center = widget.barCount / 2;
    final dist = (index - center).abs() / center;
    final baseHeight = 0.1 + amp * 0.9 * (1 - dist * 0.5);
    // 添加随机波动
    final noise = (Random().nextDouble() - 0.5) * amp * 0.3;
    return (baseHeight + noise).clamp(0.05, 1.0);
  }
}
