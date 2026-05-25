import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../models/player_model.dart';
import 'gemini_service.dart';
import 'notification_service.dart';

class SystemService extends ChangeNotifier {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final GeminiService _gemini = GeminiService();

  PlayerModel? _player;
  PlayerModel? get player => _player;

  bool _initialized = false;
  bool get initialized => _initialized;

  // Initialize service, silently login anonymously, and sync real-time profile
  Future<void> initialize() async {
    try {
      // Silent Anonymous Login
      UserCredential userCredential = await _auth.signInAnonymously();
      String uid = userCredential.user!.uid;

      // Sync Firestore Profile in real time (using persistent 'adnaan_profile' for session stability)
      _firestore.collection('users').doc('adnaan_profile').snapshots().listen((snapshot) {
        if (snapshot.exists) {
          _player = PlayerModel.fromMap(snapshot.data()!, 'adnaan_profile');
        } else {
          // Initialize default Player Profile
          _player = PlayerModel(uid: 'adnaan_profile', name: "Adnaan");
          _firestore.collection('users').doc('adnaan_profile').set(_player!.toMap());
        }
        _initialized = true;
        notifyListeners();
      }, onError: (e) {
        print("Firestore listener error: $e");
      });

      // Start the local daily reminders scheduler
      NotificationService().startDailyReminderScheduler();
    } catch (e) {
      print("System initialization error: $e");
      _initialized = true;
      notifyListeners();
    }
  }

  // Helper to regenerate the AI dynamic greeting in the background
  Future<void> refreshDynamicGreeting() async {
    if (_player == null) return;
    try {
      final greeting = await _gemini.generateDynamicGreeting(
        playerLevel: _player!.level,
        fatigue: _player!.fatigue,
        equippedTitle: _player!.equippedTitle,
      );
      _player = _player!.copyWith(dynamicGreeting: greeting);
      await _savePlayer();
    } catch (e) {
      print("Failed to refresh dynamic greeting: $e");
    }
  }

  // Helper to save current player state to Firestore
  Future<void> _savePlayer() async {
    if (_player == null) return;
    await _firestore.collection('users').doc('adnaan_profile').update(_player!.toMap());
    notifyListeners();
  }

  // Allocate a stat point to a base attribute
  Future<void> allocateStatPoint(String statName) async {
    if (_player == null || _player!.statPoints <= 0) return;

    int newPoints = _player!.statPoints - 1;
    int str = _player!.baseStrength;
    int agi = _player!.baseAgility;
    int vit = _player!.baseVitality;
    int intel = _player!.baseIntelligence;
    int sen = _player!.baseSensory;

    switch (statName) {
      case 'STR': str++; break;
      case 'AGI': agi++; break;
      case 'VIT': vit++; break;
      case 'INT': intel++; break;
      case 'SEN': sen++; break;
    }

    _player = _player!.copyWith(
      statPoints: newPoints,
      baseStrength: str,
      baseAgility: agi,
      baseVitality: vit,
      baseIntelligence: intel,
      baseSensory: sen,
    );

    await _savePlayer();
  }

  // Equip a title
  Future<void> equipTitle(String titleName) async {
    if (_player == null) return;
    _player = _player!.copyWith(equippedTitle: titleName);
    await _savePlayer();
    // Refresh greeting asynchronously in the background
    refreshDynamicGreeting();
  }

