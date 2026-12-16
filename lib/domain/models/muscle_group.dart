enum MovementCategory {
  upperPush,
  upperPull,
  lowerPush,
  lowerPull,
  lower,
  core,
}

class VolumeLandmark {
  final int mev;
  final int mavLow;
  final int mavHigh;
  final int mrv;

  const VolumeLandmark({
    required this.mev,
    required this.mavLow,
    required this.mavHigh,
    required this.mrv,
  });
}

enum MuscleGroup {
  chest(
    'Chest (Pectorals)',
    MovementCategory.upperPush,
    VolumeLandmark(mev: 8, mavLow: 12, mavHigh: 18, mrv: 22),
  ),
  lats(
    'Lats (Latissimus Dorsi)',
    MovementCategory.upperPull,
    VolumeLandmark(mev: 8, mavLow: 14, mavHigh: 20, mrv: 25),
  ),
  upperBack(
    'Upper Back (Traps / Rhomboids)',
    MovementCategory.upperPull,
    VolumeLandmark(mev: 6, mavLow: 12, mavHigh: 18, mrv: 22),
  ),
  anteriorDelts(
    'Anterior Deltoids',
    MovementCategory.upperPush,
    VolumeLandmark(mev: 0, mavLow: 6, mavHigh: 10, mrv: 14),
  ),
  lateralDelts(
    'Lateral Deltoids',
    MovementCategory.upperPush,
    VolumeLandmark(mev: 8, mavLow: 16, mavHigh: 22, mrv: 26),
  ),
  rearDelts(
    'Rear Deltoids',
    MovementCategory.upperPull,
    VolumeLandmark(mev: 6, mavLow: 12, mavHigh: 18, mrv: 22),
  ),
  biceps(
    'Biceps Brachii',
    MovementCategory.upperPull,
    VolumeLandmark(mev: 6, mavLow: 14, mavHigh: 20, mrv: 24),
  ),
  triceps(
    'Triceps Brachii',
    MovementCategory.upperPush,
    VolumeLandmark(mev: 6, mavLow: 10, mavHigh: 14, mrv: 18),
  ),
  quads(
    'Quadriceps',
    MovementCategory.lowerPush,
    VolumeLandmark(mev: 8, mavLow: 12, mavHigh: 18, mrv: 20),
  ),
  hamstrings(
    'Hamstrings',
    MovementCategory.lowerPull,
    VolumeLandmark(mev: 6, mavLow: 10, mavHigh: 16, mrv: 20),
  ),
  glutes(
    'Glutes',
    MovementCategory.lowerPull,
    VolumeLandmark(mev: 4, mavLow: 8, mavHigh: 14, mrv: 18),
  ),
  calves(
    'Calves (Gastroc / Soleus)',
    MovementCategory.lower,
    VolumeLandmark(mev: 6, mavLow: 10, mavHigh: 16, mrv: 20),
  ),
  absCore(
    'Abs & Core',
    MovementCategory.core,
    VolumeLandmark(mev: 4, mavLow: 8, mavHigh: 14, mrv: 18),
  ),
  forearms(
    'Forearms & Grip',
    MovementCategory.upperPull,
    VolumeLandmark(mev: 2, mavLow: 6, mavHigh: 10, mrv: 14),
  );

  final String displayName;
  final MovementCategory category;
  final VolumeLandmark defaultLandmark;

  const MuscleGroup(this.displayName, this.category, this.defaultLandmark);
}
