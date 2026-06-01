import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../theme/system_theme.dart';
import '../services/system_service.dart';
import '../services/notification_service.dart';
import '../models/player_model.dart';
import 'daily_quest_screen.dart';
import 'inventory_screen.dart';
import 'shop_screen.dart';

class StatusHudScreen extends StatefulWidget {
  const StatusHudScreen({super.key});

  @override
  State<StatusHudScreen> createState() => _StatusHudScreenState();
}

class _StatusHudScreenState extends State<StatusHudScreen> with TickerProviderStateMixin {
  StreamSubscription<SystemAlert>? _alertSubscription;
  Timer? _countdownTimer;
  Duration _timeLeftToMidnight = Duration.zero;
  
  late final AnimationController _pulseController;
  late final AnimationController _flashController;

  @override
  void initState() {
    super.initState();
    // Subscribe to system in-app notifications
    _alertSubscription = NotificationService().alertsStream.listen((alert) {
      if (mounted) {
        _showOverlayBanner(context, alert);
      }
    });

    // Warning alert pulsing animation controller
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    )..repeat(reverse: true);

    // Dynamic warning flash controller
    _flashController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 1),
    )..repeat(reverse: true);

    // Live countdown timer ticking to midnight
    _startCountdown();
  }

  @override
  void dispose() {
    _alertSubscription?.cancel();
    _countdownTimer?.cancel();
    _pulseController.dispose();
    _flashController.dispose();
    super.dispose();
  }

  void _startCountdown() {
    _updateTimeLeft();
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) return;
      setState(() {
        _updateTimeLeft();
      });
    });
  }

  void _updateTimeLeft() {
    final now = DateTime.now();
    final midnight = DateTime(now.year, now.month, now.day, 23, 59, 59);
    _timeLeftToMidnight = midnight.difference(now);
    if (_timeLeftToMidnight.isNegative) _timeLeftToMidnight = Duration.zero;
  }

  String _formatDuration(Duration d) {
    String hours = d.inHours.toString().padLeft(2, '0');
    String minutes = (d.inMinutes % 60).toString().padLeft(2, '0');
    String seconds = (d.inSeconds % 60).toString().padLeft(2, '0');
    return "${hours}h ${minutes}m ${seconds}s";
  }

  // Dynamic Progression Rank Crest Calculations
  String getRankCrest(int level) {
    if (level >= 50) return "S";
    if (level >= 40) return "A";
    if (level >= 30) return "B";
    if (level >= 20) return "C";
    if (level >= 10) return "D";
    return "E";
  }

  Color getRankColor(int level) {
    if (level >= 50) return const Color(0xFFFF003C); // Crimson/Gold S-Rank
    if (level >= 40) return const Color(0xFFFFD700); // Golden A-Rank
    if (level >= 30) return const Color(0xFF8A2BE2); // Royal Purple B-Rank
    if (level >= 20) return const Color(0xFF00F0FF); // Neon Cyan C-Rank
    if (level >= 10) return const Color(0xFF00FF66); // Emerald Green D-Rank
    return const Color(0xFF5A738E); // Steel Blue E-Rank
  }

  // Floating RPG-style banner alert
  void _showOverlayBanner(BuildContext context, SystemAlert alert) {
    final overlayState = Overlay.of(context);
    late OverlayEntry overlayEntry;

    overlayEntry = OverlayEntry(
      builder: (context) {
        return Positioned(
          top: MediaQuery.of(context).padding.top + 16,
          left: 16,
          right: 16,
          child: Material(
            color: Colors.transparent,
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: 0.0, end: 1.0),
              duration: const Duration(milliseconds: 400),
              curve: Curves.easeOutBack,
              builder: (context, value, child) {
                return Transform.translate(
                  offset: Offset(0, -50 * (1 - value)),
                  child: Opacity(
                    opacity: value,
                    child: child,
                  ),
                );
              },
              child: RepaintBoundary(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  decoration: SystemTheme.glassPanel(
                    activeGlow: alert.isWarning,
                    borderColor: alert.isWarning ? SystemTheme.dangerGlow : SystemTheme.primaryGlow,
                    bgColor: alert.isWarning 
                        ? SystemTheme.dangerPanel.withOpacity(0.9) 
                        : SystemTheme.panelBg.withOpacity(0.9),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        alert.isWarning ? Icons.warning_amber_rounded : Icons.info_outline,
                        color: alert.isWarning ? SystemTheme.dangerGlow : SystemTheme.primaryGlow,
                        size: 24,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              alert.title.toUpperCase(),
                              style: SystemTheme.techStyle(
                                fontSize: 12,
                                color: alert.isWarning ? SystemTheme.dangerGlow : SystemTheme.primaryGlow,
                                fontWeight: FontWeight.bold,
                                glow: alert.isWarning,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              alert.body,
                              style: SystemTheme.bodyStyle(
                                fontSize: 11.5,
                                color: Colors.white,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close, color: Colors.white60, size: 18),
                        onPressed: () {
                          if (overlayEntry.mounted) {
                            overlayEntry.remove();
                          }
                        },
                      )
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );

    overlayState.insert(overlayEntry);

    // Automatically remove after 4 seconds
    Timer(const Duration(seconds: 4), () {
      if (overlayEntry.mounted) {
        overlayEntry.remove();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final double width = MediaQuery.of(context).size.width;
    final bool isWide = width > 760;

    return Consumer<SystemService>(
      builder: (context, system, child) {
        if (!system.initialized) {
          return const Scaffold(
            backgroundColor: SystemTheme.primaryDark,
            body: Center(
              child: CircularProgressIndicator(color: SystemTheme.primaryGlow),
            ),
          );
        }

        final player = system.player;
        if (player == null) {
          return const Scaffold(
            backgroundColor: SystemTheme.primaryDark,
            body: Center(
              child: Text("FAILED TO SYNCHRONIZE PATH WITH THE SYSTEM", 
                style: TextStyle(color: Colors.red, fontFamily: 'Orbitron')),
            ),
          );
        }

        final quest = player.dailyWorkoutExercises;
        final bool hasQuest = quest.isNotEmpty;
        final bool isWorkoutDay = quest['isWorkoutDay'] ?? true;
        final List<dynamic> exercises = quest['exercises'] ?? [];
        final bool completed = quest['completed'] ?? false;
        
        final rankLetter = getRankCrest(player.level);
        final rankColor = getRankColor(player.level);

        return Scaffold(
          backgroundColor: SystemTheme.primaryDark,
          body: Stack(
            children: [
              // Retro scanline overlay
              Positioned.fill(
                child: Opacity(
                  opacity: 0.03,
                  child: Image.network(
                    'https://images.unsplash.com/photo-1579546929518-9e396f3cc809?w=800',
                    fit: BoxFit.cover,
                  ),
                ),
              ),
              SafeArea(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
                  child: Column(
                    children: [
                      // Scrollable HUD Frame Container
                      Expanded(
                        child: CustomPaint(
                          painter: CyberHudPainter(glowColor: rankColor),
                          child: Container(
                            padding: const EdgeInsets.all(18.0),
                            child: SingleChildScrollView(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  // 1. TOP HEADER ROW (Crest, Name, Health & Mana)
                                  _buildTopHeader(player, rankLetter, rankColor),
                                  const SizedBox(height: 16),
                                  const Divider(color: Colors.white24, height: 1),
                                  const SizedBox(height: 16),

                                  // 2. Responsive Workspace
                                  isWide
                                      ? Row(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            // Left Column: Attributes, Fatigue & Skills
                                            Expanded(
                                              flex: 9,
                                              child: _buildLeftWorkspace(context, system, player),
                                            ),
                                            const SizedBox(width: 24),
                                            // Right Column: Daily Quest
                                            Expanded(
                                              flex: 10,
                                              child: _buildRightWorkspace(context, system, player, completed, isWorkoutDay, exercises, hasQuest),
                                            ),
                                          ],
                                        )
                                      : Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            _buildLeftWorkspace(context, system, player),
                                            const SizedBox(height: 24),
                                            _buildRightWorkspace(context, system, player, completed, isWorkoutDay, exercises, hasQuest),
                                          ],
                                        ),

                                  const SizedBox(height: 20),
                                  // 3. System Announcement Box
                                  _buildAnnouncementBox(player, rankColor),

                                  const SizedBox(height: 24),
                                  // 4. BOTTOM WARNING ALARM (System Warning & Midnight Ticker)
                                  _buildSystemWarningPanel(completed, isWorkoutDay),
                                  
                                  const SizedBox(height: 16),
                                  // 5. Developer Settings sub-panel
                                  _buildSettingsSubPanel(context, system),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          bottomNavigationBar: _buildBottomNav(context, player),
        );
      },
    );
  }

  // Header Builder
  Widget _buildTopHeader(PlayerModel player, String rankLetter, Color rankColor) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        // Metallic Shield crest
        Column(
          children: [
            Container(
              width: 55,
              height: 65,
              decoration: BoxDecoration(
                color: Colors.black45,
                border: Border.all(color: rankColor, width: 2),
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(12),
                  topRight: Radius.circular(12),
                  bottomLeft: Radius.circular(24),
                  bottomRight: Radius.circular(24),
                ),
                boxShadow: [
                  BoxShadow(
                    color: rankColor.withOpacity(0.35),
                    blurRadius: 10,
                    spreadRadius: 1,
                  )
                ],
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    rankColor.withOpacity(0.25),
                    Colors.transparent,
                  ],
                ),
              ),
              child: Center(
                child: Text(
                  rankLetter,
                  style: SystemTheme.techStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                    glow: true,
                    glowColor: rankColor,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              "LV. ${player.level}",
              style: SystemTheme.techStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.white70),
            ),
          ],
        ),
        const SizedBox(width: 14),
        
        // Name & Status Title
        Expanded(
          flex: 4,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                "PLAYER",
                style: SystemTheme.techStyle(fontSize: 9, color: Colors.white54, letterSpacing: 1),
              ),
              Text(
                player.name.toUpperCase(),
                style: SystemTheme.techStyle(fontSize: 20, fontWeight: FontWeight.bold, color: SystemTheme.primaryGlow, letterSpacing: 1, glow: true),
              ),
              const SizedBox(height: 2),
              GestureDetector(
                onTap: () => _showTitleSelection(context, Provider.of<SystemService>(context, listen: false)),
                child: Row(
                  children: [
                    Text(
                      "STATUS: ",
                      style: SystemTheme.techStyle(fontSize: 9, color: Colors.white54),
                    ),
                    Text(
                      player.equippedTitle.toUpperCase(),
                      style: SystemTheme.techStyle(fontSize: 9, color: SystemTheme.goldGlow, fontWeight: FontWeight.bold),
                    ),
                    const Icon(Icons.arrow_drop_down, color: SystemTheme.goldGlow, size: 12),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),

        // Solid HP/MP Progress Bars
        Expanded(
          flex: 6,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              _buildSolidStatusBar("HEALTH", player.maxHp, player.maxHp, SystemTheme.dangerGlow),
              const SizedBox(height: 6),
              _buildSolidStatusBar("MANA", player.maxMp, player.maxMp, SystemTheme.primaryGlow),
              const SizedBox(height: 4),
              // circular indicators row
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  _buildSmallBadge(Icons.favorite, SystemTheme.dangerGlow),
                  _buildSmallBadge(Icons.opacity, SystemTheme.primaryGlow),
                  _buildSmallBadge(Icons.radar, SystemTheme.successGlow),
                ],
              )
            ],
          ),
        ),
      ],
    );
  }

  // Left column content
  Widget _buildLeftWorkspace(BuildContext context, SystemService system, PlayerModel player) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Primary Attributes Section Title
        Text(
          "PRIMARY ATTRIBUTES",
          style: SystemTheme.techStyle(fontSize: 12, color: SystemTheme.primaryGlow, letterSpacing: 1.5, glow: true),
        ),
        const SizedBox(height: 10),

        // Stat Tallies
        _buildAttributeTally("STRENGTH (STR)", player.strength, (player.strength / 5).toInt(), 'STR', system),
        _buildAttributeTally("AGILITY (AGI)", player.agility, (player.agility / 5).toInt(), 'AGI', system),
        _buildAttributeTally("VITALITY (VIT)", player.vitality, (player.vitality / 5).toInt(), 'VIT', system),
        _buildAttributeTally("INTELLIGENCE (INT)", player.intelligence, (player.intelligence / 5).toInt(), 'INT', system),
        _buildAttributeTally("PERCEPTION (PER)", player.sensory, (player.sensory / 5).toInt(), 'SEN', system), // Displaying SEN as PERCEPTION (PER)
        
        const SizedBox(height: 16),
        // Distributable indicator if any
        if (player.statPoints > 0)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            margin: const EdgeInsets.only(bottom: 12),
            decoration: BoxDecoration(
              color: SystemTheme.successGlow.withOpacity(0.15),
              border: Border.all(color: SystemTheme.successGlow, width: 0.5),
              borderRadius: BorderRadius.circular(4),
            ),
            child: Text(
              "DANGER INBOUND: +${player.statPoints} ATTRIBUTE POINTS PENDING DISTRIBUTION!",
              style: SystemTheme.techStyle(fontSize: 9, color: SystemTheme.successGlow, fontWeight: FontWeight.bold),
            ),
          ),

        // Fatigue Tracker Bar
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              "FATIGUE:",
              style: SystemTheme.techStyle(fontSize: 11, color: Colors.white70),
            ),
            Text(
              "${player.fatigue}/100",
              style: SystemTheme.techStyle(
                fontSize: 12, 
                color: player.fatigue > 85 ? SystemTheme.dangerGlow : SystemTheme.primaryGlow, 
                fontWeight: FontWeight.bold
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
            value: (player.fatigue / 100).clamp(0.0, 1.0),
            minHeight: 8,
            backgroundColor: Colors.white10,
            valueColor: AlwaysStoppedAnimation<Color>(player.fatigue > 85 ? SystemTheme.dangerGlow : SystemTheme.primaryGlow),
          ),
        ),

        const SizedBox(height: 20),
        // Skills Subsection Title
        Text(
          "SKILLS",
          style: SystemTheme.techStyle(fontSize: 11, color: Colors.white70, letterSpacing: 1),
        ),
        const Divider(color: Colors.white12, height: 16),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            _buildSkillSquare(Icons.colorize, "Dagger Art", 4),
            _buildSkillSquare(Icons.directions_run, "Swift Step", 3),
            _buildSkillSquare(Icons.bolt, "Dash", 2),
          ],
        ),
      ],
    );
  }

  // Right column content: Quest Log Box
  Widget _buildRightWorkspace(
    BuildContext context, 
    SystemService system, 
    PlayerModel player, 
    bool completed, 
    bool isWorkoutDay, 
    List<dynamic> exercises, 
    bool hasQuest
  ) {
    final sideQuest = player.dailyWorkoutExercises['sideQuest'] != null 
        ? Map<String, dynamic>.from(player.dailyWorkoutExercises['sideQuest']) 
        : null;
    final bool hasSideQuest = sideQuest != null;

    return Container(
      padding: const EdgeInsets.all(14.0),
      decoration: SystemTheme.glassPanel(
        borderColor: completed ? SystemTheme.successGlow.withOpacity(0.3) : SystemTheme.primaryGlow.withOpacity(0.2),
        bgColor: Colors.black38,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Quest Box Header
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "DAILY PREPARATION QUEST",
                    style: SystemTheme.techStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.white),
                  ),
                  const SizedBox(height: 2),
                  Row(
                    children: [
                      Container(
                        width: 6,
                        height: 6,
                        decoration: BoxDecoration(
                          color: completed ? SystemTheme.successGlow : SystemTheme.primaryGlow,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        completed ? "COMPLETED" : "ACTIVE",
                        style: SystemTheme.techStyle(
                          fontSize: 9, 
                          color: completed ? SystemTheme.successGlow : SystemTheme.primaryGlow,
                          fontWeight: FontWeight.bold
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              // Tiny quick refresh splits button
              IconButton(
                icon: const Icon(Icons.refresh, color: SystemTheme.primaryGlow, size: 16),
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
                onPressed: () {
                  Navigator.push(context, MaterialPageRoute(builder: (c) => const DailyQuestScreen()));
                },
              )
            ],
          ),
          const Divider(color: Colors.white12, height: 16),

          // Integrated Checklist Items
          if (hasQuest) ...[
            // 1. Daily Training Checklist item
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  completed ? Icons.check_box : Icons.check_box_outline_blank,
                  color: completed ? SystemTheme.successGlow : Colors.white60,
                  size: 18,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        isWorkoutDay ? "Daily Splits Training" : "Active Recovery Stretching",
                        style: SystemTheme.techStyle(
                          fontSize: 11, 
                          color: completed ? SystemTheme.successGlow : Colors.white,
                          fontWeight: FontWeight.bold
                        ),
                      ),
                      const SizedBox(height: 4),
                      // List exercise sub-bullets
                      ...exercises.map((ex) {
                        final bool exDone = ex['completed'] ?? false;
                        return Padding(
                          padding: const EdgeInsets.only(left: 8.0, bottom: 4.0),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                "• ",
                                style: SystemTheme.bodyStyle(fontSize: 11, color: exDone ? SystemTheme.successGlow : Colors.white70),
                              ),
                              Expanded(
                                child: Text(
                                  "${ex['name']} - ${ex['target']}",
                                  style: SystemTheme.bodyStyle(
                                    fontSize: 11, 
                                    color: exDone ? SystemTheme.successGlow : Colors.white70,
                                    fontStyle: exDone ? FontStyle.italic : null,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        );
                      }),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // 2. Monster Hunt Checklist Item (Dynamic display)
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Icon(
                  completed ? Icons.check_box : Icons.check_box_outline_blank,
                  color: completed ? SystemTheme.successGlow : Colors.white60,
                  size: 18,
                ),
                const SizedBox(width: 8),
                Text(
                  isWorkoutDay ? "Monster Hunt (25/25 Completed)" : "Active Walk Recovery (1/1)",
                  style: SystemTheme.techStyle(
                    fontSize: 11, 
                    color: completed ? SystemTheme.successGlow : Colors.white70,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),

            // 3. Item Maintenance
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Icon(
                  completed ? Icons.check_box : Icons.check_box_outline_blank,
                  color: completed ? SystemTheme.successGlow : Colors.white60,
                  size: 18,
                ),
                const SizedBox(width: 8),
                Text(
                  "Item Maintenance & Sharpening",
                  style: SystemTheme.techStyle(
                    fontSize: 11, 
                    color: completed ? SystemTheme.successGlow : Colors.white70,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),

            // 4. Inventory Check
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Icon(
                  completed ? Icons.check_box : Icons.check_box_outline_blank,
                  color: completed ? SystemTheme.successGlow : Colors.white60,
                  size: 18,
                ),
                const SizedBox(width: 8),
                Text(
                  "Inventory Check & Bag Clean",
                  style: SystemTheme.techStyle(
                    fontSize: 11, 
                    color: completed ? SystemTheme.successGlow : Colors.white70,
                  ),
                ),
              ],
            ),
          ] else
            const Text(
              "NO ACTIVE CONSTITUTION RECORD. PLEASE RE-CALCULATE QUEST SPLITS.",
              style: TextStyle(fontSize: 10, color: Colors.white54, fontFamily: 'Orbitron'),
            ),

          const Divider(color: Colors.white12, height: 24),
          // Status Rewards list
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Text("STATUS: ", style: SystemTheme.techStyle(fontSize: 9, color: Colors.white70)),
                  Text(
                    completed ? "[COMPLETED]" : "[IN PROGRESS]",
                    style: SystemTheme.techStyle(
                      fontSize: 10, 
                      color: completed ? SystemTheme.successGlow : SystemTheme.primaryGlow, 
                      fontWeight: FontWeight.bold,
                      glow: true,
                    ),
                  ),
                ],
              ),
              Row(
                children: [
                  Text("REWARD: ", style: SystemTheme.techStyle(fontSize: 9, color: Colors.white70)),
                  Text(
                    isWorkoutDay ? "15,000 EXP, Gold Box" : "5,000 EXP, Recovery Elixir",
                    style: SystemTheme.techStyle(fontSize: 9, color: SystemTheme.goldGlow, fontWeight: FontWeight.bold),
                  ),
                ],
              ),
            ],
          ),
          
          // Rare Side quest trigger if rolled
          if (hasSideQuest) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: SystemTheme.goldGlow.withOpacity(0.08),
                border: Border.all(color: SystemTheme.goldGlow, width: 0.5),
                borderRadius: BorderRadius.circular(4),
              ),
              child: Row(
                children: [
                  const Icon(Icons.stars, color: SystemTheme.goldGlow, size: 14),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      "RARE SIDE QUEST: ${sideQuest['title'].toString().toUpperCase()}",
                      style: SystemTheme.techStyle(fontSize: 9, color: SystemTheme.goldGlow, fontWeight: FontWeight.bold),
                    ),
                  ),
                ],
              ),
            ),
          ]
        ],
      ),
    );
  }

  // Solid progress bar builder
  Widget _buildSolidStatusBar(String label, int current, int max, Color color) {
    double percent = (current / max).clamp(0.0, 1.0);
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 2),
      padding: const EdgeInsets.all(1.5),
      decoration: BoxDecoration(
        border: Border.all(color: Colors.white12, width: 0.7),
        color: Colors.black45,
        borderRadius: BorderRadius.circular(3),
      ),
      child: Stack(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(2),
            child: SizedBox(
              height: 20,
              child: LinearProgressIndicator(
                value: percent,
                backgroundColor: Colors.transparent,
                valueColor: AlwaysStoppedAnimation<Color>(color),
              ),
            ),
          ),
          Positioned.fill(
            left: 8,
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                "$label: $current/$max",
                style: SystemTheme.techStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                  glow: true,
                  glowColor: Colors.black,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Circular indicator badges helper
  Widget _buildSmallBadge(IconData icon, Color color) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 4),
      padding: const EdgeInsets.all(3.5),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: color.withOpacity(0.15),
        border: Border.all(color: color, width: 0.8),
        boxShadow: [
          BoxShadow(
            color: color.withOpacity(0.2),
            blurRadius: 3,
          )
        ],
      ),
      child: Icon(icon, color: color, size: 10),
    );
  }

  // Attribute bracket block tally helper
  Widget _buildAttributeTally(String label, int totalVal, int levelValue, String statKey, SystemService system) {
    int maxBlocks = 12;
    int filledBlocks = (totalVal / 5).clamp(1, maxBlocks).toInt();
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.5),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // Stat label
          SizedBox(
            width: 110,
            child: Text(
              label,
              style: SystemTheme.techStyle(fontSize: 11, color: Colors.white70),
            ),
          ),
          // Value
          Text(
            "$totalVal",
            style: SystemTheme.techStyle(fontSize: 13, color: SystemTheme.primaryGlow, fontWeight: FontWeight.bold, glow: true),
          ),
          const SizedBox(width: 8),
          
          // Bracket tallies: [ ||||||||----- ]
          Text("[", style: SystemTheme.techStyle(fontSize: 13, color: SystemTheme.primaryGlow)),
          const SizedBox(width: 4),
          Expanded(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: List.generate(maxBlocks, (index) {
                bool filled = index < filledBlocks;
                return Container(
                  width: 3.5,
                  height: 12,
                  decoration: BoxDecoration(
                    color: filled ? SystemTheme.primaryGlow : Colors.white10,
                    borderRadius: BorderRadius.circular(1),
                    boxShadow: filled
                        ? [BoxShadow(color: SystemTheme.primaryGlow.withOpacity(0.7), blurRadius: 4)]
                        : null,
                  ),
                );
              }),
            ),
          ),
          const SizedBox(width: 4),
          Text("]", style: SystemTheme.techStyle(fontSize: 13, color: SystemTheme.primaryGlow)),
          const SizedBox(width: 10),

          // Stat Level Value representation
          Text(
            "Lv. $levelValue",
            style: SystemTheme.techStyle(fontSize: 10, color: SystemTheme.goldGlow),
          ),
          const SizedBox(width: 8),
          
          // Stat allocation modifier
          if (system.player!.statPoints > 0)
            IconButton(
              icon: const Icon(Icons.add_circle, color: SystemTheme.successGlow, size: 18),
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(),
              onPressed: () => system.allocateStatPoint(statKey),
            )
          else
            const SizedBox(width: 18),
        ],
      ),
    );
  }

  // Skills square box helper
  Widget _buildSkillSquare(IconData icon, String name, int level) {
    return Column(
      children: [
        Container(
          width: 55,
          height: 55,
          decoration: SystemTheme.glassPanel(
            borderColor: SystemTheme.primaryGlow.withOpacity(0.6),
            activeGlow: true,
          ),
          child: Icon(icon, color: Colors.white, size: 24),
        ),
        const SizedBox(height: 5),
        Text(
          "[$name Lv.$level]",
          style: SystemTheme.techStyle(fontSize: 8.5, color: Colors.white70),
        ),
      ],
    );
  }

  // AI welcome console prompt
  Widget _buildAnnouncementBox(PlayerModel player, Color rankColor) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12.0),
      decoration: SystemTheme.glassPanel(
        borderColor: rankColor.withOpacity(0.3),
        bgColor: Colors.black45,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 6,
                height: 6,
                decoration: BoxDecoration(
                  color: rankColor,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 6),
              Text(
                "SYSTEM ANNOUNCEMENT",
                style: SystemTheme.techStyle(
                  fontSize: 9,
                  color: rankColor,
                  letterSpacing: 1.5,
                  glow: true,
                  glowColor: rankColor,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                "> ",
                style: SystemTheme.techStyle(
                  fontSize: 13,
                  color: rankColor,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Expanded(
                child: Text(
                  player.dynamicGreeting,
                  style: SystemTheme.bodyStyle(
                    fontSize: 11.5,
                    color: Colors.white,
                    height: 1.4,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // Pulsing active quest alarm warning bar
  Widget _buildSystemWarningPanel(bool completed, bool isWorkoutDay) {
    return AnimatedBuilder(
      animation: _pulseController,
      builder: (context, child) {
        final double opacity = _pulseController.value;
        return Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: SystemTheme.dangerPanel.withOpacity(0.3 * opacity),
            border: Border.all(color: SystemTheme.dangerGlow.withOpacity(0.4 * opacity), width: 1),
            borderRadius: BorderRadius.circular(4),
          ),
          child: Column(
            children: [
              Text(
                completed 
                  ? "[ [SYSTEM NOTICE: CONDITIONING QUEST COMPLETED] ]" 
                  : "[ [SYSTEM WARNING: ACTIVE QUEST DETECTED] !]",
                style: SystemTheme.techStyle(
                  fontSize: 12, 
                  color: completed ? SystemTheme.successGlow : SystemTheme.dangerGlow, 
                  fontWeight: FontWeight.bold,
                  glow: true,
                  glowColor: completed ? SystemTheme.successGlow : SystemTheme.dangerGlow,
                ),
              ),
              const SizedBox(height: 6),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  Text(
                    completed 
                      ? "NEXT GOAL: Rest & Recover" 
                      : (isWorkoutDay ? "NEXT GOAL: Complete Splits Training" : "NEXT GOAL: Recovery Stretch"),
                    style: SystemTheme.techStyle(fontSize: 9, color: Colors.white70),
                  ),
                  Text(
                    completed ? "TIME REMAINING: 00h 00m 00s" : "TIME REMAINING: ${_formatDuration(_timeLeftToMidnight)}",
                    style: SystemTheme.techStyle(
                      fontSize: 9, 
                      color: completed ? SystemTheme.successGlow : SystemTheme.dangerGlow, 
                      fontWeight: FontWeight.bold
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  // Settings controller
  Widget _buildSettingsSubPanel(BuildContext context, SystemService system) {
    return Container(
      padding: const EdgeInsets.all(12.0),
      decoration: SystemTheme.glassPanel(
        borderColor: Colors.white12,
        bgColor: Colors.black26,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text("HUD CONTROLS", style: SystemTheme.techStyle(fontSize: 10, glow: true)),
          const Divider(color: Colors.white12, height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: SystemTheme.primaryGlow.withOpacity(0.15),
                  side: const BorderSide(color: SystemTheme.primaryGlow, width: 0.5),
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                ),
                onPressed: () {
                  NotificationService().requestPermissions();
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text("Enabling platform alerts..."))
                  );
                },
                child: Text("NOTIFICATIONS", style: SystemTheme.techStyle(fontSize: 8.5, color: SystemTheme.primaryGlow)),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: SystemTheme.goldGlow.withOpacity(0.15),
                  side: const BorderSide(color: SystemTheme.goldGlow, width: 0.5),
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                ),
                onPressed: () {
                  NotificationService().triggerMockSideQuest();
                },
                child: Text("TRIGGER ALERT", style: SystemTheme.techStyle(fontSize: 8.5, color: SystemTheme.goldGlow)),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: SystemTheme.accentPurple.withOpacity(0.15),
                  side: const BorderSide(color: SystemTheme.accentPurple, width: 0.5),
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                ),
                onPressed: () async {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text("Updating welcome greeting..."))
                  );
                  await system.refreshDynamicGreeting();
                },
                child: Text("REFRESH AI", style: SystemTheme.techStyle(fontSize: 8.5, color: SystemTheme.accentPurple)),
              ),
            ],
          )
        ],
      ),
    );
  }

  // System navigation bar
  Widget _buildBottomNav(BuildContext context, PlayerModel player) {
    return Container(
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: Colors.white12, width: 0.5)),
        color: SystemTheme.panelBg,
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _buildNavItem(context, Icons.person, "HUD", active: true, onTap: () {}),
          _buildNavItem(context, Icons.assignment, "QUESTS", onTap: () {
            Navigator.push(context, MaterialPageRoute(builder: (c) => const DailyQuestScreen()));
          }),
          _buildNavItem(context, Icons.backpack, "INVENTORY", onTap: () {
            Navigator.push(context, MaterialPageRoute(builder: (c) => const InventoryScreen()));
          }),
          _buildNavItem(context, Icons.store, "SHOP", onTap: () {
            Navigator.push(context, MaterialPageRoute(builder: (c) => const ShopScreen()));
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

  // Title selector dialog
  void _showTitleSelection(BuildContext context, SystemService system) {
    final player = system.player!;
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: SystemTheme.primaryDark,
          title: Text("SELECT ACTIVE TITLE", style: SystemTheme.techStyle(fontSize: 16, glow: true)),
          content: SizedBox(
            width: double.maxFinite,
            child: ListView.builder(
              shrinkWrap: true,
              itemCount: player.unlockedTitles.length,
              itemBuilder: (context, idx) {
                String title = player.unlockedTitles[idx];
                bool isEquipped = player.equippedTitle == title;
                
                String description = "";
                if (title == "None") description = "No active boosts.";
                if (title == "Wolf Slayer") description = "+10 Strength";
                if (title == "One Who Overcame Adversity") description = "+15 Vitality";
                if (title == "Demon Slayer") description = "+15 Intelligence";
                if (title == "Shadow Monarch") description = "+20 to All Attributes";

                return Container(
                  margin: const EdgeInsets.symmetric(vertical: 4),
                  decoration: SystemTheme.glassPanel(
                    borderColor: isEquipped ? SystemTheme.primaryGlow : Colors.white12,
                    bgColor: isEquipped ? SystemTheme.panelBg : Colors.transparent,
                  ),
                  child: ListTile(
                    title: Text(title, style: SystemTheme.techStyle(fontSize: 14, color: isEquipped ? SystemTheme.primaryGlow : Colors.white)),
                    subtitle: Text(description, style: SystemTheme.bodyStyle(fontSize: 11)),
                    onTap: () {
                      system.equipTitle(title);
                      Navigator.pop(context);
                    },
                  ),
                );
              },
            ),
          ),
        );
      },
    );
  }
}

// 6. CUSTOM PAINTER FOR futuristic cybernetic HUD borders
class CyberHudPainter extends CustomPainter {
  final Color glowColor;
  CyberHudPainter({this.glowColor = const Color(0xFF00F0FF)});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = glowColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;

    final glowPaint = Paint()
      ..color = glowColor.withOpacity(0.35)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.5
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2.5);

    final bgPaint = Paint()
      ..color = SystemTheme.panelBg.withOpacity(0.9)
      ..style = PaintingStyle.fill;

    final path = Path();
    final double w = size.width;
    final double h = size.height;
    const double c = 20.0; // Chamfer cut size

    // Draw outer frame path with chamfered corners
    path.moveTo(c, 0);
    path.lineTo(w - c, 0);
    path.lineTo(w, c);
    path.lineTo(w, h - c);
    path.lineTo(w - c, h);
    path.lineTo(c, h);
    path.lineTo(0, h - c);
    path.lineTo(0, c);
    path.close();

    canvas.drawPath(path, bgPaint);
    canvas.drawPath(path, glowPaint);
    canvas.drawPath(path, paint);

    // Draw corner notches / tech marks
    final paintNotch = Paint()
      ..color = glowColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.0;

    // Top left notches
    canvas.drawLine(const Offset(0, c + 10), const Offset(0, c), paintNotch);
    canvas.drawLine(const Offset(c, 0), const Offset(c + 10, 0), paintNotch);

    // Top right notches
    canvas.drawLine(Offset(w, c + 10), Offset(w, c), paintNotch);
    canvas.drawLine(Offset(w - c, 0), Offset(w - c - 10, 0), paintNotch);

    // Bottom left notches
    canvas.drawLine(Offset(0, h - c - 10), Offset(0, h - c), paintNotch);
    canvas.drawLine(Offset(c, h), Offset(c + 10, h), paintNotch);

    // Bottom right notches
    canvas.drawLine(Offset(w, h - c - 10), Offset(w, h - c), paintNotch);
    canvas.drawLine(Offset(w - c, h), Offset(w - c - 10, h), paintNotch);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