  // Toggle checklist item for daily workouts or side quests
  Future<void> toggleExerciseCompletion(int index) async {
    if (_player == null) return;

    Map<String, dynamic> currentQuest = Map<String, dynamic>.from(_player!.dailyWorkoutExercises);
    List<dynamic> exercises = List<dynamic>.from(currentQuest['exercises'] ?? []);
    
    if (index >= 0 && index < exercises.length) {
      exercises[index]['completed'] = !(exercises[index]['completed'] ?? false);
    }
    
    currentQuest['exercises'] = exercises;

    // Check if everything is completed
    bool allDone = exercises.every((e) => e['completed'] == true);
    currentQuest['completed'] = allDone;

    _player = _player!.copyWith(
      dailyWorkoutExercises: currentQuest,
      // If completed, decrease fatigue to 0 as Status Recovery!
      fatigue: allDone ? 0 : _player!.fatigue,
    );

    // If workout is newly completed, refresh dynamic greeting asynchronously
    if (allDone) {
      refreshDynamicGreeting();
    }

    // If successfully completed everything, grant reward
    if (allDone && !(currentQuest['rewardsClaimed'] ?? false)) {
      currentQuest['rewardsClaimed'] = true;
      
      // Earn gold, stat points (+3), and a random loot box item
      int goldReward = 500 + (_player!.level * 50);
      int statReward = _player!.statPoints + 3;
      int expReward = _player!.exp + 100 + (_player!.level * 20);
      
      // Check level up
      int newLevel = _player!.level;
      int newExp = expReward;
      int reqExp = newLevel * newLevel * 100;
      List<String> unlockedTitles = List<String>.from(_player!.unlockedTitles);
      
      if (newExp >= reqExp) {
        newExp -= reqExp;
        newLevel++;
        // Check dynamic title unlocks
        if (newLevel == 40 && !unlockedTitles.contains("Shadow Monarch")) {
          unlockedTitles.add("Shadow Monarch");
        }
      }

      // Add a dynamic random Loot Box item
      List<String> inventory = List<String>.from(_player!.inventory);
      List<String> itemsList = PlayerModel.itemRegistry.keys.where((k) => k != 'kamish_wrath').toList(); // exclude legendary
      String rewardItemId = itemsList[Random().nextInt(itemsList.length)];
      inventory.add(rewardItemId);

      // Check title unlock for workout consistency
      if (!unlockedTitles.contains("Wolf Slayer")) {
        unlockedTitles.add("Wolf Slayer");
      }

      _player = _player!.copyWith(
        gold: _player!.gold + goldReward,
        statPoints: statReward,
        exp: newExp,
        level: newLevel,
        unlockedTitles: unlockedTitles,
        inventory: inventory,
        dailyWorkoutExercises: currentQuest,
      );
    }

    await _savePlayer();
  }

  // Toggle side quest completion
  Future<void> toggleSideQuestCompletion() async {
    if (_player == null) return;
    
    Map<String, dynamic> currentQuest = Map<String, dynamic>.from(_player!.dailyWorkoutExercises);
    if (currentQuest.containsKey('sideQuest')) {
      Map<String, dynamic> sideQuest = Map<String, dynamic>.from(currentQuest['sideQuest']);
      sideQuest['completed'] = !(sideQuest['completed'] ?? false);
      currentQuest['sideQuest'] = sideQuest;

      _player = _player!.copyWith(dailyWorkoutExercises: currentQuest);

      // If completed side quest and not claimed, give reward
      if (sideQuest['completed'] == true && !(sideQuest['rewardsClaimed'] ?? false)) {
        sideQuest['rewardsClaimed'] = true;
        currentQuest['sideQuest'] = sideQuest;

        int goldReward = 300;
        List<String> inventory = List<String>.from(_player!.inventory);
        
        // Reward high quality items!
        List<String> rareItems = ['kasaka_fang', 'knight_chest', 'monarch_ring'];
        String rewarded = rareItems[Random().nextInt(rareItems.length)];
        inventory.add(rewarded);

        _player = _player!.copyWith(
          gold: _player!.gold + goldReward,
          inventory: inventory,
          dailyWorkoutExercises: currentQuest,
        );
      }
      await _savePlayer();
    }
  }

  // Trigger Penalty Zone (Force-fail quest)
  Future<void> triggerPenaltyZone(Map<String, dynamic> penaltyData) async {
    if (_player == null) return;
    
    List<String> unlockedTitles = List<String>.from(_player!.unlockedTitles);
    if (!unlockedTitles.contains("One Who Overcame Adversity")) {
      // Triggering/surviving penalties unlocks this title
      unlockedTitles.add("One Who Overcame Adversity");
    }

    _player = _player!.copyWith(
      penaltyActive: true,
      penaltyQuest: penaltyData,
      fatigue: 100, // max fatigue during penalty
      unlockedTitles: unlockedTitles,
    );
    await _savePlayer();
  }

