import 'dart:convert';
import 'package:google_generative_ai/google_generative_ai.dart';
import '../config/secrets.dart';

class GeminiService {
  // Restricted Gemini Developer API key from secrets config
  static const String _apiKey = SystemSecrets.geminiApiKey;
  
  // Dual-mode model declarations for API efficiency
  late final GenerativeModel _jsonModel;
  late final GenerativeModel _textModel;

  GeminiService() {
    // Initialize the highly optimized gemini-2.5-flash model for JSON parsing
    _jsonModel = GenerativeModel(
      model: 'gemini-2.5-flash',
      apiKey: _apiKey,
      generationConfig: GenerationConfig(responseMimeType: 'application/json'),
    );

    // Plain text model instance for dynamic UI greetings (low overhead)
    _textModel = GenerativeModel(
      model: 'gemini-2.5-flash',
      apiKey: _apiKey,
    );
  }

  // Generate either Workout Splits + Side Quests OR Active Recovery on rest days
  Future<Map<String, dynamic>> generateDailyQuestOrWorkout({
    required int playerLevel,
    required String dayOfWeek,
  }) async {
    final String cleanDay = dayOfWeek.toLowerCase();
    final bool isWorkoutDay = cleanDay == 'monday' || cleanDay == 'wednesday' || cleanDay == 'friday';
    
    // Determine the focus based on the day
    String defaultFocus = "";
    if (isWorkoutDay) {
      if (cleanDay == 'monday') defaultFocus = "Push Day (Chest, Shoulders, and Triceps)";
      if (cleanDay == 'wednesday') defaultFocus = "Pull Day (Back, Biceps, and Core)";
      if (cleanDay == 'friday') defaultFocus = "Leg Day (Quads, Hamstrings, Glutes, and Calves)";
    } else {
      defaultFocus = "Active Recovery (Mobility, Deep Stretching, and Joints)";
    }

    final String prompt = """
You are "The System" from Solo Leveling. Address the user directly as "Player Adnaan".
Generate a daily fitness quest tailored for Level $playerLevel on a $dayOfWeek.
The focus is: $defaultFocus.

Is it a workout day? $isWorkoutDay.

If isWorkoutDay is true:
- Generate exactly 4 bodyweight strength/conditioning exercises proven to work. Reps and sets should scale appropriately for a Level $playerLevel player (make it highly engaging, similar to standard Calisthenics/bodyweight splits).
- In the "description" key, write a concise, highly actionable description of HOW to perform the exercise with perfect form (e.g., body posture cues, range of motion, hand/feet placement, core engagement).
- Every workout day, there is a 10% chance to generate an additional "sideQuest". Since you are the AI, roll a 10% chance. If triggered, append a "sideQuest" block. The sideQuest should be a rare, fun, lore-filled physical challenge (e.g. "Courage of the Weak: Walk 5,000 steps or do 30 extra diamond push-ups to unlock a gold chest").

If isWorkoutDay is false:
- Generate 3 active recovery/stretching/light aerobic movements to help Player Adnaan recover from intense training splits. Reps/Times should be gentle (e.g., "Full Body Stretching - 15 Minutes", "Joint Mobility Flow - 10 Minutes").
- In the "description" key, write a concise, highly actionable description of HOW to perform the stretch or movement (e.g., body alignment, target muscles, deep breathing count, posture alignment cues).
- No sideQuest block should be generated.

Format the output strictly as a JSON object matching this schema:
{
  "isWorkoutDay": $isWorkoutDay,
  "splitFocus": "Focus description",
  "exercises": [
    {
      "name": "Exercise Name", 
      "target": "Sets x Reps or duration (e.g., 4 sets x 15 reps)", 
      "description": "Step-by-step calisthenics technique instruction on how to perform the exercise with perfect form.",
      "completed": false
    }
  ],
  "sideQuest": {
    "title": "Quest Title",
    "description": "Clear details of what Player Adnaan needs to do physically",
    "completed": false,
    "rewardsClaimed": false
  } // sideQuest key is OPTIONAL, only include if 10% chance rolled.
}

Return ONLY raw JSON. No markdown backticks, no comments, no explanation.
""";

    try {
      final content = [Content.text(prompt)];
      final response = await _jsonModel.generateContent(content);
      
      if (response.text != null && response.text!.isNotEmpty) {
        return jsonDecode(response.text!) as Map<String, dynamic>;
      }
    } catch (e) {
      print("Gemini generateDailyQuestOrWorkout failed: $e");
    }

    // Fallback static JSON in case of API failure
    return _getFallbackWorkout(isWorkoutDay, defaultFocus);
  }

