class PlayerModel {
  final String uid;
  final String name;
  final int level;
  final int exp;
  final int gold;
  final int statPoints;
  final int fatigue;
  
  // Base Attributes
  final int baseStrength;
  final int baseAgility;
  final int baseVitality;
  final int baseIntelligence;
  final int baseSensory;

  // Title System
  final String equippedTitle;
  final List<String> unlockedTitles;

  // Equipment Map: { 'Head': 'item_id', 'Chest': 'item_id', 'Weapon': 'item_id', 'Ring': 'item_id', 'Necklace': 'item_id' }
  final Map<String, String> equippedGear;
  final List<String> inventory; // List of item_id

  // Daily Tracking
  final String lastCheckedDate; // YYYY-MM-DD
  final Map<String, dynamic> dailyWorkoutExercises; // { 'exercises': [...], 'completed': false, 'sideQuest': {...} }
  final bool penaltyActive;
  final Map<String, dynamic> penaltyQuest; // { 'task': '50 Burpees', 'timeLimitMinutes': 15, 'completed': false }
  final String dynamicGreeting;

  PlayerModel({
    required this.uid,
    this.name = "Adnaan",
    this.level = 1,
    this.exp = 0,
    this.gold = 100, // Initial gold
    this.statPoints = 0,
    this.fatigue = 0,
    this.baseStrength = 10,
    this.baseAgility = 10,
    this.baseVitality = 10,
    this.baseIntelligence = 10,
    this.baseSensory = 10,
    this.equippedTitle = "None",
    this.unlockedTitles = const ["None"],
    this.equippedGear = const {
      'Head': '',
      'Chest': '',
      'Weapon': '',
      'Ring': '',
      'Necklace': '',
    },
    this.inventory = const [],
    this.lastCheckedDate = "",
    this.dailyWorkoutExercises = const {},
    this.penaltyActive = false,
    this.penaltyQuest = const {},
    this.dynamicGreeting = "Player Adnaan, welcome back. The System awaits your compliance.",
  });

  // Exp requirement formula
  int get nextLevelExp => level * level * 100;

  // Static Item Registry containing stat modifications
  static final Map<String, SystemItem> itemRegistry = {
    'kasaka_fang': SystemItem(
      id: 'kasaka_fang',
      name: "Kasaka's Venom Fang",
      type: 'Weapon',
      description: "A dagger crafted from the venom fang of the Great Serpent Kasaka. Grants immense power.",
      price: 1500,
      strBoost: 15,
      rarity: 'Rare',
    ),
    'knight_killer': SystemItem(
      id: 'knight_killer',
      name: "Knight Killer",
      type: 'Weapon',
      description: "A sturdy, saw-toothed dagger designed to tear through heavy steel plates.",
      price: 2500,
      strBoost: 25,
      rarity: 'Epic',
    ),
    'kamish_wrath': SystemItem(
      id: 'kamish_wrath',
      name: "Kamish's Wrath",
      type: 'Weapon',
      description: "The ultimate short sword forged from the dragon Kamish's sharpest tooth.",
      price: 15000,
      strBoost: 100,
      rarity: 'Legendary',
    ),
    'knight_chest': SystemItem(
      id: 'knight_chest',
      name: "High Knight's Chestplate",
      type: 'Chest',
      description: "A gleaming iron breastplate drops from High Commander guards. Reduces fatigue build-up.",
      price: 1200,
      vitBoost: 20,
      rarity: 'Rare',
    ),
    'igris_helm': SystemItem(
      id: 'igris_helm',
      name: "Red Knight's Helmet",
      type: 'Head',
      description: "Defeat Blood-Red Commander Igris to secure this majestic plume helmet.",
      price: 4000,
      vitBoost: 30,
      agiBoost: 20,
      rarity: 'Epic',
    ),
    'monarch_ring': SystemItem(
      id: 'monarch_ring',
      name: "Demon Monarch's Ring",
      type: 'Ring',
      description: "A dark band carrying the essence of Baran. Extends sensory limits.",
      price: 3000,
      intBoost: 15,
      senBoost: 15,
      rarity: 'Epic',
    ),
    'monarch_earring': SystemItem(
      id: 'monarch_earring',
      name: "Demon Monarch's Earring",
      type: 'Necklace', // Fits necklace slot in our UI
      description: "A blood-red accessory that pulses with demonic energy.",
      price: 3000,
      vitBoost: 15,
      intBoost: 15,
      rarity: 'Epic',
    ),
    'monarch_necklace': SystemItem(
      id: 'monarch_necklace',
      name: "Demon Monarch's Necklace",
      type: 'Necklace',
      description: "Completes the set. Radiates absolute authority.",
      price: 3500,
      agiBoost: 15,
      senBoost: 15,
      rarity: 'Epic',
    ),
    'kasaka_gland': SystemItem(
      id: 'kasaka_gland',
      name: "Kasaka's Venom Gland",
      type: 'Consumable',
      description: "Drink to gain permanent physical defense (+15% dmg reduction) but permanently -10 STR (Immunity purges side effect if Kandiaru passive is unlocked!).",
      price: 800,
      rarity: 'Rare',
    ),
    'hp_elixir': SystemItem(
      id: 'hp_elixir',
      name: "Full HP Recovery Elixir",
      type: 'Consumable',
      description: "Instantly restores all health points to maximum.",
      price: 200,
      rarity: 'Common',
    ),
    'stamina_juice': SystemItem(
      id: 'stamina_juice',
      name: "Stamina Restoration Juice",
      type: 'Consumable',
      description: "Clears current fatigue level back to 0.",
      price: 300,
      rarity: 'Common',
    )
  };

