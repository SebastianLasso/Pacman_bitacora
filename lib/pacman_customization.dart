import 'package:flutter/material.dart';

import 'skills_progress_storage.dart';

/// Colores desbloqueables para personalizar el cuerpo de Pac-Man.
enum PacmanColorSkin {
  classic(
    label: 'Clásico',
    highlight: Color(0xFFFFF9C4),
    main: Colors.yellow,
    shadow: Color(0xFFFFA000),
    requirementText: 'Disponible desde el inicio',
    requiredCorrect: 0,
    requiredMissions: 0,
  ),
  christmasRed(
    label: 'Rojo Navidad',
    highlight: Color(0xFFFFCDD2),
    main: Color(0xFFE53935),
    shadow: Color(0xFFB71C1C),
    requirementText: 'Acierta 1 reto de fruta',
    requiredCorrect: 1,
    requiredMissions: 0,
  ),
  frostCyan(
    label: 'Hielo Neón',
    highlight: Color(0xFFE0F7FA),
    main: Color(0xFF00E5FF),
    shadow: Color(0xFF00838F),
    requirementText: 'Acierta 3 retos de fruta',
    requiredCorrect: 3,
    requiredMissions: 0,
  ),
  emeraldTree(
    label: 'Pino Esmeralda',
    highlight: Color(0xFFC8E6C9),
    main: Color(0xFF00E676),
    shadow: Color(0xFF1B5E20),
    requirementText: 'Acierta 5 retos de fruta',
    requiredCorrect: 5,
    requiredMissions: 0,
  ),
  galaxyPurple(
    label: 'Galaxia',
    highlight: Color(0xFFF3E5F5),
    main: Color(0xFFE040FB),
    shadow: Color(0xFF6A1B9A),
    requirementText: 'Completa 1 misión en partida',
    requiredCorrect: 0,
    requiredMissions: 1,
  ),
  royalGold(
    label: 'Oro Navideño',
    highlight: Color(0xFFFFFDE7),
    main: Color(0xFFFFD740),
    shadow: Color(0xFFFF6F00),
    requirementText: 'Completa 2 misiones o acierta 8 retos',
    requiredCorrect: 8,
    requiredMissions: 2,
    eitherOr: true,
  );

  final String label;
  final Color highlight;
  final Color main;
  final Color shadow;
  final String requirementText;
  final int requiredCorrect;
  final int requiredMissions;
  final bool eitherOr;

  const PacmanColorSkin({
    required this.label,
    required this.highlight,
    required this.main,
    required this.shadow,
    required this.requirementText,
    required this.requiredCorrect,
    required this.requiredMissions,
    this.eitherOr = false,
  });
}

/// Sombreros desbloqueables para Pac-Man.
enum PacmanHat {
  none(
    label: 'Sin sombrero',
    icon: Icons.block_rounded,
    accent: Colors.white54,
    requirementText: 'Disponible desde el inicio',
    requiredCorrect: 0,
    requiredMissions: 0,
  ),
  santaHat(
    label: 'Gorro Navidad',
    icon: Icons.ac_unit_rounded,
    accent: Colors.redAccent,
    requirementText: 'Acierta 1 reto de fruta',
    requiredCorrect: 1,
    requiredMissions: 0,
  ),
  elfHat(
    label: 'Gorro Duende',
    icon: Icons.park_rounded,
    accent: Colors.greenAccent,
    requirementText: 'Acierta 2 retos de fruta',
    requiredCorrect: 2,
    requiredMissions: 0,
  ),
  reindeerAntlers(
    label: 'Cuernos Reno',
    icon: Icons.auto_awesome_rounded,
    accent: Color(0xFFFFB74D),
    requirementText: 'Acierta 4 retos de fruta',
    requiredCorrect: 4,
    requiredMissions: 0,
  ),
  topHat(
    label: 'Sombrero Copa',
    icon: Icons.celebration_rounded,
    accent: Colors.cyanAccent,
    requirementText: 'Completa 1 misión en partida',
    requiredCorrect: 0,
    requiredMissions: 1,
  ),
  royalCrown(
    label: 'Corona Real',
    icon: Icons.workspace_premium_rounded,
    accent: Colors.amberAccent,
    requirementText: 'Completa 2 misiones o domina 1 habilidad',
    requiredCorrect: 0,
    requiredMissions: 2,
    requiresMasteredSkillOrMissions: true,
  );

  final String label;
  final IconData icon;
  final Color accent;
  final String requirementText;
  final int requiredCorrect;
  final int requiredMissions;
  final bool requiresMasteredSkillOrMissions;