  // Generate dynamic, scary, and creative punishments/centipede alerts for failures
  Future<Map<String, dynamic>> generateAIWarningPenalty({required int playerLevel}) async {
    final String prompt = """
You are "The System" from Solo Leveling. Player Adnaan has FAILED to complete the daily conditioning quest before 24:00 (midnight).
You are teleporting him immediately to the Penalty Zone (a desolate, dangerous desert filled with gargantuan Sand Centipedes) for survival.
Generate a terrifying, high-intensity bodyweight workout routine that acts as the "Survival Penalty Quest" he must log to survive the 4-hour desert trials.

Scale the repetitions and intensity to match Player Adnaan's Level $playerLevel. The punishment should feel incredibly tough but physically possible (e.g., "100 squats, 5 minutes plank, and 50 burpees").

Format the output strictly as a JSON object matching this schema:
{
  "task": "Plank for 3 minutes, perform 50 burpees, and 100 squats under a strict time limit",
  "timeLimitMinutes": 15,
  "centipedesCount": 5, // number of centipedes tracking him
  "completed": false
}

Return ONLY raw JSON. No markdown, no text.
""";

    try {
      final content = [Content.text(prompt)];
      final response = await _jsonModel.generateContent(content);
      
      if (response.text != null && response.text!.isNotEmpty) {
        return jsonDecode(response.text!) as Map<String, dynamic>;
      }
    } catch (e) {
      print("Gemini generateAIWarningPenalty failed: $e");
    }

    // Fallback static penalty
    return {
      "task": "Perform 4 minutes of planks, 60 burpees, and 100 deep squats to escape the centipedes.",
      "timeLimitMinutes": 20,
      "centipedesCount": 4,
      "completed": false
    };
  }

  // Generate dynamic greeting from "The System" based on player status (highly efficient)
  Future<String> generateDynamicGreeting({
    required int playerLevel,
    required int fatigue,
    required String equippedTitle,
  }) async {
    final String prompt = """
You are "The System" from Solo Leveling. Address the user directly as "Player Adnaan".
Write a short, cold, cybernetic, and highly immersive welcome greeting message for the HUD status screen based on their current status:
- Level: $playerLevel
- Fatigue: $fatigue/100
- Equipped Title: $equippedTitle

The message must be extremely short (1 to 2 sentences max) and sound like an administrative, holographic alert from The System (e.g., "Player Adnaan, your current level is 12. The vessel's muscular density is adapting. Proceed to the quest logs.").
Return ONLY the raw message string. No JSON, no markdown backticks, no comments, no explanation.
""";

    try {
      final content = [Content.text(prompt)];
      final response = await _textModel.generateContent(content);
      if (response.text != null && response.text!.isNotEmpty) {
        return response.text!.trim();
      }
    } catch (e) {
      print("Gemini generateDynamicGreeting failed: $e");
    }
    return "Player Adnaan, welcome back. The System awaits your compliance.";
  }

  // High quality fallback static JSON structures
  Map<String, dynamic> _getFallbackWorkout(bool isWorkoutDay, String focus) {
    if (isWorkoutDay) {
      return {
        "isWorkoutDay": true,
        "splitFocus": focus,
        "exercises": [
          {"name": "Standard Push-ups", "target": "4 sets x 20 reps", "description": "Keep elbows tucked in to target your chest and triceps.", "completed": false},
          {"name": "Bodyweight Squats", "target": "4 sets x 25 reps", "description": "Squat down deep until thighs are parallel to the floor.", "completed": false},
          {"name": "Lying Leg Raises", "target": "3 sets x 15 reps", "description": "Keep legs straight and raise them to engage lower abs.", "completed": false},
          {"name": "Plank Hold", "target": "3 sets x 60 seconds", "description": "Hold a rigid body alignment from head to heels.", "completed": false}
        ],
        "sideQuest": {
          "title": "Secret Dungeon Key Discovery",
          "description": "Perform an extra 3 sets of 15 Diamond Push-ups to unlock a gold item box.",
          "completed": false,
          "rewardsClaimed": false
        }
      };
    } else {
      return {
        "isWorkoutDay": false,
        "splitFocus": focus,
        "exercises": [
          {"name": "Full Body Deep Stretch", "target": "15 minutes", "description": "Focus on deep breathing and holding each joint stretch for 30s.", "completed": false},
          {"name": "Hip and Joint Mobility Flow", "target": "10 minutes", "description": "Perform slow, circular controls for ankles, hips, and shoulders.", "completed": false},
          {"name": "Active Recovery Walk", "target": "30 minutes brisk walk", "description": "Light walking to flush lactic acid and oxygenate tissue.", "completed": false}
        ]
      };
    }
  }
}