  // Title Boosts Calculations
  int get titleStrengthBoost {
    switch (equippedTitle) {
      case "Wolf Slayer": return 10;
      case "Shadow Monarch": return 20;
      default: return 0;
    }
  }

  int get titleAgilityBoost {
    switch (equippedTitle) {
      case "Shadow Monarch": return 20;
      default: return 0;
    }
  }

  int get titleVitalityBoost {
    switch (equippedTitle) {
      case "One Who Overcame Adversity": return 15;
      case "Shadow Monarch": return 20;
      default: return 0;
    }
  }

  int get titleIntelligenceBoost {
    switch (equippedTitle) {
      case "Demon Slayer": return 15;
      case "Shadow Monarch": return 20;
      default: return 0;
    }
  }

  int get titleSensoryBoost {
    switch (equippedTitle) {
      case "Shadow Monarch": return 20;
      default: return 0;
    }
  }

  // Gear Boosts Calculations
  int _getGearBoost(int Function(SystemItem item) selector) {
    int total = 0;
    equippedGear.forEach((slot, itemId) {
      if (itemId.isNotEmpty && itemRegistry.containsKey(itemId)) {
        total += selector(itemRegistry[itemId]!);
      }
    });
    return total;
  }

  // Set Bonus: Demon Monarch items (ring, earring, necklace)
  bool get hasMonarchSet {
    final ring = equippedGear['Ring'] == 'monarch_ring';
    final necklace = equippedGear['Necklace'] == 'monarch_necklace';
    return ring && necklace;
  }

  int get monarchSetBonus => hasMonarchSet ? 30 : 0;

  // Total Dynamically Calculated Attributes
  int get strength => baseStrength + titleStrengthBoost + _getGearBoost((i) => i.strBoost) + monarchSetBonus;
  int get agility => baseAgility + titleAgilityBoost + _getGearBoost((i) => i.agiBoost) + monarchSetBonus;
  int get vitality => baseVitality + titleVitalityBoost + _getGearBoost((i) => i.vitBoost) + monarchSetBonus;
  int get intelligence => baseIntelligence + titleIntelligenceBoost + _getGearBoost((i) => i.intBoost) + monarchSetBonus;
  int get sensory => baseSensory + titleSensoryBoost + _getGearBoost((i) => i.senBoost) + monarchSetBonus;

  // HP and MP formulas based on stats and level
  int get maxHp => (vitality * 15) + (level * 50);
  int get maxMp => (intelligence * 12) + (level * 30);

  // Map Serialization
  Map<String, dynamic> toMap() {
    return {
      'uid': uid,
      'name': name,
      'level': level,
      'exp': exp,
      'gold': gold,
      'statPoints': statPoints,
      'fatigue': fatigue,
      'baseStrength': baseStrength,
      'baseAgility': baseAgility,
      'baseVitality': baseVitality,
      'baseIntelligence': baseIntelligence,
      'baseSensory': baseSensory,
      'equippedTitle': equippedTitle,
      'unlockedTitles': unlockedTitles,
      'equippedGear': equippedGear,
      'inventory': inventory,
      'lastCheckedDate': lastCheckedDate,
      'dailyWorkoutExercises': dailyWorkoutExercises,
      'penaltyActive': penaltyActive,
      'penaltyQuest': penaltyQuest,
      'dynamicGreeting': dynamicGreeting,
    };
  }