  const PacmanHat({
    required this.label,
    required this.icon,
    required this.accent,
    required this.requirementText,
    required this.requiredCorrect,
    required this.requiredMissions,
    this.requiresMasteredSkillOrMissions = false,
  });
}

/// Máscaras y accesorios faciales desbloqueables para Pac-Man.
enum PacmanMask {
  none(
    label: 'Sin máscara',
    icon: Icons.block_rounded,
    accent: Colors.white54,
    requirementText: 'Disponible desde el inicio',
    requiredCorrect: 0,
    requiredMissions: 0,
  ),
  heroMask(
    label: 'Antifaz Héroe',
    icon: Icons.masks_rounded,
    accent: Colors.cyanAccent,
    requirementText: 'Acierta 2 retos de fruta',
    requiredCorrect: 2,
    requiredMissions: 0,
  ),
  starShades(
    label: 'Gafas Estrella',
    icon: Icons.visibility_rounded,
    accent: Colors.amberAccent,
    requirementText: 'Acierta 3 retos de fruta',
    requiredCorrect: 3,
    requiredMissions: 0,
  ),
  santaBeard(
    label: 'Barba Santa',
    icon: Icons.snowing,
    accent: Colors.white,
    requirementText: 'Acierta 4 retos de fruta',
    requiredCorrect: 4,
    requiredMissions: 0,
  ),
  cyberVisor(
    label: 'Visor Ciber',
    icon: Icons.smart_toy_rounded,
    accent: Colors.pinkAccent,
    requirementText: 'Completa 1 misión en partida',
    requiredCorrect: 0,
    requiredMissions: 1,
  ),
  ninjaBand(
    label: 'Cinta Ninja',
    icon: Icons.flash_on_rounded,
    accent: Colors.redAccent,
    requirementText: 'Acierta 6 retos de fruta',
    requiredCorrect: 6,
    requiredMissions: 0,
  );

  final String label;
  final IconData icon;
  final Color accent;
  final String requirementText;
  final int requiredCorrect;
  final int requiredMissions;

  const PacmanMask({
    required this.label,
    required this.icon,
    required this.accent,
    required this.requirementText,
    required this.requiredCorrect,
    required this.requiredMissions,
  });
}

/// Temas visuales del laberinto (Navidad activo por defecto).
enum MazeTheme {
  christmas(
    label: 'Navidad 🎄',
    description: 'Nieve, luces festivas y fantasmas con gorro de Navidad',
    wallColor: Color(0xFF14532D),
    wallBorderColor: Color(0xFFEF5350),
    accentColor: Color(0xFFFFD54F),
    backgroundColor: Color(0xFF040D1A),
    dotColor: Color(0xFFFFF176),
    festiveSnow: true,
    ghostSantaHats: true,
    requirementText: 'Edición especial de Navidad',
    requiredCorrect: 0,
    requiredMissions: 0,
  ),
  classic(
    label: 'Arcade Azul',
    description: 'El laberinto clásico de neón azul',
    wallColor: Color(0xFF1565C0),
    wallBorderColor: Color(0xFF42A5F5),
    accentColor: Colors.cyanAccent,
    backgroundColor: Colors.black,
    dotColor: Colors.yellow,
    festiveSnow: false,
    ghostSantaHats: true,
    requirementText: 'Acierta 1 reto de fruta',
    requiredCorrect: 1,
    requiredMissions: 0,
  ),
  galaxy(
    label: 'Galaxia Neón',
    description: 'Laberinto cósmico púrpura y estrellas',
    wallColor: Color(0xFF4A148C),
    wallBorderColor: Color(0xFFE040FB),
    accentColor: Colors.pinkAccent,
    backgroundColor: Color(0xFF070414),
    dotColor: Color(0xFFFFF59D),
    festiveSnow: true,
    ghostSantaHats: true,
    requirementText: 'Acierta 3 retos de fruta',
    requiredCorrect: 3,
    requiredMissions: 0,
  ),
  royalWinter(
    label: 'Palacio Polar',
    description: 'Hielo cristalino, oro y nieve brillante',
    wallColor: Color(0xFF0D47A1),
    wallBorderColor: Color(0xFF80D8FF),
    accentColor: Color(0xFFFFD740),
    backgroundColor: Color(0xFF030B17),
    dotColor: Colors.amberAccent,
    festiveSnow: true,
    ghostSantaHats: true,
    requirementText: 'Completa 2 misiones en partida',
    requiredCorrect: 0,
    requiredMissions: 2,
  );

  final String label;
  final String description;
  final Color wallColor;
  final Color wallBorderColor;
  final Color accentColor;
  final Color backgroundColor;
  final Color dotColor;
  final bool festiveSnow;
  final bool ghostSantaHats;
  final String requirementText;
  final int requiredCorrect;
  final int requiredMissions;

