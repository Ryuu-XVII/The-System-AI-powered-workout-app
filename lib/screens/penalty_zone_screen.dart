import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../theme/system_theme.dart';
import '../services/system_service.dart';
import 'status_hud_screen.dart';

class PenaltyZoneScreen extends StatefulWidget {
  const PenaltyZoneScreen({super.key});

  @override
  State<PenaltyZoneScreen> createState() => _PenaltyZoneScreenState();
}

class _PenaltyZoneScreenState extends State<PenaltyZoneScreen> with SingleTickerProviderStateMixin {
  late final AnimationController _flashController;
  Timer? _survivalTimer;
  Duration _timeLeft = Duration.zero;
  bool _initialized = false;

  @override
  void initState() {
    super.initState();
    // Red flashing alarm animation controller
    _flashController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 1),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _flashController.dispose();
    _survivalTimer?.cancel();
    super.dispose();
  }

  void _startTimer(int minutes) {
    if (_initialized) return;
    _initialized = true;
    _timeLeft = Duration(minutes: minutes);

    _survivalTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) return;
      setState(() {
        if (_timeLeft.inSeconds > 0) {
          _timeLeft = _timeLeft - const Duration(seconds: 1);
        } else {
          // Timer ran out! Escaped successfully or failed?
          // In Solo Leveling, Jinwoo survived the 4 hours.
          // Since it's a workout punishment, once they complete or countdown finishes, they can log.
          _survivalTimer?.cancel();
        }
      });
    });
  }

  String _formatDuration(Duration d) {
    String minutes = d.inMinutes.toString().padLeft(2, '0');
    String seconds = (d.inSeconds % 60).toString().padLeft(2, '0');
    return "$minutes:$seconds";
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<SystemService>(
      builder: (context, system, child) {
        final player = system.player;
        if (player == null) return const Scaffold();

        final penalty = player.penaltyQuest;
        final String taskText = penalty['task'] ?? "Complete 50 Burpees and 100 Squats immediately.";
        final int timeLimit = penalty['timeLimitMinutes'] ?? 15;
        final int centipedes = penalty['centipedesCount'] ?? 4;

        _startTimer(timeLimit);

        // Block backward physical navigation: Player cannot leave Penalty Zone!
        return PopScope(
          canPop: false, // Disallow manual back navigation
          child: Scaffold(
            backgroundColor: Colors.black,
            body: Stack(
              children: [
                // Glowing blood-red flash overlay
                Positioned.fill(
                  child: RepaintBoundary(
                    child: AnimatedBuilder(
                      animation: _flashController,
                      builder: (context, child) {
                        return Opacity(
                          opacity: _flashController.value,
                          child: child,
                        );
                      },
                      child: Container(
                        decoration: const BoxDecoration(
                          gradient: RadialGradient(
                            center: Alignment.center,
                            radius: 1.2,
                            colors: [
                              Colors.black,
                              Color(0x26FF003C), // Pre-baked 15% opacity Crimson Glow
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                Positioned.fill(
                  child: Opacity(
                    opacity: 0.03,
                    child: Image.network(
                      'https://images.unsplash.com/photo-1618005182384-a83a8bd57fbe?w=800',
                      fit: BoxFit.cover,
                    ),
                  ),
                ),
                SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16.0),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        // Massive warning indicator
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.warning_amber_rounded, color: SystemTheme.dangerGlow, size: 40),
                            const SizedBox(width: 8),
                            Text("WARNING", style: SystemTheme.techStyle(fontSize: 28, color: SystemTheme.dangerGlow, glow: true, letterSpacing: 3)),
                            const SizedBox(width: 8),
                            const Icon(Icons.warning_amber_rounded, color: SystemTheme.dangerGlow, size: 40),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Text("PENALTY ZONE ACTIVATED", style: SystemTheme.techStyle(fontSize: 14, color: SystemTheme.dangerGlow, letterSpacing: 1.5)),
                        const SizedBox(height: 30),

                        // System alert prompt text
                        Container(
                          padding: const EdgeInsets.all(16.0),
                          decoration: SystemTheme.glassPanel(
                            borderColor: SystemTheme.dangerGlow,
                            bgColor: SystemTheme.dangerPanel,
                          ),
                          child: Column(
                            children: [
                              Text(
                                "PLAYER ADNAAN HAS FAILED TO COMPLETE THE DAILY PREPARATION QUEST IN TIME.",
                                textAlign: TextAlign.center,
                                style: SystemTheme.techStyle(fontSize: 10, color: SystemTheme.dangerGlow),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                "THE PLAYER HAS BEEN TELEPORTED TO THE DESERT PENALTY DUNGEON. SURVIVAL TIMEOUT TRIAL STARTED.",
                                textAlign: TextAlign.center,
                                style: SystemTheme.bodyStyle(fontSize: 11, color: SystemTheme.textDim),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 30),

                        // Dynamic AI Quest Task
                        Text("SURVIVAL GOAL:", style: SystemTheme.techStyle(fontSize: 11, color: Colors.white70)),
                        const SizedBox(height: 8),
                        Text(
                          taskText.toUpperCase(),
                          textAlign: TextAlign.center,
                          style: SystemTheme.techStyle(fontSize: 16, color: Colors.white, fontWeight: FontWeight.bold, letterSpacing: 1),
                        ),
                        const SizedBox(height: 30),

                        // Ticking Countdown
                        Text("TIME REMAINING FOR COMPLIANCE", style: SystemTheme.techStyle(fontSize: 10, color: SystemTheme.dangerGlow)),
                        const SizedBox(height: 4),
                        Text(
                          _formatDuration(_timeLeft),
                          style: SystemTheme.techStyle(fontSize: 48, color: SystemTheme.dangerGlow, glow: true, fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 20),

                        // Centipede Danger alert
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.bug_report, color: SystemTheme.goldGlow, size: 18),
                            const SizedBox(width: 6),
                            Text("GIANT SAND CENTIPEDES IN VICINITY: $centipedes", 
                              style: SystemTheme.techStyle(fontSize: 11, color: SystemTheme.goldGlow)),
                          ],
                        ),
                        const SizedBox(height: 40),

                        // Complete Action button
                        ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: SystemTheme.dangerGlow,
                            foregroundColor: Colors.black,
                            padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 16),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
                            elevation: 8,
                            shadowColor: SystemTheme.dangerGlow.withOpacity(0.5),
                          ),
                          onPressed: () async {
                            // Completed Penalty Workout
                            await system.completePenaltyZone();
                            if (context.mounted) {
                              Navigator.pushReplacement(context, MaterialPageRoute(builder: (c) => const StatusHudScreen()));
                            }
                          },
                          child: Text(
                            "SUBMIT SURVIVAL LOG",
                            style: SystemTheme.techStyle(fontSize: 13, color: Colors.black, fontWeight: FontWeight.bold),
                          ),
                        )
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
