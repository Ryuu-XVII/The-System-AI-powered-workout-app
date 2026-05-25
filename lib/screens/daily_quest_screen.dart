import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import '../theme/system_theme.dart';
import '../services/system_service.dart';
import '../services/gemini_service.dart';
import '../services/notification_service.dart';
import 'status_hud_screen.dart';
import 'inventory_screen.dart';
import 'shop_screen.dart';
import 'penalty_zone_screen.dart';

class DailyQuestScreen extends StatefulWidget {
  const DailyQuestScreen({super.key});

  @override
  State<DailyQuestScreen> createState() => _DailyQuestScreenState();
}

class _DailyQuestScreenState extends State<DailyQuestScreen> {
  final GeminiService _gemini = GeminiService();
  Timer? _countdownTimer;
  Duration _timeLeft = Duration.zero;
  bool _generating = false;

  // Custom how-to instruction guide that acts as a bulletproof AI/expert fallback
  String _getExerciseInstruction(Map<String, dynamic> ex) {
    if (ex.containsKey('description') && ex['description'] != null && ex['description'].toString().trim().isNotEmpty) {
      return ex['description'].toString();
    }
    
    final String name = ex['name'].toString().toLowerCase();
    
    if (name.contains('static stretching') || name.contains('deep stretch') || name.contains('full body stretch') || name.contains('stretching')) {
      return "💡 Instruction: Breathe deeply and slowly. Extend into the stretch until you feel light tension, hold for 30-60 seconds, and avoid bouncing to protect muscle fibers.";
    }
    if (name.contains('mobility flow') || name.contains('joint') || name.contains('mobility')) {
      return "💡 Instruction: Perform slow, circular controlled movements for neck, shoulders, hips, and ankles. Spend 1-2 minutes per joint to lubricate cartilage and improve motion.";
    }
    if (name.contains('foam rolling') || name.contains('myofascial') || name.contains('roller') || name.contains('release')) {
      return "💡 Instruction: Support your weight and slowly roll over the target muscle (glutes, back, quads). Pause and hold static pressure on tight trigger points for 20-30s.";
    }
    if (name.contains('walk') || name.contains('cardio') || name.contains('aerobic')) {
      return "💡 Instruction: Walk at a brisk, upright active recovery pace. Swing arms naturally to flush lactic acid, improve circulation, and speed up muscle fiber repair.";
    }
    if (name.contains('push-up') || name.contains('pushup')) {
      return "💡 Instruction: Place hands shoulder-width apart. Keep body straight. Lower until chest is one inch from the floor, tucking elbows at 45 degrees, then press up forcefully.";
    }
    if (name.contains('squat')) {
      return "💡 Instruction: Keep chest up, hips back, and squat until thighs are parallel to the floor. Drive up through your heels to return to standing position.";
    }
    if (name.contains('leg raise') || name.contains('legraise')) {
      return "💡 Instruction: Lie flat, lower back pinned to the floor. Keep legs straight and lift to 90 degrees. Lower slowly without letting feet touch the ground.";
    }
    if (name.contains('plank')) {
      return "💡 Instruction: Rest on forearms and toes. Keep your neck neutral, engage your core, squeeze your glutes, and hold a perfectly straight rigid body alignment.";
    }
    if (name.contains('burpee')) {
      return "💡 Instruction: Drop into a squat, jump back to a plank, do a push-up, jump back forward, and leap explosively into the air while reaching upward.";
    }
    if (name.contains('dip')) {
      return "💡 Instruction: Support body on parallel bars or bench edge. Bend elbows to 90 degrees, keeping shoulders back and down. Push back up forcefully, squeezing triceps.";
    }
    if (name.contains('lunge')) {
      return "💡 Instruction: Step forward, lowering hips until front knee is bent at 90 degrees and back knee is just off floor. Push off front heel to standing.";
    }
    
    return "💡 Instruction: Maintain slow, controlled repetitions. Focus on perfect alignment, core tension, and breathing through the full range of motion.";
  }

  @override
  void initState() {
    super.initState();
    _startCountdown();
    // Request platform/browser notification permission
    NotificationService().requestPermissions();
    // Trigger loading/generating daily split if empty
    WidgetsBinding.instance.addPostFrameCallback((_) => _checkAndSyncWorkout());
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    super.dispose();
  }

  // A countdown ticking down to 24:00 (midnight)
  void _startCountdown() {
    _updateTimeLeft();
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) return;
      setState(() {
        _updateTimeLeft();
      });