  const MazeTheme({
    required this.label,
    required this.description,
    required this.wallColor,
    required this.wallBorderColor,
    required this.accentColor,
    required this.backgroundColor,
    required this.dotColor,
    required this.festiveSnow,
    required this.ghostSantaHats,
    required this.requirementText,
    required this.requiredCorrect,
    required this.requiredMissions,
  });
}

/// Estadísticas acumuladas de la sesión actual para premios y diploma.
class SessionStats {
  SessionStats._();

  static int highestLevel = 1;
  static int totalGhostsCaught = 0;
  static int totalPortalsUsed = 0;
  static int totalMissionsCompleted = 0;
  static int bestQuizStreak = 0;

  static void recordLevel(int level) {
    if (level > highestLevel) highestLevel = level;
  }

  static void recordGhostCaught() {
    totalGhostsCaught++;
  }

  static void recordPortalUsed() {
    totalPortalsUsed++;
  }

  static void recordMissionCompleted() {
    totalMissionsCompleted++;
  }

  static void recordQuizStreak(int streak) {
    if (streak > bestQuizStreak) bestQuizStreak = streak;
  }

  static void resetAll() {
    highestLevel = 1;
    totalGhostsCaught = 0;
    totalPortalsUsed = 0;
    totalMissionsCompleted = 0;
    bestQuizStreak = 0;
  }
}

/// Notificación de un artículo recién desbloqueado al cumplir retos o misiones.
class UnlockedReward {
  final String category;
  final String name;
  final IconData icon;
  final Color color;

  const UnlockedReward({
    required this.category,
    required this.name,
    required this.icon,
    required this.color,
  });
}

/// Administra la personalización equipada y los artículos desbloqueados como
/// recompensa exclusiva por responder bien los retos y cumplir misiones.
class PacmanCustomization {
  PacmanCustomization._();

  static final ValueNotifier<int> notifier = ValueNotifier<int>(0);

  static PacmanColorSkin selectedColor = PacmanColorSkin.classic;
  static PacmanHat selectedHat = PacmanHat.none;
  static PacmanMask selectedMask = PacmanMask.none;
  static MazeTheme selectedTheme = MazeTheme.christmas;
  static bool hasUnseenReward = false;

  static final Set<String> _announcedIds = {};

  static void markRewardsSeen() {
    if (!hasUnseenReward) return;
    hasUnseenReward = false;
    notifier.value++;
  }

  static int get _correct => SkillsProgressStorage.totalCorrect;
  static int get _missions => SessionStats.totalMissionsCompleted;
  static int get _mastered => SkillsProgressStorage.masteredSkillsCount;

  static bool isColorUnlocked(PacmanColorSkin skin) {
    if (skin.requiredCorrect == 0 && skin.requiredMissions == 0) return true;
    if (skin.eitherOr) {
      return _correct >= skin.requiredCorrect ||
          _missions >= skin.requiredMissions;
    }
    return _correct >= skin.requiredCorrect &&
        _missions >= skin.requiredMissions;
  }

  static bool isHatUnlocked(PacmanHat hat) {
    if (hat.requiredCorrect == 0 && hat.requiredMissions == 0) return true;
    if (hat.requiresMasteredSkillOrMissions) {
      return _missions >= hat.requiredMissions || _mastered >= 1;
    }
    return _correct >= hat.requiredCorrect &&
        _missions >= hat.requiredMissions;
  }

  static bool isMaskUnlocked(PacmanMask mask) {
    if (mask.requiredCorrect == 0 && mask.requiredMissions == 0) return true;
    return _correct >= mask.requiredCorrect &&
        _missions >= mask.requiredMissions;
  }

  static bool isThemeUnlocked(MazeTheme theme) {
    if (theme.requiredCorrect == 0 && theme.requiredMissions == 0) return true;
    return _correct >= theme.requiredCorrect &&
        _missions >= theme.requiredMissions;
  }

  static bool _isRewardItem(int requiredCorrect, int requiredMissions) =>
      requiredCorrect > 0 || requiredMissions > 0;

  /// Total de premios reales desbloqueables (sin contar el estilo base inicial).
  static int get totalUnlockableItems =>
      PacmanColorSkin.values
          .where((c) => _isRewardItem(c.requiredCorrect, c.requiredMissions))
          .length +
      PacmanHat.values
          .where((h) => _isRewardItem(h.requiredCorrect, h.requiredMissions))
          .length +
      PacmanMask.values
          .where((m) => _isRewardItem(m.requiredCorrect, m.requiredMissions))
          .length +
      MazeTheme.values
          .where((t) => _isRewardItem(t.requiredCorrect, t.requiredMissions))
          .length;

