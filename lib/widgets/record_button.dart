import 'dart:math';
import 'package:flutter/material.dart';

/// 自定义录音按钮
class RecordButton extends StatefulWidget {
  final bool isRecording;
  final bool isPaused;
  final VoidCallback onTap;
  final double size;

  const RecordButton({
    super.key,
    required this.isRecording,
    required this.isPaused,
    required this.onTap,
    this.size = 100,
  });

  @override
  State<RecordButton> createState() => _RecordButtonState();
}

class _RecordButtonState extends State<RecordButton>
    with SingleTickerProviderStateMixin {
  late AnimationController _pulseController;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    );
  }

  @override
  void didUpdateWidget(RecordButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isRecording && !widget.isPaused) {
      _pulseController.repeat();
    } else {
      _pulseController.stop();
    }
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final color = widget.isRecording
        ? (widget.isPaused ? Colors.orange : Colors.red)
        : Theme.of(context).colorScheme.primary;

    return GestureDetector(
      onTap: widget.onTap,
      child: AnimatedBuilder(
        animation: _pulseController,
        builder: (context, child) {
          return Stack(
            alignment: Alignment.center,
            children: [
              // 脉冲波纹
              if (widget.isRecording && !widget.isPaused) ...[
                _buildPulseRing(color, 0),
                _buildPulseRing(color, 0.3),
              ],
              // 主按钮
              Container(
                width: widget.size,
                height: widget.size,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: color,
                  boxShadow: [
                    BoxShadow(
                      color: color.withOpacity(0.3),
                      blurRadius: 20,
                      spreadRadius: 5,
                    ),
                  ],
                ),
                child: Icon(
                  widget.isRecording
                      ? (widget.isPaused ? Icons.play_arrow : Icons.stop)
                      : Icons.mic,
                  color: Colors.white,
                  size: widget.size * 0.4,
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildPulseRing(Color color, double delay) {
    final animValue = (_pulseController.value + delay) % 1.0;
    final scale = 1.0 + animValue * 0.5;
    final opacity = (1.0 - animValue) * 0.4;

    return Transform.scale(
      scale: scale,
      child: Container(
        width: widget.size,
        height: widget.size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(
            color: color.withOpacity(opacity),
            width: 2,
          ),
        ),
      ),
    );
  }
}