  factory PlayerModel.fromMap(Map<String, dynamic> map, String docUid) {
    return PlayerModel(
      uid: docUid,
      name: map['name'] ?? "Adnaan",
      level: map['level'] ?? 1,
      exp: map['exp'] ?? 0,
      gold: map['gold'] ?? 100,
      statPoints: map['statPoints'] ?? 0,
      fatigue: map['fatigue'] ?? 0,
      baseStrength: map['baseStrength'] ?? 10,
      baseAgility: map['baseAgility'] ?? 10,
      baseVitality: map['baseVitality'] ?? 10,
      baseIntelligence: map['baseIntelligence'] ?? 10,
      baseSensory: map['baseSensory'] ?? 10,
      equippedTitle: map['equippedTitle'] ?? "None",
      unlockedTitles: List<String>.from(map['unlockedTitles'] ?? ["None"]),
      equippedGear: Map<String, String>.from(map['equippedGear'] ?? {
        'Head': '',
        'Chest': '',
        'Weapon': '',
        'Ring': '',
        'Necklace': '',
      }),
      inventory: List<String>.from(map['inventory'] ?? []),
      lastCheckedDate: map['lastCheckedDate'] ?? "",
      dailyWorkoutExercises: Map<String, dynamic>.from(map['dailyWorkoutExercises'] ?? {}),
      penaltyActive: map['penaltyActive'] ?? false,
      penaltyQuest: Map<String, dynamic>.from(map['penaltyQuest'] ?? {}),
      dynamicGreeting: map['dynamicGreeting'] ?? "Player Adnaan, welcome back. The System awaits your compliance.",
    );
  }

  PlayerModel copyWith({
    String? name,
    int? level,
    int? exp,
    int? gold,
    int? statPoints,
    int? fatigue,
    int? baseStrength,
    int? baseAgility,
    int? baseVitality,
    int? baseIntelligence,
    int? baseSensory,
    String? equippedTitle,
    List<String>? unlockedTitles,
    Map<String, String>? equippedGear,
    List<String>? inventory,
    String? lastCheckedDate,
    Map<String, dynamic>? dailyWorkoutExercises,
    bool? penaltyActive,
    Map<String, dynamic>? penaltyQuest,
    String? dynamicGreeting,
  }) {
    return PlayerModel(
      uid: uid,
      name: name ?? this.name,
      level: level ?? this.level,
      exp: exp ?? this.exp,
      gold: gold ?? this.gold,
      statPoints: statPoints ?? this.statPoints,
      fatigue: fatigue ?? this.fatigue,
      baseStrength: baseStrength ?? this.baseStrength,
      baseAgility: baseAgility ?? this.baseAgility,
      baseVitality: baseVitality ?? this.baseVitality,
      baseIntelligence: baseIntelligence ?? this.baseIntelligence,
      baseSensory: baseSensory ?? this.baseSensory,
      equippedTitle: equippedTitle ?? this.equippedTitle,
      unlockedTitles: unlockedTitles ?? this.unlockedTitles,
      equippedGear: equippedGear ?? this.equippedGear,
      inventory: inventory ?? this.inventory,
      lastCheckedDate: lastCheckedDate ?? this.lastCheckedDate,
      dailyWorkoutExercises: dailyWorkoutExercises ?? this.dailyWorkoutExercises,
      penaltyActive: penaltyActive ?? this.penaltyActive,
      penaltyQuest: penaltyQuest ?? this.penaltyQuest,
      dynamicGreeting: dynamicGreeting ?? this.dynamicGreeting,
    );
  }
}

class SystemItem {
  final String id;
  final String name;
  final String type; // Weapon, Head, Chest, Ring, Necklace, Consumable
  final String description;
  final int price;
  final int strBoost;
  final int agiBoost;
  final int vitBoost;
  final int intBoost;
  final int senBoost;
  final String rarity; // Common, Rare, Epic, Legendary

  SystemItem({
    required this.id,
    required this.name,
    required this.type,
    required this.description,
    required this.price,
    this.strBoost = 0,
    this.agiBoost = 0,
    this.vitBoost = 0,
    this.intBoost = 0,
    this.senBoost = 0,
    required this.rarity,
  });
}
