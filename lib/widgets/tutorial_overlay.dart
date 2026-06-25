import 'package:flutter/material.dart';
import '../services/tutorial_service.dart';

class TutorialOverlay extends StatefulWidget {
  final int step;
  final String text;
  final Alignment alignment;
  final Offset? pointerOffset; 
  final GlobalKey? targetKey;
  final VoidCallback? onNext;
  final bool isActionStep; // New property

  const TutorialOverlay({
    super.key,
    required this.step,
    required this.text,
    this.alignment = Alignment.center,
    this.pointerOffset,
    this.targetKey,
    this.onNext,
    this.isActionStep = false, // Default to false
  });

  @override
  State<TutorialOverlay> createState() => _TutorialOverlayState();
}

class _TutorialOverlayState extends State<TutorialOverlay> {
  Offset? _dynamicOffset;

  @override
  void initState() {
    super.initState();
    tutorialService.currentStep.addListener(_onStepChanged);
    _checkStep();
  }

  @override
  void dispose() {
    tutorialService.currentStep.removeListener(_onStepChanged);
    super.dispose();
  }

  void _onStepChanged() {
    if (mounted) {
      _checkStep();
    }
  }

  void _checkStep() {
    if (tutorialService.currentStep.value == widget.step) {
      if (widget.targetKey != null) {
        WidgetsBinding.instance.addPostFrameCallback((_) async {
          if (!mounted) return;
          final context = widget.targetKey!.currentContext;
          if (context != null) {
            // Scroll into view
            await Scrollable.ensureVisible(
              context,
              duration: const Duration(milliseconds: 600),
              alignment: 0.5,
              curve: Curves.easeInOut,
            );
            
            // Wait for layout to settle
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (!mounted) return;
              _updatePosition();
            });
          }
        });
      } else {
        setState(() => _dynamicOffset = null);
      }
    }
  }

  void _updatePosition() {
    final RenderBox? renderBox = widget.targetKey?.currentContext?.findRenderObject() as RenderBox?;
    if (renderBox != null) {
      final position = renderBox.localToGlobal(Offset.zero);
      final size = renderBox.size;
      setState(() {
        _dynamicOffset = position + Offset(size.width / 2, size.height / 2);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<int>(
      valueListenable: tutorialService.currentStep,
      builder: (context, currentStep, _) {
        if (currentStep != widget.step) return const SizedBox.shrink();

        final effectiveOffset = _dynamicOffset ?? widget.pointerOffset;

        return SizedBox.expand(
          child: Stack(
            children: [
              // Dark background with spotlight effect
              effectiveOffset != null 
                ? ColorFiltered(
                    colorFilter: ColorFilter.mode(
                      Colors.black.withOpacity(0.7),
                      BlendMode.srcOut,
                    ),
                    child: Stack(
                      children: [
                        Container(
                          decoration: const BoxDecoration(
                            color: Colors.white,
                            backgroundBlendMode: BlendMode.dstOut,
                          ),
                        ),
                        Positioned(
                          left: effectiveOffset.dx - 60,
                          top: effectiveOffset.dy - 60,
                          child: Container(
                            width: 120,
                            height: 120,
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(60),
                            ),
                          ),
                        ),
                      ],
                    ),
                  )
                : GestureDetector(
                    onTap: () {},
                    child: Container(
                      color: Colors.black.withOpacity(0.7),
                    ),
                  ),
              
              // Jumping Pointer Arrow
              if (effectiveOffset != null)
                _JumpingPointer(offset: effectiveOffset),

              // Instruction Box
              Align(
                alignment: widget.alignment,
                child: Container(
                  margin: const EdgeInsets.symmetric(horizontal: 30, vertical: 80),
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: [
                      BoxShadow(color: Colors.blueAccent.withOpacity(0.3), blurRadius: 25, spreadRadius: 5)
                    ],
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: Colors.blueAccent.withOpacity(0.1),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(Icons.tips_and_updates_rounded, size: 20, color: Colors.blueAccent),
                          ),
                          const SizedBox(width: 12),
                          Text(
                            _getStepLabel(),
                            style: const TextStyle(fontWeight: FontWeight.w800, color: Colors.blueAccent, letterSpacing: 1)
                          ),
                          const Spacer(),
                          IconButton(
                            onPressed: () => tutorialService.endTutorial(),
                            icon: const Icon(Icons.close_rounded, size: 22, color: Colors.grey),
                          ),
                        ],
                      ),
                      const Divider(height: 30),
                      Text(
                        widget.text,
                        style: const TextStyle(fontSize: 15, color: Colors.black87, height: 1.6, fontWeight: FontWeight.w500),
                        textAlign: TextAlign.center,
                      ),
                      if (!widget.isActionStep) ...[
                        const SizedBox(height: 25),
                        SizedBox(
                          width: double.infinity,
                          height: 50,
                          child: ElevatedButton(
                            onPressed: widget.onNext ?? () => tutorialService.nextStep(),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.blueAccent,
                              foregroundColor: Colors.white,
                              elevation: 0,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                            ),
                            child: const Text("CONTINUE", style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: 1)),
                          ),
                        ),
                      ] else ...[
                        const SizedBox(height: 15),
                        const Text(
                          "Perform the action above to continue",
                          style: TextStyle(fontSize: 11, color: Colors.blueAccent, fontStyle: FontStyle.italic, fontWeight: FontWeight.bold),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  String _getStepLabel() {
    if (tutorialService.currentType == TutorialType.onboarding) {
      return "STEP ${widget.step} OF 5";
    } else if (tutorialService.currentType == TutorialType.user) {
      return "STEP ${widget.step - 19} OF 5";
    } else {
      return "STEP ${widget.step - 29} OF 6";
    }
  }
}

class _JumpingPointer extends StatefulWidget {
  final Offset offset;
  const _JumpingPointer({required this.offset});

  @override
  State<_JumpingPointer> createState() => _JumpingPointerState();
}

class _JumpingPointerState extends State<_JumpingPointer> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(duration: const Duration(milliseconds: 600), vsync: this)..repeat(reverse: true);
    _animation = Tween<double>(begin: 0, end: 15).animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOut));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // If the widget is too high, show arrow pointing up from below? 
    // For now, stick to arrow pointing down from above.
    return Positioned(
      left: widget.offset.dx - 20,
      top: widget.offset.dy - 100, 
      child: AnimatedBuilder(
        animation: _animation,
        builder: (context, child) {
          return Transform.translate(
            offset: Offset(0, _animation.value),
            child: const Column(
              children: [
                Icon(Icons.keyboard_double_arrow_down_rounded, size: 40, color: Colors.white),
                SizedBox(height: 5),
              ],
            ),
          );
        },
      ),
    );
  }
}
