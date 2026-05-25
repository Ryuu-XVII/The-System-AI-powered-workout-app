import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../theme/system_theme.dart';
import '../services/system_service.dart';
import '../models/player_model.dart';
import 'status_hud_screen.dart';
import 'daily_quest_screen.dart';
import 'inventory_screen.dart';

class ShopScreen extends StatelessWidget {
  const ShopScreen({super.key});

  Color _getRarityColor(String rarity) {
    switch (rarity) {
      case 'Rare': return SystemTheme.primaryGlow;
      case 'Epic': return SystemTheme.accentPurple;
      case 'Legendary': return SystemTheme.goldGlow;
      default: return Colors.white60;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<SystemService>(
      builder: (context, system, child) {
        final player = system.player;
        if (player == null) return const Scaffold();

        // Retrieve items list from registry
        final List<SystemItem> shopItems = PlayerModel.itemRegistry.values.toList();

        return Scaffold(
          backgroundColor: SystemTheme.primaryDark,
          appBar: AppBar(
            backgroundColor: Colors.transparent,
            elevation: 0,
            title: Text("SYSTEM SHOP", style: SystemTheme.techStyle(fontSize: 18, glow: true, letterSpacing: 2)),
            centerTitle: true,
            leading: IconButton(
              icon: const Icon(Icons.arrow_back, color: SystemTheme.primaryGlow),
              onPressed: () => Navigator.pop(context),
            ),
          ),
          body: Column(
            children: [
              // Player Gold Dashboard Panel
              Container(
                margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                padding: const EdgeInsets.all(12),
                decoration: SystemTheme.glassPanel(borderColor: SystemTheme.goldGlow.withOpacity(0.3)),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text("PURCHASE FUNDS", style: SystemTheme.techStyle(fontSize: 10, color: Colors.white70)),
                    Row(
                      children: [
                        const Icon(Icons.monetization_on, color: SystemTheme.goldGlow, size: 20),
                        const SizedBox(width: 6),
                        Text("${player.gold} G", style: SystemTheme.techStyle(fontSize: 16, color: SystemTheme.goldGlow, fontWeight: FontWeight.bold, glow: true)),
                      ],
                    )
                  ],
                ),
              ),
              
              // Shop Items Grid
              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: shopItems.length,
                  itemBuilder: (context, idx) {
                    SystemItem item = shopItems[idx];
                    Color rarityColor = _getRarityColor(item.rarity);
                    
                    // Check if owned (if unique/weapons we can disable, but consumable can buy infinite)
                    bool isConsumable = item.type == 'Consumable';
                    bool alreadyOwned = !isConsumable && player.inventory.contains(item.id);
                    bool canAfford = player.gold >= item.price;

                    return Container(
                      margin: const EdgeInsets.symmetric(vertical: 8),
                      padding: const EdgeInsets.all(12),
                      decoration: SystemTheme.glassPanel(borderColor: rarityColor.withOpacity(0.2)),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: 60,
                            height: 60,
                            decoration: SystemTheme.glassPanel(borderColor: rarityColor),
                            child: Icon(_getItemIcon(item.type), color: rarityColor, size: 30),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(item.name.toUpperCase(), style: SystemTheme.techStyle(fontSize: 13, color: rarityColor, fontWeight: FontWeight.bold)),
                                    Text("${item.price} G", style: SystemTheme.techStyle(fontSize: 12, color: SystemTheme.goldGlow)),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Text(item.description, style: SystemTheme.bodyStyle(fontSize: 11, color: SystemTheme.textDim)),
                                const SizedBox(height: 6),
                                
                                // Display boosts
                                _buildBoostRow(item),
                                const SizedBox(height: 8),

                                // Purchase button actions
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.end,
                                  children: [
                                    ElevatedButton(
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: alreadyOwned 
                                            ? Colors.white10 
                                            : (canAfford ? SystemTheme.goldGlow : Colors.red.withOpacity(0.1)),
                                        foregroundColor: Colors.black,
                                        padding: const EdgeInsets.symmetric(horizontal: 20),
                                      ),
                                      onPressed: alreadyOwned || !canAfford 
                                          ? null 
                                          : () async {
                                              bool success = await system.buyItem(item.id);
                                              if (success && context.mounted) {
                                                ScaffoldMessenger.of(context).showSnackBar(
                                                  SnackBar(
                                                    backgroundColor: SystemTheme.panelBg,
                                                    content: Text("LOOT SECURED: ${item.name}", style: SystemTheme.techStyle(fontSize: 12, color: SystemTheme.successGlow)),
                                                  ),
                                                );
                                              }
                                            },
                                      child: Text(
                                        alreadyOwned 
                                            ? "OWNED" 
                                            : (canAfford ? "BUY ITEM" : "LACK GOLD"),
                                        style: SystemTheme.techStyle(
                                          fontSize: 10, 
                                          color: alreadyOwned 
                                              ? Colors.white30 
                                              : (canAfford ? Colors.black : Colors.red)
                                        ),
                                      ),
                                    )
                                  ],
                                )
                              ],
                            ),
                          )
                        ],
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
          bottomNavigationBar: _buildBottomNav(context),
        );
      },
    );
  }

  IconData _getItemIcon(String type) {
    switch (type) {
      case 'Head': return Icons.face;
      case 'Chest': return Icons.shield;
      case 'Weapon': return Icons.colorize;
      case 'Ring': return Icons.adjust;
      case 'Necklace': return Icons.brightness_low;
      case 'Consumable': return Icons.science;
      default: return Icons.help;
    }
  }

  // Display active stat additions inside listing card
  Widget _buildBoostRow(SystemItem item) {
    List<Widget> boosts = [];
    if (item.strBoost > 0) boosts.add(_buildBadge("STR +${item.strBoost}"));
    if (item.agiBoost > 0) boosts.add(_buildBadge("AGI +${item.agiBoost}"));
    if (item.vitBoost > 0) boosts.add(_buildBadge("VIT +${item.vitBoost}"));
    if (item.intBoost > 0) boosts.add(_buildBadge("INT +${item.intBoost}"));
    if (item.senBoost > 0) boosts.add(_buildBadge("SEN +${item.senBoost}"));

    if (boosts.isEmpty) return const SizedBox();

    return Wrap(
      spacing: 6,
      children: boosts,
    );
  }

  Widget _buildBadge(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: SystemTheme.primaryGlow.withOpacity(0.1),
        border: Border.all(color: SystemTheme.primaryGlow, width: 0.5),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(text, style: SystemTheme.techStyle(fontSize: 8, color: SystemTheme.primaryGlow)),
    );
  }

  // Bottom Nav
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
          _buildNavItem(context, Icons.assignment, "QUESTS", onTap: () {
            Navigator.pushReplacement(context, MaterialPageRoute(builder: (c) => const DailyQuestScreen()));
          }),
          _buildNavItem(context, Icons.backpack, "INVENTORY", onTap: () {
            Navigator.pushReplacement(context, MaterialPageRoute(builder: (c) => const InventoryScreen()));
          }),
          _buildNavItem(context, Icons.store, "SHOP", active: true, onTap: () {}),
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