  /// Cantidad de premios ganados hasta ahora (arranca estrictamente en 0).
  static int get unlockedItemsCount {
    int count = 0;
    for (final c in PacmanColorSkin.values) {
      if (_isRewardItem(c.requiredCorrect, c.requiredMissions) &&
          isColorUnlocked(c)) {
        count++;
      }
    }
    for (final h in PacmanHat.values) {
      if (_isRewardItem(h.requiredCorrect, h.requiredMissions) &&
          isHatUnlocked(h)) {
        count++;
      }
    }
    for (final m in PacmanMask.values) {
      if (_isRewardItem(m.requiredCorrect, m.requiredMissions) &&
          isMaskUnlocked(m)) {
        count++;
      }
    }
    for (final t in MazeTheme.values) {
      if (_isRewardItem(t.requiredCorrect, t.requiredMissions) &&
          isThemeUnlocked(t)) {
        count++;
      }
    }
    return count;
  }

  /// Equipa el color solo si está desbloqueado. Devuelve `true` si se aplicó.
  static bool equipColor(PacmanColorSkin skin) {
    if (!isColorUnlocked(skin)) return false;
    selectedColor = skin;
    notifier.value++;
    return true;
  }

  /// Equipa el sombrero solo si está desbloqueado.
  static bool equipHat(PacmanHat hat) {
    if (!isHatUnlocked(hat)) return false;
    selectedHat = hat;
    notifier.value++;
    return true;
  }

  /// Equipa la máscara solo si está desbloqueada.
  static bool equipMask(PacmanMask mask) {
    if (!isMaskUnlocked(mask)) return false;
    selectedMask = mask;
    notifier.value++;
    return true;
  }

  /// Equipa el tema de laberinto solo si está desbloqueado.
  static bool equipTheme(MazeTheme theme) {
    if (!isThemeUnlocked(theme)) return false;
    selectedTheme = theme;
    notifier.value++;
    return true;
  }

  /// Revisa si con los aciertos o misiones más recientes se desbloquearon
  /// artículos nuevos y devuelve la lista de premios recién ganados.
  static List<UnlockedReward> collectNewlyUnlockedRewards() {
    final newlyUnlocked = <UnlockedReward>[];

    for (final c in PacmanColorSkin.values) {
      if (c.requiredCorrect == 0 && c.requiredMissions == 0) continue;
      final id = 'color_${c.name}';
      if (isColorUnlocked(c) && _announcedIds.add(id)) {
        newlyUnlocked.add(
          UnlockedReward(
            category: 'Color desbloqueado',
            name: c.label,
            icon: Icons.palette_rounded,
            color: c.main,
          ),
        );
      }
    }
    for (final h in PacmanHat.values) {
      if (h.requiredCorrect == 0 && h.requiredMissions == 0) continue;
      final id = 'hat_${h.name}';
      if (isHatUnlocked(h) && _announcedIds.add(id)) {
        newlyUnlocked.add(
          UnlockedReward(
            category: 'Sombrero desbloqueado',
            name: h.label,
            icon: h.icon,
            color: h.accent,
          ),
        );
      }
    }
    for (final m in PacmanMask.values) {
      if (m.requiredCorrect == 0 && m.requiredMissions == 0) continue;
      final id = 'mask_${m.name}';
      if (isMaskUnlocked(m) && _announcedIds.add(id)) {
        newlyUnlocked.add(
          UnlockedReward(
            category: 'Máscara desbloqueada',
            name: m.label,
            icon: m.icon,
            color: m.accent,
          ),
        );
      }
    }
    for (final t in MazeTheme.values) {
      if (t.requiredCorrect == 0 && t.requiredMissions == 0) continue;
      final id = 'theme_${t.name}';
      if (isThemeUnlocked(t) && _announcedIds.add(id)) {
        newlyUnlocked.add(
          UnlockedReward(
            category: 'Tema desbloqueado',
            name: t.label,
            icon: Icons.landscape_rounded,
            color: t.accentColor,
          ),
        );
      }
    }

    if (newlyUnlocked.isNotEmpty) {
      hasUnseenReward = true;
      notifier.value++;
    }
    return newlyUnlocked;
  }

  static void resetAll() {
    selectedColor = PacmanColorSkin.classic;
    selectedHat = PacmanHat.none;
    selectedMask = PacmanMask.none;
    selectedTheme = MazeTheme.christmas;
    hasUnseenReward = false;
    _announcedIds.clear();
    notifier.value++;
  }
}
