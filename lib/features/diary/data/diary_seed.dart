import '../models/diary_models.dart';

/// Початкові дані, якими заповнюється щоденник у Firestore
/// новому користувачу під час першого входу.
class DiarySeed {
  DiarySeed._();

  static DiaryData create() {
    final created = DateTime(2026, 9, 1);

    const waterbodies = [
      Waterbody(
        id: 'w1',
        name: 'Lake Thompson',
        type: WaterbodyType.lake,
        region: 'Lviv region',
        description: 'Deep glacial lake with rocky shores. Good for bass.',
        latitude: 49.7895,
        longitude: 23.9442,
      ),
      Waterbody(
        id: 'w2',
        name: 'Dniester River',
        type: WaterbodyType.river,
        region: 'Ivano-Frankivsk region',
        description: 'Fast current near the bridge, calm backwaters downstream.',
        latitude: 49.1226,
        longitude: 24.7311,
      ),
      Waterbody(
        id: 'w3',
        name: 'Silver Pond',
        type: WaterbodyType.pond,
        region: 'Lviv region',
        description: 'Private pond stocked with carp and crucian.',
        latitude: 49.7712,
        longitude: 24.1203,
      ),
      Waterbody(
        id: 'w4',
        name: 'Dobrotvir Reservoir',
        type: WaterbodyType.reservoir,
        region: 'Lviv region',
        description: 'Warm water outlet of the power plant, fishing all year.',
        latitude: 50.2104,
        longitude: 24.3772,
      ),
      Waterbody(
        id: 'w5',
        name: 'Stryi River',
        type: WaterbodyType.river,
        region: 'Lviv region',
        description: 'Mountain river with trout and grayling.',
        latitude: 49.2591,
        longitude: 23.8605,
      ),
    ];

    const gear = [
      Gear(id: 'g1', name: 'Shimano Catana 2.4 m', type: GearType.rod),
      Gear(id: 'g2', name: 'Daiwa Ninja feeder 3.6 m', type: GearType.rod),
      Gear(id: 'g3', name: 'Shimano Sienna 2500', type: GearType.reel),
      Gear(id: 'g4', name: 'Daiwa RX LT 3000', type: GearType.reel),
      Gear(id: 'g5', name: 'Mepps Aglia #3 spinner', type: GearType.lure),
      Gear(id: 'g6', name: 'Rapala Original wobbler', type: GearType.lure),
      Gear(
        id: 'g7',
        name: 'Braided line 0.12 mm',
        type: GearType.line,
        notes: '150 m spool, PE 0.8',
      ),
      Gear(id: 'g8', name: 'Sweet corn & boilies', type: GearType.bait),
    ];

    Trip trip(
      String id,
      String title,
      String waterbodyId,
      DateTime date,
      double hours,
      Weather weather,
      List<String> gearIds,
      List<Catch> catches,
      int rating, [
      String? notes,
    ]) =>
        Trip(
          id: id,
          title: title,
          waterbodyId: waterbodyId,
          date: date,
          durationHours: hours,
          weather: weather,
          gearIds: gearIds,
          catches: catches,
          rating: rating,
          notes: notes,
          createdAt: created,
          modifiedAt: created,
        );

    final trips = [
      trip(
        't1',
        'Morning bass session',
        'w1',
        DateTime(2026, 10, 4, 6, 30),
        5,
        const Weather(condition: WeatherCondition.sunny, temperatureC: 14, windMs: 2, pressureHpa: 1018),
        ['g1', 'g3', 'g6'],
        const [
          Catch(species: 'Bass', weightKg: 2.36, lengthCm: 48, bait: 'Rapala wobbler'),
          Catch(species: 'Perch', weightKg: 0.35, count: 4, bait: 'Spinner'),
        ],
        5,
        'Calm water, fish were active right after sunrise.',
      ),
      trip(
        't2',
        'Trout on the Stryi',
        'w5',
        DateTime(2026, 9, 27, 7),
        6,
        const Weather(condition: WeatherCondition.cloudy, temperatureC: 11, windMs: 3, pressureHpa: 1012),
        ['g1', 'g3', 'g5', 'g7'],
        const [
          Catch(species: 'Trout', weightKg: 0.9, lengthCm: 61, released: true, bait: 'Mepps Aglia #3'),
          Catch(species: 'Grayling', weightKg: 0.4, lengthCm: 32, count: 2, bait: 'Dry fly'),
        ],
        4,
      ),
      trip(
        't3',
        'Carp night',
        'w3',
        DateTime(2026, 9, 19, 20),
        10,
        const Weather(condition: WeatherCondition.rainy, temperatureC: 16, windMs: 4, pressureHpa: 1004),
        ['g2', 'g4', 'g8'],
        const [
          Catch(species: 'Carp', weightKg: 3.8, bait: 'Boilies'),
          Catch(species: 'Crucian', weightKg: 0.3, count: 6, bait: 'Sweet corn'),
        ],
        4,
        'Light rain after midnight, two bites lost.',
      ),
      trip(
        't4',
        'Feeder on the Dniester',
        'w2',
        DateTime(2026, 9, 6, 9),
        4,
        const Weather(condition: WeatherCondition.windy, temperatureC: 19, windMs: 8, pressureHpa: 1009),
        ['g2', 'g4'],
        const [Catch(species: 'Bream', weightKg: 1.1, count: 2, bait: 'Maggots')],
        2,
        'Strong wind, hard to keep the feeder in place.',
      ),
      trip(
        't5',
        'Reservoir pike hunt',
        'w4',
        DateTime(2026, 8, 23, 8),
        7,
        const Weather(condition: WeatherCondition.foggy, temperatureC: 17, windMs: 1, pressureHpa: 1021),
        ['g1', 'g3', 'g6', 'g7'],
        const [
          Catch(species: 'Pike', weightKg: 3.2, lengthCm: 78, bait: 'Rapala wobbler'),
          Catch(species: 'Perch', weightKg: 0.25, count: 3, bait: 'Spinner'),
        ],
        5,
      ),
      trip(
        't6',
        'Evening at the lake',
        'w1',
        DateTime(2026, 8, 9, 17),
        3,
        const Weather(condition: WeatherCondition.sunny, temperatureC: 26, windMs: 2, pressureHpa: 1015),
        ['g1', 'g5'],
        const [],
        1,
        'No bites, too hot.',
      ),
    ];

    return DiaryData(trips: trips, waterbodies: waterbodies, gear: gear);
  }
}