      // If midnight strikes and daily quest is not completed, trigger penalty!
      final system = Provider.of<SystemService>(context, listen: false);
      final player = system.player;
      if (player != null && !player.penaltyActive && _timeLeft == Duration.zero) {
        final exercises = player.dailyWorkoutExercises;
        final bool isCompleted = exercises['completed'] ?? false;
        
        if (!isCompleted) {
          _triggerPenaltyQuest(system, player.level);
        }
      }
    });
  }

  void _updateTimeLeft() {
    final now = DateTime.now();
    final midnight = DateTime(now.year, now.month, now.day, 23, 59, 59);
    _timeLeft = midnight.difference(now);
    if (_timeLeft.isNegative) _timeLeft = Duration.zero;
  }

  String _formatDuration(Duration d) {
    String hours = d.inHours.toString().padLeft(2, '0');
    String minutes = (d.inMinutes % 60).toString().padLeft(2, '0');
    String seconds = (d.inSeconds % 60).toString().padLeft(2, '0');
    return "$hours:$minutes:$seconds";
  }

  // Check if player already has a workout splits for today. If not, generate via Gemini!
  Future<void> _checkAndSyncWorkout({bool force = false}) async {
    final system = Provider.of<SystemService>(context, listen: false);
    final player = system.player;
    if (player == null) return;

    final String todayStr = DateFormat('yyyy-MM-dd').format(DateTime.now());
    final bool hasWorkout = player.dailyWorkoutExercises.isNotEmpty && player.lastCheckedDate == todayStr;

    if (!hasWorkout || force) {
      setState(() {
        _generating = true;
      });

      final String dayName = DateFormat('EEEE').format(DateTime.now());
      
      // Request Gemini to generate proven exercises split
      final Map<String, dynamic> workoutData = await _gemini.generateDailyQuestOrWorkout(
        playerLevel: player.level,
        dayOfWeek: dayName,
      );

      await system.syncDailyWorkout(workoutData, todayStr);
      
      setState(() {
        _generating = false;
      });
    }
  }

  // Triggering centipedes desert punishment via Gemini
  Future<void> _triggerPenaltyQuest(SystemService system, int level) async {
    final penaltyData = await _gemini.generateAIWarningPenalty(playerLevel: level);
    await system.triggerPenaltyZone(penaltyData);
    
    if (mounted) {
      Navigator.pushReplacement(context, MaterialPageRoute(builder: (c) => const PenaltyZoneScreen()));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<SystemService>(
      builder: (context, system, child) {
        final player = system.player;
        if (player == null) return const Scaffold(body: SizedBox());

        // Redirect to Penalty Zone if active
        if (player.penaltyActive) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            Navigator.pushReplacement(context, MaterialPageRoute(builder: (c) => const PenaltyZoneScreen()));
          });
        }

        final quest = player.dailyWorkoutExercises;
        final bool hasQuest = quest.isNotEmpty;
        final bool isWorkoutDay = quest['isWorkoutDay'] ?? true;
        final String splitFocus = quest['splitFocus'] ?? "Conditioning Split";
        final List<dynamic> exercises = quest['exercises'] ?? [];
        final bool completed = quest['completed'] ?? false;
        
        final sideQuest = quest['sideQuest'] != null ? Map<String, dynamic>.from(quest['sideQuest']) : null;
        final bool hasSideQuest = sideQuest != null;

        return Scaffold(
          backgroundColor: SystemTheme.primaryDark,
          appBar: AppBar(
            backgroundColor: Colors.transparent,
            elevation: 0,
            title: Text("QUEST LOG", style: SystemTheme.techStyle(fontSize: 18, glow: true, letterSpacing: 2)),
            centerTitle: true,
            leading: IconButton(
              icon: const Icon(Icons.arrow_back, color: SystemTheme.primaryGlow),
              onPressed: () => Navigator.pop(context),
            ),
            actions: [
              IconButton(
                icon: const Icon(Icons.refresh, color: SystemTheme.primaryGlow),
                tooltip: "RE-GENERATE AI QUEST SPLIT",
                onPressed: () => _checkAndSyncWorkout(force: true),
              ),
            ],
          ),
          body: _generating
              ? const Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      SpinKitDoubleBounce(color: SystemTheme.primaryGlow, size: 50),
                      SizedBox(height: 20),
                      Text("THE SYSTEM IS CALCULATING ACTIVE EXERCISE SPLITS...", 
                        style: TextStyle(color: SystemTheme.primaryGlow, fontFamily: 'Orbitron', fontSize: 11)),
                    ],
                  ),
                )
              : SingleChildScrollView(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Ticking countdown clock
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: SystemTheme.glassPanel(
                          borderColor: completed ? SystemTheme.successGlow.withOpacity(0.3) : SystemTheme.dangerGlow.withOpacity(0.2),
                          bgColor: completed ? SystemTheme.panelBg : SystemTheme.dangerPanel.withOpacity(0.2),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(completed ? "QUEST COMPLETED" : "TIME REMAINING", 
                                  style: SystemTheme.techStyle(fontSize: 10, color: completed ? SystemTheme.successGlow : SystemTheme.dangerGlow)),
                                const SizedBox(height: 4),
                                Text(
                                  completed ? "STATUS: RECOVERED" : _formatDuration(_timeLeft),
                                  style: SystemTheme.techStyle(fontSize: 22, color: completed ? SystemTheme.successGlow : SystemTheme.dangerGlow, glow: true),
                                ),
                              ],
                            ),
                            Icon(
                              completed ? Icons.check_circle : Icons.timer, 
                              color: completed ? SystemTheme.successGlow : SystemTheme.dangerGlow, 
                              size: 32
                            )
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),
                      
                      // Daily Split Details
                      Text(isWorkoutDay ? "DAILY CONDITIONING QUEST" : "DAILY RECOVERY QUEST", 
                        style: SystemTheme.techStyle(fontSize: 12, color: SystemTheme.primaryGlow)),
                      const SizedBox(height: 6),
                      Text(splitFocus.toUpperCase(), 
                        style: SystemTheme.techStyle(fontSize: 16, fontWeight: FontWeight.bold, letterSpacing: 1)),
                      const Divider(color: Colors.white12, height: 20),

                      // Exercises Checklist
                      if (hasQuest)
                        ListView.builder(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: exercises.length,
                          itemBuilder: (context, idx) {
                            final ex = exercises[idx];
                            final bool exCompleted = ex['completed'] ?? false;

                            return Container(
                              margin: const EdgeInsets.symmetric(vertical: 6),
                              decoration: SystemTheme.glassPanel(
                                borderColor: exCompleted ? SystemTheme.successGlow.withOpacity(0.2) : Colors.white12,
                              ),
                              child: ListTile(
                                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                                leading: Checkbox(
                                  activeColor: SystemTheme.successGlow,
                                  checkColor: Colors.black,
                                  value: exCompleted,
                                  onChanged: (_) => system.toggleExerciseCompletion(idx),
                                ),
                                title: Text(ex['name'], 
                                  style: SystemTheme.techStyle(fontSize: 14, color: exCompleted ? SystemTheme.successGlow : Colors.white)),
                                subtitle: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const SizedBox(height: 4),
                                    Text(ex['target'], 
                                      style: SystemTheme.bodyStyle(fontSize: 12, color: Colors.white70)),
                                    const SizedBox(height: 6),
                                    Text(
                                      _getExerciseInstruction(Map<String, dynamic>.from(ex)), 
                                      style: SystemTheme.bodyStyle(
                                        fontSize: 11, 
                                        color: SystemTheme.textDim,
                                        fontStyle: FontStyle.italic,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                      
                      // Rare Side Quest Section
                      if (hasSideQuest) ...[
                        const SizedBox(height: 20),
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: SystemTheme.glassPanel(
                            borderColor: SystemTheme.goldGlow.withOpacity(0.4),
                            bgColor: SystemTheme.goldPanel,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  const Icon(Icons.stars, color: SystemTheme.goldGlow),
                                  const SizedBox(width: 8),
                                  Text("RARE SIDE QUEST ACQUIRED", 
                                    style: SystemTheme.techStyle(fontSize: 12, color: SystemTheme.goldGlow, glow: true)),
                                ],
                              ),
                              const SizedBox(height: 10),
                              Text(sideQuest['title'].toString().toUpperCase(), 
                                style: SystemTheme.techStyle(fontSize: 14, fontWeight: FontWeight.bold)),
                              const SizedBox(height: 4),
                              Text(sideQuest['description'], 
                                style: SystemTheme.bodyStyle(fontSize: 12, color: SystemTheme.textDim)),
                              const Divider(color: Colors.white12),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Text("REWARD: Rare Weapon / Box", style: SystemTheme.techStyle(fontSize: 10, color: SystemTheme.goldGlow)),
                                  ElevatedButton(
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: sideQuest['completed'] == true ? Colors.white10 : SystemTheme.goldGlow,
                                      foregroundColor: Colors.black,
                                      padding: const EdgeInsets.symmetric(horizontal: 16),
                                    ),
                                    onPressed: () => system.toggleSideQuestCompletion(),
                                    child: Text(
                                      sideQuest['completed'] == true ? "COMPLETED" : "MARK COMPLETE",
                                      style: SystemTheme.techStyle(fontSize: 10, color: sideQuest['completed'] == true ? Colors.white : Colors.black),
                                    ),
                                  )
                                ],
                              )
                            ],
                          ),
                        ),
                      ],
                      const SizedBox(height: 40),
                    ],
                  ),
                ),
          bottomNavigationBar: _buildBottomNav(context),
        );
      },
    );
  }

  Widget _buildBottomNav(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: Colors.white12, width: 0.5)),
        color: SystemTheme.panelBg,
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _buildNavItem(context, Icons.person, "HUD", onTap: () {
            Navigator.pushReplacement(context, MaterialPageRoute(builder: (c) => const StatusHudScreen()));
          }),
          _buildNavItem(context, Icons.assignment, "QUESTS", active: true, onTap: () {}),
          _buildNavItem(context, Icons.backpack, "INVENTORY", onTap: () {
            Navigator.pushReplacement(context, MaterialPageRoute(builder: (c) => const InventoryScreen()));
          }),
          _buildNavItem(context, Icons.store, "SHOP", onTap: () {
            Navigator.pushReplacement(context, MaterialPageRoute(builder: (c) => const ShopScreen()));
          }),
        ],
      ),
    );
  }

  Widget _buildNavItem(BuildContext context, IconData icon, String label, {bool active = false, VoidCallback? onTap}) {
    Color activeColor = active ? SystemTheme.primaryGlow : Colors.white60;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: activeColor),
            const SizedBox(height: 2),
            Text(label, style: SystemTheme.techStyle(fontSize: 9, color: activeColor)),
          ],
        ),
      ),
    );
  }
}
