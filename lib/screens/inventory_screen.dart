import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../theme/system_theme.dart';
import '../services/system_service.dart';
import '../models/player_model.dart';
import 'status_hud_screen.dart';
import 'daily_quest_screen.dart';
import 'shop_screen.dart';

class InventoryScreen extends StatelessWidget {
  const InventoryScreen({super.key});

  // Rarity color mappings helper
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

        return Scaffold(
          backgroundColor: SystemTheme.primaryDark,
          appBar: AppBar(
            backgroundColor: Colors.transparent,
            elevation: 0,
            title: Text("INVENTORY", style: SystemTheme.techStyle(fontSize: 18, glow: true, letterSpacing: 2)),
            centerTitle: true,
            leading: IconButton(
              icon: const Icon(Icons.arrow_back, color: SystemTheme.primaryGlow),
              onPressed: () => Navigator.pop(context),
            ),
          ),
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Character Silhouette & Equipped Slots Panel
                Container(
                  padding: const EdgeInsets.all(16.0),
                  decoration: SystemTheme.glassPanel(),
                  child: Column(
                    children: [
                      Text("EQUIPPED GEAR", style: SystemTheme.techStyle(fontSize: 12, glow: true)),
                      const SizedBox(height: 16),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        children: [
                          _buildEquippedSlot(context, system, "Head", player.equippedGear['Head']),
                          _buildEquippedSlot(context, system, "Chest", player.equippedGear['Chest']),
                          _buildEquippedSlot(context, system, "Weapon", player.equippedGear['Weapon']),
                          _buildEquippedSlot(context, system, "Ring", player.equippedGear['Ring']),
                          _buildEquippedSlot(context, system, "Necklace", player.equippedGear['Necklace']),
                        ],
                      )
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                
                // Inventory grid
                Text("ITEM BAG", style: SystemTheme.techStyle(fontSize: 12, color: SystemTheme.primaryGlow)),
                const Divider(color: Colors.white12, height: 20),
                
                player.inventory.isEmpty
                    ? Container(
                        padding: const EdgeInsets.symmetric(vertical: 40),
                        width: double.infinity,
                        alignment: Alignment.center,
                        child: Text("BAG IS EMPTY. EXPLORE DUNGEONS TO SECURE LOOT.", 
                          style: SystemTheme.bodyStyle(fontSize: 12)),
                      )
                    : GridView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 4,
                          crossAxisSpacing: 10,
                          mainAxisSpacing: 10,
                        ),
                        itemCount: player.inventory.length,
                        itemBuilder: (context, idx) {
                          String itemId = player.inventory[idx];
                          SystemItem? item = PlayerModel.itemRegistry[itemId];
                          if (item == null) return const SizedBox();

                          Color rarityColor = _getRarityColor(item.rarity);

                          return GestureDetector(
                            onTap: () => _showItemDetailCard(context, system, item),
                            child: Container(
                              decoration: SystemTheme.glassPanel(
                                borderColor: rarityColor.withOpacity(0.4),
                                bgColor: SystemTheme.panelBg,
                              ),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(_getSlotIcon(item.type), color: rarityColor, size: 24),
                                  const SizedBox(height: 4),
                                  Padding(
                                    padding: const EdgeInsets.symmetric(horizontal: 4.0),
                                    child: Text(
                                      item.name,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      textAlign: TextAlign.center,
                                      style: SystemTheme.techStyle(fontSize: 7, color: rarityColor),
                                    ),
                                  )
                                ],
                              ),
                            ),
                          );
                        },
                      ),
              ],
            ),
          ),
          bottomNavigationBar: _buildBottomNav(context),
        );
      },
    );
  }

  // Equipment Slot renderer
  Widget _buildEquippedSlot(BuildContext context, SystemService system, String slot, String? itemId) {
    bool hasItem = itemId != null && itemId.isNotEmpty;
    SystemItem? item = hasItem ? PlayerModel.itemRegistry[itemId] : null;
    Color rarityColor = hasItem ? _getRarityColor(item!.rarity) : Colors.white12;

    return GestureDetector(
      onTap: () {
        if (hasItem) {
          _showItemDetailCard(context, system, item!);
        }
      },
      child: Column(
        children: [
          Container(
            width: 50,
            height: 50,
            decoration: SystemTheme.glassPanel(
              borderColor: rarityColor,
              bgColor: hasItem ? SystemTheme.panelBg : Colors.black26,
            ),
            child: Center(
              child: Icon(
                hasItem ? _getSlotIcon(item!.type) : _getSlotIcon(slot),
                color: hasItem ? rarityColor : Colors.white24,
                size: 24,
              ),
            ),
          ),
          const SizedBox(height: 4),
          Text(slot.toUpperCase(), style: SystemTheme.techStyle(fontSize: 8, color: Colors.white70)),
        ],
      ),
    );
  }

  IconData _getSlotIcon(String type) {
    switch (type) {
      case 'Head': return Icons.face;
      case 'Chest': return Icons.shield;
      case 'Weapon': return Icons.colorize; // Dagger design icon
      case 'Ring': return Icons.adjust;
      case 'Necklace': return Icons.brightness_low;
      case 'Consumable': return Icons.science;
      default: return Icons.help;
    }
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
          _buildNavItem(context, Icons.backpack, "INVENTORY", active: true, onTap: () {}),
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

  // Modal display for single item card details
  void _showItemDetailCard(BuildContext context, SystemService system, SystemItem item) {
    final player = system.player!;
    bool isEquipped = player.equippedGear.values.contains(item.id);
    bool isConsumable = item.type == 'Consumable';
    Color rarityColor = _getRarityColor(item.rarity);

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: SystemTheme.primaryDark,
          shape: RoundedRectangleBorder(
            side: BorderSide(color: rarityColor.withOpacity(0.5)),
            borderRadius: BorderRadius.circular(8),
          ),
          title: Text(item.name.toUpperCase(), style: SystemTheme.techStyle(fontSize: 16, color: rarityColor, glow: true)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  border: Border.all(color: rarityColor),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(item.rarity.toUpperCase(), style: SystemTheme.techStyle(fontSize: 9, color: rarityColor)),
              ),
              const SizedBox(height: 12),
              Text(item.description, style: SystemTheme.bodyStyle(fontSize: 12, color: Colors.white70)),
              const Divider(color: Colors.white12, height: 20),
              
              // Attribute list boosts
              if (item.strBoost > 0) _buildStatLine("STRENGTH (STR)", item.strBoost),
              if (item.agiBoost > 0) _buildStatLine("AGILITY (AGI)", item.agiBoost),
              if (item.vitBoost > 0) _buildStatLine("VITALITY (VIT)", item.vitBoost),
              if (item.intBoost > 0) _buildStatLine("INTELLIGENCE (INT)", item.intBoost),
              if (item.senBoost > 0) _buildStatLine("SENSORY (SEN)", item.senBoost),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text("CLOSE", style: SystemTheme.techStyle(fontSize: 12, color: Colors.white60)),
            ),
            if (isConsumable)
              ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: SystemTheme.primaryGlow, foregroundColor: Colors.black),
                onPressed: () {
                  system.useConsumable(item.id);
                  Navigator.pop(context);
                },
                child: Text("DRINK / USE", style: SystemTheme.techStyle(fontSize: 12, color: Colors.black)),
              )
            else
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: isEquipped ? SystemTheme.dangerGlow : SystemTheme.successGlow,
                  foregroundColor: Colors.black,
                ),
                onPressed: () {
                  system.equipGear(item.type, item.id);
                  Navigator.pop(context);
                },
                child: Text(isEquipped ? "UNEQUIP" : "EQUIP", style: SystemTheme.techStyle(fontSize: 12, color: Colors.black)),
              )
          ],
        );
      },
    );
  }

  Widget _buildStatLine(String label, int val) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: SystemTheme.techStyle(fontSize: 10, color: Colors.white60)),
          Text("+$val", style: SystemTheme.techStyle(fontSize: 11, color: SystemTheme.primaryGlow, fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }
}