  // Complete Penalty Zone survival workout
  Future<void> completePenaltyZone() async {
    if (_player == null) return;
    _player = _player!.copyWith(
      penaltyActive: false,
      penaltyQuest: {},
      fatigue: 0, // Cleared fatigue
      gold: _player!.gold + 200, // Small survival gold
    );
    await _savePlayer();
  }

  // Buy Item from shop
  Future<bool> buyItem(String itemId) async {
    if (_player == null) return false;
    if (!PlayerModel.itemRegistry.containsKey(itemId)) return false;

    SystemItem item = PlayerModel.itemRegistry[itemId]!;
    if (_player!.gold < item.price) return false; // Insufficient funds

    List<String> inventory = List<String>.from(_player!.inventory);
    inventory.add(itemId);

    _player = _player!.copyWith(
      gold: _player!.gold - item.price,
      inventory: inventory,
    );

    await _savePlayer();
    return true;
  }

  // Equip Gear
  Future<void> equipGear(String slot, String itemId) async {
    if (_player == null) return;

    Map<String, String> gear = Map<String, String>.from(_player!.equippedGear);
    
    // Unequip existing if match
    if (gear[slot] == itemId) {
      gear[slot] = '';
    } else {
      // Equip new
      gear[slot] = itemId;
    }

    _player = _player!.copyWith(equippedGear: gear);
    await _savePlayer();
  }

  // Use Consumable
  Future<void> useConsumable(String itemId) async {
    if (_player == null) return;
    if (!_player!.inventory.contains(itemId)) return;

    List<String> inventory = List<String>.from(_player!.inventory);
    inventory.remove(itemId); // Consume it!

    int fatigue = _player!.fatigue;
    int baseStr = _player!.baseStrength;

    if (itemId == 'stamina_juice') {
      fatigue = 0;
    } else if (itemId == 'kasaka_gland') {
      // Kasaka Venom Gland: -10 Strength but permanent damage shield,
      // but wait! Adnaan has Kandiaru's blessing, so the poison effect (-10 Strength) is immune!
      // In-universe lore: Jinwoo drank it, felt strength drop, but then "Kandiaru's Blessing" immediately cured it!
      // Let's implement this easter-egg!
      bool isImmune = true; // Player Adnaan always has Kandiaru's Blessing!
      if (!isImmune) {
        baseStr = max(5, baseStr - 10);
      }
      // Grants permanent defense/status in the profile!
    }

    _player = _player!.copyWith(
      inventory: inventory,
      fatigue: fatigue,
      baseStrength: baseStr,
    );

    await _savePlayer();
  }

  // Force reset daily status or reload workout exercises
  Future<void> syncDailyWorkout(Map<String, dynamic> newWorkout, String dateStr) async {
    if (_player == null) return;
    _player = _player!.copyWith(
      dailyWorkoutExercises: newWorkout,
      lastCheckedDate: dateStr,
    );
    await _savePlayer();

    // Trigger sudden side quest alert if a sideQuest was rolled
    if (newWorkout.containsKey('sideQuest') && newWorkout['sideQuest'] != null) {
      final Map<String, dynamic> sideQuest = Map<String, dynamic>.from(newWorkout['sideQuest']);
      final String title = sideQuest['title'] ?? "RARE CHALLENGE";
      final String desc = sideQuest['description'] ?? "A new gate has surfaced.";
      
      NotificationService().showNotification(
        title: "🚨 SUDDEN QUEST ACQUIRED",
        body: "$title: $desc",
        isWarning: true,
      );
    }

    // Refresh dynamic greeting for the new day
    refreshDynamicGreeting();
  }
}
