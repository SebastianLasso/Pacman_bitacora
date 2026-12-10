import 'package:flutter/material.dart';

import 'app_settings.dart';
import 'haptics_manager.dart';
import 'pacman_avatar_painter.dart';
import 'pacman_customization.dart';
import 'skills_progress_storage.dart';

/// Taller interactivo donde el jugador equipa colores, sombreros, máscaras y
/// temas de laberinto desbloqueados exclusivamente al acertar retos y misiones.
class CustomizePacmanScreen extends StatefulWidget {
  const CustomizePacmanScreen({super.key});

  @override
  State<CustomizePacmanScreen> createState() => _CustomizePacmanScreenState();
}

class _CustomizePacmanScreenState extends State<CustomizePacmanScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _previewController;
  int _selectedTab = 0; // 0: Colores, 1: Sombreros, 2: Máscaras, 3: Laberinto

  @override
  void initState() {
    super.initState();
    PacmanCustomization.markRewardsSeen();
    _previewController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 650),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _previewController.dispose();
    super.dispose();
  }

  void _showLockedHint(String requirement) {
    HapticsManager.light();
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: const Color(0xFF132245),
          content: Row(
            children: [
              const Icon(Icons.lock_rounded, color: Colors.amberAccent, size: 18),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Premio bloqueado • $requirement',
                  style: const TextStyle(color: Colors.white, fontSize: 12.5),
                ),
              ),
            ],
          ),
          duration: const Duration(seconds: 2),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final highContrast = AppSettings.highContrast;
    final totalCorrect = SkillsProgressStorage.totalCorrect;
    final totalMissions = SessionStats.totalMissionsCompleted;
    final unlocked = PacmanCustomization.unlockedItemsCount;
    final totalItems = PacmanCustomization.totalUnlockableItems;

    return Scaffold(
      backgroundColor: highContrast ? Colors.black : const Color(0xFF050812),
      appBar: AppBar(
        backgroundColor: highContrast ? Colors.black : const Color(0xFF0B1429),
        foregroundColor: Colors.yellow,
        title: const Text(
          'Personalizar Pac-Man',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            // Vista previa en vivo del Pac-Man personalizado
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 10, 14, 8),
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: highContrast
                      ? Colors.black
                      : PacmanCustomization.selectedTheme.backgroundColor,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: PacmanCustomization.selectedTheme.wallBorderColor
                        .withAlpha(highContrast ? 255 : 200),
                    width: highContrast ? 2.4 : 1.8,
                  ),
                ),
                child: Row(
                  children: [
                    AnimatedBuilder(
                      animation: _previewController,
                      builder: (context, _) {
                        return PacmanAvatarPreview(
                          size: 92,
                          mouthOpen: _previewController.value,
                          colorSkin: PacmanCustomization.selectedColor,
                          hat: PacmanCustomization.selectedHat,
                          mask: PacmanCustomization.selectedMask,
                          highContrast: highContrast,
                          showSnowBackdrop:
                              PacmanCustomization.selectedTheme.festiveSnow &&
                              !highContrast,
                        );
                      },
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Premios: $unlocked/$totalItems',
                            style: const TextStyle(
                              color: Colors.amberAccent,
                              fontSize: 15,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            'Retos acertados: $totalCorrect • Misiones: $totalMissions',
                            style: TextStyle(
                              color: highContrast
                                  ? Colors.white
                                  : Colors.cyanAccent,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 5),
                          Text(
                            'Responde bien los retos de frutas y cumple misiones en partida para desbloquear todos los artículos.',
                            style: TextStyle(
                              color: highContrast
                                  ? Colors.white
                                  : Colors.white70,
                              fontSize: 11.5,
                              height: 1.28,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Pestañas de categorías
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: Row(
                children: [
                  _tabChip(0, 'Colores', Icons.palette_rounded, highContrast),
                  const SizedBox(width: 6),
                  _tabChip(1, 'Sombreros', Icons.ac_unit_rounded, highContrast),
                  const SizedBox(width: 6),
                  _tabChip(2, 'Máscaras', Icons.masks_rounded, highContrast),
                  const SizedBox(width: 6),
                  _tabChip(3, 'Mapa', Icons.park_rounded, highContrast),
                ],
              ),
            ),
            const SizedBox(height: 8),

            // Catálogo de artículos de la categoría activa
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(14, 2, 14, 18),
                children: _buildCategoryItems(highContrast),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _tabChip(int index, String label, IconData icon, bool highContrast) {
    final active = _selectedTab == index;
    return Expanded(
      child: InkWell(
        onTap: () {
          HapticsManager.selection();
          setState(() => _selectedTab = index);
        },
        borderRadius: BorderRadius.circular(12),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
          decoration: BoxDecoration(
            color: active
                ? Colors.yellow.withAlpha(38)
                : (highContrast
                      ? const Color(0xFF0A1020)
                      : const Color(0xFF101B35)),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: active
                  ? Colors.yellow
                  : (highContrast ? Colors.white54 : Colors.white24),
              width: active ? 1.8 : 1.0,
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: 17,
                color: active ? Colors.yellow : Colors.white70,
              ),
              const SizedBox(height: 2),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: active ? Colors.yellow : Colors.white,
                  fontSize: 10.5,
                  fontWeight: active ? FontWeight.w800 : FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _buildCategoryItems(bool highContrast) {
    switch (_selectedTab) {
      case 0:
        return [
          for (final skin in PacmanColorSkin.values)
            _buildItemTile(
              title: skin.label,
              subtitle: skin.requirementText,
              accent: skin.main,
              leading: CircleAvatar(
                radius: 17,
                backgroundColor: skin.main,
                child: CircleAvatar(radius: 6, backgroundColor: skin.highlight),
              ),
              unlocked: PacmanCustomization.isColorUnlocked(skin),
              equipped: PacmanCustomization.selectedColor == skin,
              highContrast: highContrast,
              onTap: () {
                if (PacmanCustomization.equipColor(skin)) {
                  HapticsManager.selection();
                  setState(() {});
                } else {
                  _showLockedHint(skin.requirementText);
                }
              },
            ),
        ];

      case 1:
        return [
          for (final hat in PacmanHat.values)
            _buildItemTile(
              title: hat.label,
              subtitle: hat.requirementText,
              accent: hat.accent,
              leading: CircleAvatar(
                radius: 17,
                backgroundColor: hat.accent.withAlpha(38),
                child: Icon(hat.icon, color: hat.accent, size: 20),
              ),
              unlocked: PacmanCustomization.isHatUnlocked(hat),
              equipped: PacmanCustomization.selectedHat == hat,
              highContrast: highContrast,
              onTap: () {
                if (PacmanCustomization.equipHat(hat)) {
                  HapticsManager.selection();
                  setState(() {});
                } else {
                  _showLockedHint(hat.requirementText);
                }
              },
            ),
        ];

      case 2:
        return [
          for (final mask in PacmanMask.values)
            _buildItemTile(
              title: mask.label,
              subtitle: mask.requirementText,
              accent: mask.accent,
              leading: CircleAvatar(
                radius: 17,
                backgroundColor: mask.accent.withAlpha(38),
                child: Icon(mask.icon, color: mask.accent, size: 20),
              ),
              unlocked: PacmanCustomization.isMaskUnlocked(mask),
              equipped: PacmanCustomization.selectedMask == mask,
              highContrast: highContrast,
              onTap: () {
                if (PacmanCustomization.equipMask(mask)) {
                  HapticsManager.selection();
                  setState(() {});
                } else {
                  _showLockedHint(mask.requirementText);
                }
              },
            ),
        ];

      default:
        return [
          for (final theme in MazeTheme.values)
            _buildItemTile(
              title: theme.label,
              subtitle:
                  '${theme.description} • ${theme.requirementText}',
              accent: theme.wallBorderColor,
              leading: Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: theme.wallColor,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: theme.wallBorderColor, width: 2),
                ),
                child: Icon(
                  theme == MazeTheme.christmas
                      ? Icons.park_rounded
                      : Icons.grid_view_rounded,
                  color: theme.accentColor,
                  size: 18,
                ),
              ),
              unlocked: PacmanCustomization.isThemeUnlocked(theme),
              equipped: PacmanCustomization.selectedTheme == theme,
              highContrast: highContrast,
              onTap: () {
                if (PacmanCustomization.equipTheme(theme)) {
                  HapticsManager.selection();
                  setState(() {});
                } else {
                  _showLockedHint(theme.requirementText);
                }
              },
            ),
        ];
    }
  }

  Widget _buildItemTile({
    required String title,
    required String subtitle,
    required Color accent,
    required Widget leading,
    required bool unlocked,
    required bool equipped,
    required bool highContrast,
    required VoidCallback onTap,
  }) {
    return Opacity(
      opacity: unlocked ? 1.0 : 0.62,
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        decoration: BoxDecoration(
          color: equipped
              ? accent.withAlpha(36)
              : (highContrast
                    ? const Color(0xFF0A1020)
                    : const Color(0xFF0F1B35)),
          borderRadius: BorderRadius.circular(15),
          border: Border.all(
            color: equipped
                ? Colors.yellow
                : (unlocked
                      ? accent.withAlpha(highContrast ? 220 : 110)
                      : Colors.white24),
            width: equipped ? 2.0 : 1.1,
          ),
        ),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(15),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Row(
              children: [
                leading,
                const SizedBox(width: 11),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 13.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        style: TextStyle(
                          color: unlocked
                              ? (highContrast ? Colors.white70 : Colors.white60)
                              : Colors.amberAccent,
                          fontSize: 11.2,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                if (equipped)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.yellow,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Text(
                      'Equipado',
                      style: TextStyle(
                        color: Color(0xFF07101F),
                        fontSize: 11,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  )
                else if (unlocked)
                  const Text(
                    'Usar',
                    style: TextStyle(
                      color: Colors.cyanAccent,
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                    ),
                  )
                else
                  const Icon(
                    Icons.lock_rounded,
                    color: Colors.amberAccent,
                    size: 20,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
