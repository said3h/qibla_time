import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../l10n/l10n.dart';
import '../services/focus_service.dart';

const _kHoldToExitDuration = Duration(seconds: 2);
const _kRakahPlacementGuideSeenKey = 'focus_rakah_placement_guide_seen';
const _kRakahPlacementGuideAsset =
    'assets/images/prayer_positions/rakah_phone_placement.png';

class FocusModeScreen extends ConsumerStatefulWidget {
  const FocusModeScreen({super.key});

  @override
  ConsumerState<FocusModeScreen> createState() => _FocusModeScreenState();
}

class _FocusModeScreenState extends ConsumerState<FocusModeScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _exitController;
  late final FocusNotifier _focusNotifier;
  bool _isExiting = false;
  bool _allowExit = false;

  @override
  void initState() {
    super.initState();
    _focusNotifier = ref.read(focusProvider.notifier);

    _exitController = AnimationController(
      vsync: this,
      duration: _kHoldToExitDuration,
    )..addStatusListener((status) {
        if (status == AnimationStatus.completed) {
          _closeRakaha();
        }
      });

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      unawaited(_focusNotifier.activate());
      unawaited(_showPlacementGuideOnFirstOpen());
    });
  }

  @override
  void dispose() {
    _exitController.dispose();
    scheduleMicrotask(() {
      if (_focusNotifier.mounted) unawaited(_focusNotifier.deactivate());
    });
    super.dispose();
  }

  void _closeRakaha() {
    unawaited(_focusNotifier.deactivate());
    setState(() => _allowExit = true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_allowExit) {
        return;
      }
      Navigator.of(context).pop();
    });
  }

  void _onExitHoldStart() {
    setState(() => _isExiting = true);
    _exitController.forward(from: 0.0);
  }

  void _onExitHoldEnd() {
    if (_exitController.status != AnimationStatus.completed) {
      _exitController.reverse();
      setState(() => _isExiting = false);
    }
  }

  void _openPlacementGuideFromLongPress() {
    unawaited(HapticFeedback.mediumImpact());
    unawaited(_showPlacementGuide(markSeenOnUnderstood: false));
  }

  Future<void> _showPlacementGuideOnFirstOpen() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted || (prefs.getBool(_kRakahPlacementGuideSeenKey) ?? false)) {
      return;
    }
    await _showPlacementGuide(markSeenOnUnderstood: true);
  }

  Future<void> _showPlacementGuide({
    required bool markSeenOnUnderstood,
  }) async {
    if (!mounted) return;
    final l10n = context.l10n;

    final trySensor = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        final maxHeight = MediaQuery.sizeOf(sheetContext).height * 0.82;
        return SafeArea(
          child: Align(
            alignment: Alignment.bottomCenter,
            child: ConstrainedBox(
              constraints: BoxConstraints(maxHeight: maxHeight),
              child: Container(
                margin: const EdgeInsets.all(16),
                padding: const EdgeInsets.fromLTRB(18, 18, 18, 20),
                decoration: BoxDecoration(
                  color: const Color(0xFF0D1726),
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(
                    color: Colors.amber.withValues(alpha: 0.42),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.42),
                      blurRadius: 28,
                      offset: const Offset(0, 14),
                    ),
                  ],
                ),
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        l10n.focusModePlacementGuideTitle,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Colors.amber,
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.2,
                        ),
                      ),
                      const SizedBox(height: 16),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(18),
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.18),
                          ),
                          child: Image.asset(
                            _kRakahPlacementGuideAsset,
                            fit: BoxFit.contain,
                          ),
                        ),
                      ),
                      const SizedBox(height: 18),
                      Text(
                        l10n.focusModePlacementGuideBody,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.84),
                          fontSize: 15,
                          height: 1.45,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 20),
                      OutlinedButton.icon(
                        onPressed: () async {
                          if (markSeenOnUnderstood) {
                            final prefs = await SharedPreferences.getInstance();
                            await prefs.setBool(
                                _kRakahPlacementGuideSeenKey, true);
                          }
                          if (sheetContext.mounted) {
                            Navigator.of(sheetContext).pop(true);
                          }
                        },
                        icon: const Icon(Icons.sensors),
                        style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.amber),
                        label: Text(l10n.focusSensorCheckTitle),
                      ),
                      const SizedBox(height: 8),
                      FilledButton(
                        style: FilledButton.styleFrom(
                          backgroundColor: Colors.amber,
                          foregroundColor: Colors.black,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(999),
                          ),
                        ),
                        onPressed: () async {
                          if (markSeenOnUnderstood) {
                            final prefs = await SharedPreferences.getInstance();
                            await prefs.setBool(
                              _kRakahPlacementGuideSeenKey,
                              true,
                            );
                          }
                          if (sheetContext.mounted) {
                            Navigator.of(sheetContext).pop();
                          }
                        },
                        child: Text(
                          l10n.focusModePlacementGuideUnderstood,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
    if (trySensor == true && mounted) await _showSensorCheck();
  }

  Future<void> _showSensorCheck() async {
    final notifier = ref.read(focusProvider.notifier);
    if (!notifier.startSensorCheck()) return;
    try {
      await showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        backgroundColor: const Color(0xFF0D1726),
        builder: (_) => const FocusSensorCheckSheet(),
      );
    } finally {
      if (mounted) notifier.finishSensorCheck();
    }
  }

  @override
  Widget build(BuildContext context) {
    final focus = ref.watch(focusProvider);
    final l10n = context.l10n;

    return PopScope(
      canPop: _allowExit,
      child: Scaffold(
        backgroundColor: Colors.black,
        body: SafeArea(
          child: Column(
            children: [
              const Spacer(),
              if (focus.dndActive)
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.do_not_disturb_on,
                      color: Colors.white.withValues(alpha: 0.5),
                      size: 16,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      l10n.focusModeDndActive,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.5),
                        fontSize: 10,
                        letterSpacing: 1.2,
                      ),
                    ),
                  ],
                )
              else
                TextButton.icon(
                  onPressed: openAppSettings,
                  icon: const Icon(
                    Icons.notifications_off,
                    size: 14,
                    color: Colors.amber,
                  ),
                  label: Text(
                    l10n.focusModeOpenDndSettings,
                    style: const TextStyle(color: Colors.amber, fontSize: 12),
                  ),
                ),
              const Spacer(),
              Center(
                child: Column(
                  children: [
                    Text(
                      l10n.focusModeTitle,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.3),
                        fontSize: 24,
                        letterSpacing: 4,
                        fontWeight: FontWeight.w300,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Semantics(
                      button: true,
                      hint: l10n.focusModePlacementGuideHoldHint,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          TextButton.icon(
                            onPressed: null,
                            onLongPress: _openPlacementGuideFromLongPress,
                            icon: Icon(
                              Icons.phone_android_rounded,
                              color: Colors.amber.withValues(alpha: 0.88),
                              size: 16,
                            ),
                            label: Text(
                              l10n.focusModePlacementGuideLink,
                              style: TextStyle(
                                color: Colors.amber.withValues(alpha: 0.88),
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          Text(
                            l10n.focusModePlacementGuideHoldHint,
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.32),
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                              letterSpacing: 0.4,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      '${focus.rakahs}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 160,
                        fontWeight: FontWeight.bold,
                        height: 1.0,
                      ),
                    ),
                    if (focus.sujudCount > 0)
                      Text(
                        l10n.focusModeSujudCount,
                        style: TextStyle(
                          color: Colors.teal.withValues(alpha: 0.7),
                          fontSize: 20,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    if (!focus.dndActive) ...[
                      const SizedBox(height: 16),
                      Text(
                        l10n.focusModeDndHint,
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.22),
                          fontSize: 10,
                          letterSpacing: 1.4,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ],
                ),
              ),
              const Spacer(),
              Padding(
                padding: const EdgeInsets.only(bottom: 60),
                child: GestureDetector(
                  onLongPressStart: (_) => _onExitHoldStart(),
                  onLongPressEnd: (_) => _onExitHoldEnd(),
                  onLongPressCancel: _onExitHoldEnd,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      AnimatedBuilder(
                        animation: _exitController,
                        builder: (context, _) {
                          return SizedBox(
                            width: 92,
                            height: 92,
                            child: Stack(
                              alignment: Alignment.center,
                              children: [
                                CustomPaint(
                                  size: const Size.square(92),
                                  painter: _HoldRingPainter(
                                    progress: _exitController.value,
                                    isActive: _isExiting,
                                  ),
                                ),
                                Container(
                                  width: 68,
                                  height: 68,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: Colors.white.withValues(
                                      alpha: _isExiting ? 0.08 : 0.05,
                                    ),
                                    border: Border.all(
                                      color: Colors.white.withValues(
                                        alpha: _isExiting ? 0.22 : 0.12,
                                      ),
                                    ),
                                  ),
                                  child: Icon(
                                    Icons.power_settings_new,
                                    color: Colors.white.withValues(
                                      alpha: _isExiting ? 0.96 : 0.52,
                                    ),
                                    size: 30,
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                      const SizedBox(height: 16),
                      Text(
                        _isExiting
                            ? l10n.focusModeReleaseToCancel
                            : l10n.focusModeHoldToExit,
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.4),
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class FocusSensorCheckSheet extends ConsumerWidget {
  const FocusSensorCheckSheet({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final focus = ref.watch(focusProvider);
    final check = focus.sensorCheck;
    final l10n = context.l10n;
    final isDone =
        focus.sensorAvailable && check.phase == FocusSensorCheckPhase.complete;

    final String instructions;
    if (!focus.sensorAvailable) {
      instructions = l10n.focusSensorCheckUnavailable;
    } else {
      instructions = switch (check.phase) {
        FocusSensorCheckPhase.waitingForClear => l10n.focusSensorCheckClear,
        FocusSensorCheckPhase.ready => l10n.focusSensorCheckCover,
        FocusSensorCheckPhase.detected => l10n.focusSensorCheckUncover,
        FocusSensorCheckPhase.complete => l10n.focusSensorCheckDone,
      };
    }

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Icon(
              isDone ? Icons.check_circle_outline : Icons.sensors,
              size: 38,
              color: isDone ? Colors.tealAccent : Colors.amber,
            ),
            const SizedBox(height: 12),
            Text(
              l10n.focusSensorCheckTitle,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.amber,
                fontSize: 22,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 10),
            Semantics(
              liveRegion: true,
              child: Text(
                instructions,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white, fontSize: 16),
              ),
            ),
            const SizedBox(height: 12),
            if (focus.sensorAvailable)
              Text(
                '${check.cycles} / 2',
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.amber, fontSize: 26),
              ),
            const SizedBox(height: 10),
            Text(
              l10n.focusSensorCheckNote,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white70),
            ),
            const SizedBox(height: 22),
            FilledButton(
              key: const ValueKey('focus-sensor-check-close'),
              onPressed: () => Navigator.of(context).pop(),
              style: FilledButton.styleFrom(
                backgroundColor: Colors.amber,
                foregroundColor: Colors.black,
              ),
              child: Text(l10n.focusSensorCheckClose),
            ),
          ],
        ),
      ),
    );
  }
}

class _HoldRingPainter extends CustomPainter {
  const _HoldRingPainter({
    required this.progress,
    required this.isActive,
  });

  final double progress;
  final bool isActive;

  @override
  void paint(Canvas canvas, Size size) {
    final strokeWidth = isActive ? 4.0 : 3.0;
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width - strokeWidth) / 2;
    final rect = Rect.fromCircle(center: center, radius: radius);

    final trackPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.10)
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    final progressPaint = Paint()
      ..color = Color.lerp(
        Colors.white.withValues(alpha: 0.45),
        Colors.white,
        progress,
      )!
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    canvas.drawArc(rect, -math.pi / 2, math.pi * 2, false, trackPaint);
    if (progress > 0) {
      canvas.drawArc(
        rect,
        -math.pi / 2,
        math.pi * 2 * progress,
        false,
        progressPaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _HoldRingPainter oldDelegate) {
    return oldDelegate.progress != progress || oldDelegate.isActive != isActive;
  }
}
