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

class _StatusHudScreenState extends State<StatusHudScreen> {
  StreamSubscription<SystemAlert>? _alertSubscription;

  @override
  void initState() {
    super.initState();
    // Subscribe to system in-app notifications
    _alertSubscription = NotificationService().alertsStream.listen((alert) {
      if (mounted) {
        _showOverlayBanner(context, alert);
      }
    });
  }

  @override
  void dispose() {
    _alertSubscription?.cancel();
    super.dispose();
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

        // Calculate progress percentage for EXP
        double expPercent = player.exp / player.nextLevelExp;
        if (expPercent > 1.0) expPercent = 1.0;

        // Calculate fatigue color
        Color fatigueColor = SystemTheme.successGlow;
        if (player.fatigue > 50) fatigueColor = SystemTheme.goldGlow;
        if (player.fatigue > 80) fatigueColor = SystemTheme.dangerGlow;

        return Scaffold(
          backgroundColor: SystemTheme.primaryDark,
          appBar: AppBar(
            backgroundColor: Colors.transparent,
            elevation: 0,
            title: Text("THE SYSTEM HUD", 
              style: SystemTheme.techStyle(fontSize: 18, glow: true, letterSpacing: 2)),
            centerTitle: true,
            actions: [
              IconButton(
                icon: const Icon(Icons.settings_backup_restore, color: SystemTheme.primaryGlow),
                onPressed: () {
                  // Dev bypass to test Penalty Zone!
                  system.triggerPenaltyZone({
                    'task': 'Perform 3 minutes of Planks and 50 Burpees immediately.',
                    'timeLimitMinutes': 15,
                    'centipedesCount': 6,
                    'completed': false
                  });
                },
              )
            ],
          ),
          body: Stack(
            children: [
              // Retro scanline overlay
              Positioned.fill(
                child: Opacity(
                  opacity: 0.05,
                  child: Image.network(
                    'https://images.unsplash.com/photo-1579546929518-9e396f3cc809?w=800',
                    fit: BoxFit.cover,
                  ),
                ),
              ),
              SingleChildScrollView(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Player Profile Header Panel
                    Container(
                      padding: const EdgeInsets.all(16.0),
                      decoration: SystemTheme.glassPanel(activeGlow: true),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text("PLAYER PERSONALIZATION", style: SystemTheme.techStyle(fontSize: 10, color: SystemTheme.primaryGlow)),
                                  const SizedBox(height: 4),
                                  Text(player.name.toUpperCase(), style: SystemTheme.techStyle(fontSize: 22, fontWeight: FontWeight.bold, letterSpacing: 1.5)),
                                  const SizedBox(height: 4),
                                  GestureDetector(
                                    onTap: () => _showTitleSelection(context, system),
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                      decoration: BoxDecoration(
                                        color: SystemTheme.accentPurple.withOpacity(0.2),
                                        border: Border.all(color: SystemTheme.accentPurple, width: 0.5),
                                        borderRadius: BorderRadius.circular(4),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          const Icon(Icons.stars, color: SystemTheme.goldGlow, size: 12),
                                          const SizedBox(width: 4),
                                          Text(player.equippedTitle, style: SystemTheme.techStyle(fontSize: 11, color: SystemTheme.goldGlow)),
                                          const Icon(Icons.arrow_drop_down, color: SystemTheme.goldGlow, size: 14),
                                        ],
                                      ),
                                    ),
                                  )
                                ],
                              ),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Text("LEVEL", style: SystemTheme.techStyle(fontSize: 10, color: SystemTheme.primaryGlow)),
                                  Text("${player.level}", style: SystemTheme.techStyle(fontSize: 32, fontWeight: FontWeight.bold, glow: true)),
                                ],
                              )
                            ],
                          ),
                          const SizedBox(height: 16),
                          // HP Bar
                          _buildStatusBar("HP", player.maxHp, player.maxHp, SystemTheme.dangerGlow),
                          const SizedBox(height: 10),
                          // MP Bar
                          _buildStatusBar("MP", player.maxMp, player.maxMp, SystemTheme.primaryGlow),
                          const SizedBox(height: 10),
                          // Fatigue Bar
                          _buildStatusBar("FATIGUE", player.fatigue, 100, fatigueColor, displayValue: "${player.fatigue}/100"),
                        ],
                      ),
                    ),
                    
                    // AI-Powered Dynamic Greeting Status Announcement Panel
                    const SizedBox(height: 20),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16.0),
                      decoration: SystemTheme.glassPanel(
                        borderColor: SystemTheme.primaryGlow.withOpacity(0.3),
                        bgColor: SystemTheme.primaryDark.withOpacity(0.4),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                width: 8,
                                height: 8,
                                decoration: const BoxDecoration(
                                  color: SystemTheme.primaryGlow,
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                "SYSTEM ANNOUNCEMENT",
                                style: SystemTheme.techStyle(
                                  fontSize: 10,
                                  color: SystemTheme.primaryGlow,
                                  letterSpacing: 1.5,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                "> ",
                                style: SystemTheme.techStyle(
                                  fontSize: 14,
                                  color: SystemTheme.primaryGlow,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              Expanded(
                                child: Text(
                                  player.dynamicGreeting,
                                  style: SystemTheme.bodyStyle(
                                    fontSize: 13,
                                    color: Colors.white,
                                    height: 1.4,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 20),
                    // Currency & EXP
                    Row(
                      children: [
                        Expanded(
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                            decoration: SystemTheme.glassPanel(),
                            child: Row(
                              children: [
                                const Icon(Icons.monetization_on, color: SystemTheme.goldGlow),
                                const SizedBox(width: 8),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text("GOLD", style: SystemTheme.techStyle(fontSize: 9, color: SystemTheme.textDim)),
                                    Text("${player.gold} G", style: SystemTheme.techStyle(fontSize: 14, color: SystemTheme.goldGlow, fontWeight: FontWeight.bold)),
                                  ],
                                )
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                            decoration: SystemTheme.glassPanel(),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text("EXP", style: SystemTheme.techStyle(fontSize: 9, color: SystemTheme.textDim)),
                                    Text("${(expPercent * 100).toStringAsFixed(1)}%", style: SystemTheme.techStyle(fontSize: 9, color: SystemTheme.primaryGlow)),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(4),
                                  child: LinearProgressIndicator(
                                    value: expPercent,
                                    minHeight: 6,
                                    backgroundColor: Colors.white10,
                                    valueColor: const AlwaysStoppedAnimation<Color>(SystemTheme.primaryGlow),
                                  ),
                                )
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    // Core Stats Panel
                    Container(
                      padding: const EdgeInsets.all(16.0),
                      decoration: SystemTheme.glassPanel(),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text("ATTRIBUTES STATUS", style: SystemTheme.techStyle(fontSize: 14, glow: true)),
                              if (player.statPoints > 0)
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: SystemTheme.successGlow.withOpacity(0.2),
                                    border: Border.all(color: SystemTheme.successGlow, width: 0.5),
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                  child: Text("+${player.statPoints} PTS", style: SystemTheme.techStyle(fontSize: 10, color: SystemTheme.successGlow)),
                                )
                            ],
                          ),
                          const Divider(color: Colors.white12, height: 20),
                          _buildStatRow(context, system, "STRENGTH (STR)", player.baseStrength, player.strength, 'STR'),
                          _buildStatRow(context, system, "AGILITY (AGI)", player.baseAgility, player.agility, 'AGI'),
                          _buildStatRow(context, system, "VITALITY (VIT)", player.baseVitality, player.vitality, 'VIT'),
                          _buildStatRow(context, system, "INTELLIGENCE (INT)", player.baseIntelligence, player.intelligence, 'INT'),
                          _buildStatRow(context, system, "SENSORY (SEN)", player.baseSensory, player.sensory, 'SEN'),
                        ],
                      ),
                    ),

                    const SizedBox(height: 20),
                    // System Settings & Custom Alerts Testing Sub-Panel
                    Container(
                      padding: const EdgeInsets.all(16.0),
                      decoration: SystemTheme.glassPanel(
                        borderColor: Colors.white12,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text("SYSTEM SETTINGS", style: SystemTheme.techStyle(fontSize: 13, glow: true)),
                          const Divider(color: Colors.white12, height: 20),
                          
                          // Web/OS notification prompt
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text("OS Notifications", style: SystemTheme.bodyStyle(fontSize: 12, color: Colors.white70)),
                                  const SizedBox(height: 2),
                                  Text("Enable native desktop/browser alert sync", style: SystemTheme.bodyStyle(fontSize: 10, color: SystemTheme.textDim)),
                                ],
                              ),
                              ElevatedButton(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: SystemTheme.primaryGlow.withOpacity(0.2),
                                  side: const BorderSide(color: SystemTheme.primaryGlow, width: 0.5),
                                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                                ),
                                onPressed: () {
                                  NotificationService().requestPermissions();
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(content: Text("Requesting notification permissions..."))
                                  );
                                },
                                child: Text("ENABLE", style: SystemTheme.techStyle(fontSize: 10, color: SystemTheme.primaryGlow)),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          
                          // Mock notification testing button
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text("Trigger Test Notification", style: SystemTheme.bodyStyle(fontSize: 12, color: Colors.white70)),
                                  const SizedBox(height: 2),
                                  Text("Simulate a sudden side quest alert", style: SystemTheme.bodyStyle(fontSize: 10, color: SystemTheme.textDim)),
                                ],
                              ),
                              ElevatedButton(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: SystemTheme.goldGlow.withOpacity(0.2),
                                  side: const BorderSide(color: SystemTheme.goldGlow, width: 0.5),
                                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                                ),
                                onPressed: () {
                                  NotificationService().triggerMockSideQuest();
                                },
                                child: Text("TRIGGER", style: SystemTheme.techStyle(fontSize: 10, color: SystemTheme.goldGlow)),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          
                          // Manual greeting refresh button (rate-limit protective)
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text("Manual Greeting Refresh", style: SystemTheme.bodyStyle(fontSize: 12, color: Colors.white70)),
                                  const SizedBox(height: 2),
                                  Text("Regenerate welcome text via Gemini", style: SystemTheme.bodyStyle(fontSize: 10, color: SystemTheme.textDim)),
                                ],
                              ),
                              ElevatedButton(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: SystemTheme.accentPurple.withOpacity(0.2),
                                  side: const BorderSide(color: SystemTheme.accentPurple, width: 0.5),
                                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                                ),
                                onPressed: () async {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(content: Text("Regenerating administrative welcome..."))
                                  );
                                  await system.refreshDynamicGreeting();
                                },
                                child: Text("REFRESH AI", style: SystemTheme.techStyle(fontSize: 10, color: SystemTheme.accentPurple)),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 40),
                  ],
                ),
              ),
            ],
          ),
          bottomNavigationBar: _buildBottomNav(context, player),
        );
      },
    );
  }

  // Linear HP/MP status bar build helper
  Widget _buildStatusBar(String label, int current, int max, Color color, {String? displayValue}) {
    double valuePercent = current / max;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label, style: SystemTheme.techStyle(fontSize: 10, color: Colors.white70)),
            Text(displayValue ?? "$current / $max", style: SystemTheme.techStyle(fontSize: 10, color: color)),
          ],
        ),
        const SizedBox(height: 4),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
            value: valuePercent,
            minHeight: 8,
            backgroundColor: Colors.white10,
            valueColor: AlwaysStoppedAnimation<Color>(color),
          ),
        )
      ],
    );
  }

  // Row displaying base, boosted, and increment buttons for Attributes
  Widget _buildStatRow(BuildContext context, SystemService system, String label, int baseVal, int totalVal, String statKey) {
    final player = system.player!;
    final bool hasPoints = player.statPoints > 0;
    final int itemBoost = totalVal - baseVal;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: SystemTheme.techStyle(fontSize: 11, color: Colors.white70)),
                if (itemBoost > 0)
                  Text("Item/Title Boost: +$itemBoost", style: SystemTheme.bodyStyle(fontSize: 10, color: SystemTheme.primaryGlow)),
              ],
            ),
          ),
          Row(
            children: [
              Text("$totalVal", style: SystemTheme.techStyle(fontSize: 16, fontWeight: FontWeight.bold, color: SystemTheme.primaryGlow)),
              const SizedBox(width: 12),
              if (hasPoints)
                IconButton(
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                  icon: const Icon(Icons.add_circle, color: SystemTheme.successGlow, size: 20),
                  onPressed: () => system.allocateStatPoint(statKey),
                )
              else
                const SizedBox(width: 20),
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

  // Display dialog for Title equips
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
