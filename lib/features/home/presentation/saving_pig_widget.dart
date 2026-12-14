
import 'package:flutter/material.dart';

class SavingPigWidget extends StatefulWidget {
  const SavingPigWidget({
    super.key,
    required this.amount,
    required this.money,
  });

  final double amount;
  final String Function(double) money;

  @override
  State<SavingPigWidget> createState() =>
      _SavingPigWidgetState();
}

class _SavingPigWidgetState extends State<SavingPigWidget>
    with SingleTickerProviderStateMixin {

  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );
  }

  @override
  void didUpdateWidget(covariant SavingPigWidget oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (widget.amount > oldWidget.amount) {
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Text(
              'Your Saving Pig',
              style: Theme.of(context).textTheme.titleLarge,
            ),

            const SizedBox(height: 12),

            SizedBox(
              width: 240,
              height: 260,
              child: AnimatedBuilder(
                animation: _controller,
                builder: (context, child) {
                  final t = _controller.value;

                  final fall = (t / 0.65)
                      .clamp(0.0, 1.0)
                      .toDouble();

                  final bounce = t > 0.65
                      ? 1.0 + 0.10 *
                          (1 - (t - 0.65) / 0.35)
                      : 1.0;

                  return Stack(
                    alignment: Alignment.bottomCenter,
                    children: [
                      Transform.scale(
                        scale: bounce,
                        child: Image.asset(
                          'assets/images/piggy_bank.png',
                          width: 240,
                        ),
                      ),

                      if (_controller.isAnimating && t < 0.65)
                        Positioned(
                          left: 83,
                          top: 60 * Curves.easeIn.transform(fall),
                          child: Opacity(
                            opacity: fall > 0.8
                                ? ((1 - fall) / 0.2)
                                    .clamp(0.0, 1.0)
                                    .toDouble()
                                : 1.0,
                            child: Image.asset(
                              'assets/images/coin.png',
                              width: 40,
                            ),
                          ),
                        ),
                    ],
                  );
                },
              ),
            ),

            Text(
              widget.money(widget.amount),
              style: const TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.bold,
              ),
            ),

            const Text('Potential savings this month'),

            const SizedBox(height: 16),

            // Temporary button for testing the animation.
            OutlinedButton(
              onPressed: () => _controller.forward(from: 0),
              child: const Text('Test animation'),
            ),
          ],
        ),
      ),
    );
  }
}
