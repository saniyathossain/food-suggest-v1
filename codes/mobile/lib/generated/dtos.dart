// Written by tools/generate.mjs. Do not edit: change the source and run `make mobile-types`.
// dart format off
// ignore_for_file: lines_longer_than_80_chars
import 'package:pathya/shared/reading.dart';

/// How active a person says they are in a usual week.
enum Activity {
  sedentary('sedentary'),
  light('light'),
  moderate('moderate'),
  active('active'),

  /// a value this version of the app does not know yet
  unknown('');

  const Activity(this.wire);

  /// the word the API uses
  final String wire;

  static Activity read(Object? json, String at) {
    final text = readText(json, at);
    for (final value in values) {
      if (value.wire == text) return value;
    }
    return unknown;
  }
}

enum AgeGroup {
  child('child'),
  teen('teen'),
  adult('adult'),
  senior('senior'),

  /// a value this version of the app does not know yet
  unknown('');

  const AgeGroup(this.wire);

  /// the word the API uses
  final String wire;

  static AgeGroup read(Object? json, String at) {
    final text = readText(json, at);
    for (final value in values) {
      if (value.wire == text) return value;
    }
    return unknown;
  }
}

/// A food allergen or intolerance trigger the engine matches foods on (a closed list).
enum Allergen {
  milk('milk'),
  egg('egg'),
  peanut('peanut'),
  treeNut('tree_nut'),
  gluten('gluten'),
  soy('soy'),
  fish('fish'),
  shellfish('shellfish'),
  sesame('sesame'),

  /// a value this version of the app does not know yet
  unknown('');

  const Allergen(this.wire);

  /// the word the API uses
  final String wire;

  static Allergen read(Object? json, String at) {
    final text = readText(json, at);
    for (final value in values) {
      if (value.wire == text) return value;
    }
    return unknown;
  }
}

/// The same for the app, in one language.
class AppConfigDto {
  const AppConfigDto({required this.minVersion, required this.latestVersion, required this.links, required this.requestTimeoutMs, required this.features, required this.counting, this.passesTo, this.notice, required this.security});

  static AppConfigDto read(Object? json, String at) {
    final map = readObject(json, at);
    return AppConfigDto(
      minVersion: readText(map['min_version'], '$at.min_version'),
      latestVersion: readText(map['latest_version'], '$at.latest_version'),
      links: AppLinksDto.read(map['links'], '$at.links'),
      requestTimeoutMs: readNumber(map['request_timeout_ms'], '$at.request_timeout_ms'),
      features: AppFeaturesDto.read(map['features'], '$at.features'),
      counting: AppCountingDto.read(map['counting'], '$at.counting'),
      passesTo: readMaybe(map['passes_to'], (json) => readText(json, '$at.passes_to')),
      notice: readMaybe(map['notice'], (json) => readText(json, '$at.notice')),
      security: AppSecurityDto.read(map['security'], '$at.security'),
    );
  }

  final String minVersion;
  final String latestVersion;
  final AppLinksDto links;
  final num requestTimeoutMs;
  final AppFeaturesDto features;
  final AppCountingDto counting;
  /// the other service the counts can be passed on to, by name: ask the person once, and send `visit` only after a yes
  final String? passesTo;
  final String? notice;
  final AppSecurityDto security;

  Map<String, Object?> toJson() => {
    'min_version': minVersion,
    'latest_version': latestVersion,
    'links': links.toJson(),
    'request_timeout_ms': requestTimeoutMs,
    'features': features.toJson(),
    'counting': counting.toJson(),
    'passes_to': passesTo,
    'notice': notice,
    'security': security.toJson(),
  };
}

/// How website and app count what they do.
class AppCountingDto {
  const AppCountingDto({required this.isOn, required this.screens, required this.batch, required this.everySeconds, required this.keep});

  static AppCountingDto read(Object? json, String at) {
    final map = readObject(json, at);
    return AppCountingDto(
      isOn: readSwitch(map['is_on'], '$at.is_on'),
      screens: readSwitch(map['screens'], '$at.screens'),
      batch: readNumber(map['batch'], '$at.batch'),
      everySeconds: readNumber(map['every_seconds'], '$at.every_seconds'),
      keep: readNumber(map['keep'], '$at.keep'),
    );
  }

  final bool isOn;
  /// screens too, not only starts and failures
  final bool screens;
  /// events in one sending
  final num batch;
  final num everySeconds;
  /// how many may wait on the phone
  final num keep;

  Map<String, Object?> toJson() => {
    'is_on': isOn,
    'screens': screens,
    'batch': batch,
    'every_seconds': everySeconds,
    'keep': keep,
  };
}

class AppEventDto {
  const AppEventDto({required this.name, this.screen, this.grade, required this.count});

  static AppEventDto read(Object? json, String at) {
    final map = readObject(json, at);
    return AppEventDto(
      name: AppEventKind.read(map['name'], '$at.name'),
      screen: readMaybe(map['screen'], (json) => AppScreen.read(json, '$at.screen')),
      grade: readMaybe(map['grade'], (json) => AppGrade.read(json, '$at.grade')),
      count: readNumber(map['count'], '$at.count'),
    );
  }

  final AppEventKind name;
  /// only with `screen` and the three speeds
  final AppScreen? screen;
  /// only with the three speeds
  final AppGrade? grade;
  final num count;

  Map<String, Object?> toJson() => {
    'name': name.wire,
    'screen': writeMaybe(screen, (value) => value.wire),
    'grade': writeMaybe(grade, (value) => value.wire),
    'count': count,
  };
}

/// What website and app count. Never who, never what somebody ate or has.
enum AppEventKind {
  opened('opened'),
  screen('screen'),
  callFailed('call_failed'),
  crashed('crashed'),
  updateShown('update_shown'),
  rooted('rooted'),
  signedUp('signed_up'),
  planMade('plan_made'),
  dishCounted('dish_counted'),
  ideaMade('idea_made'),
  installed('installed'),
  speedPaint('speed_paint'),
  speedReply('speed_reply'),
  speedShift('speed_shift'),

  /// a value this version of the app does not know yet
  unknown('');

  const AppEventKind(this.wire);

  /// the word the API uses
  final String wire;

  static AppEventKind read(Object? json, String at) {
    final text = readText(json, at);
    for (final value in values) {
      if (value.wire == text) return value;
    }
    return unknown;
  }
}

class AppEventsDto {
  const AppEventsDto({required this.platform, required this.version, required this.events, this.visit});

  static AppEventsDto read(Object? json, String at) {
    final map = readObject(json, at);
    return AppEventsDto(
      platform: AppPlatform.read(map['platform'], '$at.platform'),
      version: readText(map['version'], '$at.version'),
      events: readList(map['events'], '$at.events', (json, at) => AppEventDto.read(json, at)),
      visit: readMaybe(map['visit'], (json) => readText(json, '$at.visit')),
    );
  }

  final AppPlatform platform;
  /// of the app; empty on the website
  final String version;
  final List<AppEventDto> events;
  /// a number made for this visit and kept nowhere, sent only by somebody who agreed that the counts are passed on
  final String? visit;

  Map<String, Object?> toJson() => {
    'platform': platform.wire,
    'version': version,
    'events': [for (final item in events) item.toJson()],
    'visit': visit,
  };
}

/// Screens of the app that can be switched off without a new version.
class AppFeaturesDto {
  const AppFeaturesDto({required this.fastingReminders, required this.graphs, required this.treatDay});

  static AppFeaturesDto read(Object? json, String at) {
    final map = readObject(json, at);
    return AppFeaturesDto(
      fastingReminders: readSwitch(map['fasting_reminders'], '$at.fasting_reminders'),
      graphs: readSwitch(map['graphs'], '$at.graphs'),
      treatDay: readSwitch(map['treat_day'], '$at.treat_day'),
    );
  }

  final bool fastingReminders;
  final bool graphs;
  final bool treatDay;

  Map<String, Object?> toJson() => {
    'fasting_reminders': fastingReminders,
    'graphs': graphs,
    'treat_day': treatDay,
  };
}

/// A speed against the limits of web.dev (Core Web Vitals).
enum AppGrade {
  good('good'),
  fair('fair'),
  poor('poor'),

  /// a value this version of the app does not know yet
  unknown('');

  const AppGrade(this.wire);

  /// the word the API uses
  final String wire;

  static AppGrade read(Object? json, String at) {
    final text = readText(json, at);
    for (final value in values) {
      if (value.wire == text) return value;
    }
    return unknown;
  }
}

class AppLinksDto {
  const AppLinksDto({this.appStore, this.playStore, this.privacy});

  static AppLinksDto read(Object? json, String at) {
    final map = readObject(json, at);
    return AppLinksDto(
      appStore: readMaybe(map['app_store'], (json) => readText(json, '$at.app_store')),
      playStore: readMaybe(map['play_store'], (json) => readText(json, '$at.play_store')),
      privacy: readMaybe(map['privacy'], (json) => readText(json, '$at.privacy')),
    );
  }

  final String? appStore;
  final String? playStore;
  final String? privacy;

  Map<String, Object?> toJson() => {
    'app_store': appStore,
    'play_store': playStore,
    'privacy': privacy,
  };
}

enum AppPlatform {
  ios('ios'),
  android('android'),
  web('web'),

  /// a value this version of the app does not know yet
  unknown('');

  const AppPlatform(this.wire);

  /// the word the API uses
  final String wire;

  static AppPlatform read(Object? json, String at) {
    final text = readText(json, at);
    for (final value in values) {
      if (value.wire == text) return value;
    }
    return unknown;
  }
}

/// Kinds of pages. An illness, a medicine, a food or a dish is never named: `/condition/diabetes` is `condition`.
enum AppScreen {
  today('today'),
  foods('foods'),
  food('food'),
  recipes('recipes'),
  recipe('recipe'),
  cook('cook'),
  maker('maker'),
  idea('idea'),
  plan('plan'),
  log('log'),
  fasting('fasting'),
  medicines('medicines'),
  medicine('medicine'),
  condition('condition'),
  readValue('read'),
  article('article'),
  bmi('bmi'),
  pricing('pricing'),
  signIn('sign_in'),
  account('account'),
  more('more'),

  /// a value this version of the app does not know yet
  unknown('');

  const AppScreen(this.wire);

  /// the word the API uses
  final String wire;

  static AppScreen read(Object? json, String at) {
    final text = readText(json, at);
    for (final value in values) {
      if (value.wire == text) return value;
    }
    return unknown;
  }
}

class AppSecurityDto {
  const AppSecurityDto({required this.lockAfterMinutes, required this.rooted});

  static AppSecurityDto read(Object? json, String at) {
    final map = readObject(json, at);
    return AppSecurityDto(
      lockAfterMinutes: readNumber(map['lock_after_minutes'], '$at.lock_after_minutes'),
      rooted: RootedPolicy.read(map['rooted'], '$at.rooted'),
    );
  }

  /// minutes without use before the app asks for the face or finger again; 0 = each time
  final num lockAfterMinutes;
  final RootedPolicy rooted;

  Map<String, Object?> toJson() => {
    'lock_after_minutes': lockAfterMinutes,
    'rooted': rooted.wire,
  };
}

/// The token is said once and kept by the phone; the server keeps only its hash.
class AppSessionDto {
  const AppSessionDto({required this.token, required this.expiresAt, this.seal, required this.me});

  static AppSessionDto read(Object? json, String at) {
    final map = readObject(json, at);
    return AppSessionDto(
      token: readText(map['token'], '$at.token'),
      expiresAt: readWhole(map['expires_at'], '$at.expires_at'),
      seal: readMaybe(map['seal'], (json) => readText(json, '$at.seal')),
      me: MeDto.read(map['me'], '$at.me'),
    );
  }

  final String token;
  /// unix seconds
  final int expiresAt;
  final String? seal;
  final MeDto me;

  Map<String, Object?> toJson() => {
    'token': token,
    'expires_at': expiresAt,
    'seal': seal,
    'me': me.toJson(),
  };
}

/// Where a value sits against its published range: under it, inside it, a little over it, or well over it.
enum Band {
  low('low'),
  typical('typical'),
  raised('raised'),
  high('high'),

  /// a value this version of the app does not know yet
  unknown('');

  const Band(this.wire);

  /// the word the API uses
  final String wire;

  static Band read(Object? json, String at) {
    final text = readText(json, at);
    for (final value in values) {
      if (value.wire == text) return value;
    }
    return unknown;
  }
}

class BootstrapDto {
  const BootstrapDto({required this.locale, required this.countries, required this.conditions, required this.categories, required this.mealSlots, required this.modes, required this.subcategories, required this.ageGroups, required this.genders, required this.verdicts, required this.allergens, required this.front, required this.canMail, required this.counting});

  static BootstrapDto read(Object? json, String at) {
    final map = readObject(json, at);
    return BootstrapDto(
      locale: Locale.read(map['locale'], '$at.locale'),
      countries: readList(map['countries'], '$at.countries', (json, at) => CountryDto.read(json, at)),
      conditions: readList(map['conditions'], '$at.conditions', (json, at) => ConditionSummaryDto.read(json, at)),
      categories: readList(map['categories'], '$at.categories', (json, at) => CategoryDto.read(json, at)),
      mealSlots: readList(map['meal_slots'], '$at.meal_slots', (json, at) => MealSlotBriefDto.read(json, at)),
      modes: readList(map['modes'], '$at.modes', (json, at) => DietModeBriefDto.read(json, at)),
      subcategories: readList(map['subcategories'], '$at.subcategories', (json, at) => SubcategoryDto.read(json, at)),
      ageGroups: readList(map['age_groups'], '$at.age_groups', (json, at) => AgeGroup.read(json, at)),
      genders: readList(map['genders'], '$at.genders', (json, at) => Gender.read(json, at)),
      verdicts: readList(map['verdicts'], '$at.verdicts', (json, at) => Verdict.read(json, at)),
      allergens: readList(map['allergens'], '$at.allergens', (json, at) => Allergen.read(json, at)),
      front: FrontDto.read(map['front'], '$at.front'),
      canMail: readSwitch(map['can_mail'], '$at.can_mail'),
      counting: WebCountingDto.read(map['counting'], '$at.counting'),
    );
  }

  final Locale locale;
  final List<CountryDto> countries;
  final List<ConditionSummaryDto> conditions;
  final List<CategoryDto> categories;
  final List<MealSlotBriefDto> mealSlots;
  /// diet modes admin has switched on (everyday, Ramadan, 16:8…)
  final List<DietModeBriefDto> modes;
  /// groups inside each category (river fish, shak, pitha…)
  final List<SubcategoryDto> subcategories;
  final List<AgeGroup> ageGroups;
  final List<Gender> genders;
  final List<Verdict> verdicts;
  /// the allergens a person may name (a closed list; foods carry them through links)
  final List<Allergen> allergens;
  /// what the home page opens with
  final FrontDto front;
  /// whether a forgotten password can be reset by email here
  final bool canMail;
  final WebCountingDto counting;

  Map<String, Object?> toJson() => {
    'locale': locale.wire,
    'countries': [for (final item in countries) item.toJson()],
    'conditions': [for (final item in conditions) item.toJson()],
    'categories': [for (final item in categories) item.toJson()],
    'meal_slots': [for (final item in mealSlots) item.toJson()],
    'modes': [for (final item in modes) item.toJson()],
    'subcategories': [for (final item in subcategories) item.toJson()],
    'age_groups': [for (final item in ageGroups) item.wire],
    'genders': [for (final item in genders) item.wire],
    'verdicts': [for (final item in verdicts) item.wire],
    'allergens': [for (final item in allergens) item.wire],
    'front': front.toJson(),
    'can_mail': canMail,
    'counting': counting.toJson(),
  };
}

class BrandDto {
  const BrandDto({required this.id, required this.brand, required this.company, required this.strength, required this.form});

  static BrandDto read(Object? json, String at) {
    final map = readObject(json, at);
    return BrandDto(
      id: readNumber(map['id'], '$at.id'),
      brand: readText(map['brand'], '$at.brand'),
      company: readText(map['company'], '$at.company'),
      strength: readText(map['strength'], '$at.strength'),
      form: MedicineForm.read(map['form'], '$at.form'),
    );
  }

  final num id;
  final String brand;
  final String company;
  final String strength;
  final MedicineForm form;

  Map<String, Object?> toJson() => {
    'id': id,
    'brand': brand,
    'company': company,
    'strength': strength,
    'form': form.wire,
  };
}

/// What a person can spend on food: shapes which suggestions come first (never a verdict).
enum Budget {
  low('low'),
  medium('medium'),
  high('high'),

  /// a value this version of the app does not know yet
  unknown('');

  const Budget(this.wire);

  /// the word the API uses
  final String wire;

  static Budget read(Object? json, String at) {
    final text = readText(json, at);
    for (final value in values) {
      if (value.wire == text) return value;
    }
    return unknown;
  }
}

class CalendarDayDto {
  const CalendarDayDto({required this.day, this.lunar, this.times, required this.fasts});

  static CalendarDayDto read(Object? json, String at) {
    final map = readObject(json, at);
    return CalendarDayDto(
      day: readText(map['day'], '$at.day'),
      lunar: readMaybe(map['lunar'], (json) => LunarDateDto.read(json, '$at.lunar')),
      times: readMaybe(map['times'], (json) => DayTimesDto.read(json, '$at.times')),
      fasts: readList(map['fasts'], '$at.fasts', (json, at) => readText(json, at)),
    );
  }

  /// ISO date
  final String day;
  /// None beyond the lunar months that are known
  final LunarDateDto? lunar;
  /// None without a place, and where the sun does not set or rise that day
  final DayTimesDto? times;
  /// slugs of the fasts of this day, the most particular first; on a forbidden day only what forbids it
  final List<String> fasts;

  Map<String, Object?> toJson() => {
    'day': day,
    'lunar': writeMaybe(lunar, (value) => value.toJson()),
    'times': writeMaybe(times, (value) => value.toJson()),
    'fasts': fasts,
  };
}

class CategoryDto {
  const CategoryDto({required this.slug, required this.name, this.image});

  static CategoryDto read(Object? json, String at) {
    final map = readObject(json, at);
    return CategoryDto(
      slug: readText(map['slug'], '$at.slug'),
      name: readText(map['name'], '$at.name'),
      image: readMaybe(map['image'], (json) => readText(json, '$at.image')),
    );
  }

  final String slug;
  final String name;
  final String? image;

  Map<String, Object?> toJson() => {
    'slug': slug,
    'name': name,
    'image': image,
  };
}

/// What a diet mode caution hangs on: pregnancy or breastfeeding, the age group, or a medicine (its generic).
enum CautionBasis {
  pregnancy('pregnancy'),
  ageGroup('age_group'),
  generic('generic'),

  /// a value this version of the app does not know yet
  unknown('');

  const CautionBasis(this.wire);

  /// the word the API uses
  final String wire;

  static CautionBasis read(Object? json, String at) {
    final text = readText(json, at);
    for (final value in values) {
      if (value.wire == text) return value;
    }
    return unknown;
  }
}

/// What holds a session: a browser by its cookie, or the phone app by a bearer token.
enum ClientKind {
  web('web'),
  app('app'),

  /// a value this version of the app does not know yet
  unknown('');

  const ClientKind(this.wire);

  /// the word the API uses
  final String wire;

  static ClientKind read(Object? json, String at) {
    final text = readText(json, at);
    for (final value in values) {
      if (value.wire == text) return value;
    }
    return unknown;
  }
}

class ConditionDetailDto {
  const ConditionDetailDto({this.image, this.pick, required this.summary, required this.foods, required this.timing, required this.habits, required this.sources, required this.details, required this.slug, required this.name, required this.icon, required this.color});

  static ConditionDetailDto read(Object? json, String at) {
    final map = readObject(json, at);
    return ConditionDetailDto(
      image: readMaybe(map['image'], (json) => readText(json, '$at.image')),
      pick: readMaybe(map['pick'], (json) => ConditionPickDto.read(json, '$at.pick')),
      summary: readText(map['summary'], '$at.summary'),
      foods: FoodBoardDto.read(map['foods'], '$at.foods'),
      timing: readList(map['timing'], '$at.timing', (json, at) => TimingDto.read(json, at)),
      habits: readList(map['habits'], '$at.habits', (json, at) => HabitDto.read(json, at)),
      sources: readList(map['sources'], '$at.sources', (json, at) => SourceDto.read(json, at)),
      details: readList(map['details'], '$at.details', (json, at) => DetailGroupDto.read(json, at)),
      slug: readText(map['slug'], '$at.slug'),
      name: readText(map['name'], '$at.name'),
      icon: readText(map['icon'], '$at.icon'),
      color: readText(map['color'], '$at.color'),
    );
  }

  final String? image;
  /// None when no advised food has a cut-out: the page opens with `image` then
  final ConditionPickDto? pick;
  final String summary;
  final FoodBoardDto foods;
  final List<TimingDto> timing;
  final List<HabitDto> habits;
  final List<SourceDto> sources;
  /// what it is, symptoms, causes, when to book a visit, when to get help now (empty groups are left out)
  final List<DetailGroupDto> details;
  final String slug;
  final String name;
  final String icon;
  final String color;

  Map<String, Object?> toJson() => {
    'image': image,
    'pick': writeMaybe(pick, (value) => value.toJson()),
    'summary': summary,
    'foods': foods.toJson(),
    'timing': [for (final item in timing) item.toJson()],
    'habits': [for (final item in habits) item.toJson()],
    'sources': [for (final item in sources) item.toJson()],
    'details': [for (final item in details) item.toJson()],
    'slug': slug,
    'name': name,
    'icon': icon,
    'color': color,
  };
}

class ConditionInputDto {
  const ConditionInputDto({required this.slug, this.diagnosedYear});

  static ConditionInputDto read(Object? json, String at) {
    final map = readObject(json, at);
    return ConditionInputDto(
      slug: readText(map['slug'], '$at.slug'),
      diagnosedYear: readMaybe(map['diagnosed_year'], (json) => readNumber(json, '$at.diagnosed_year')),
    );
  }

  final String slug;
  final num? diagnosedYear;

  Map<String, Object?> toJson() => {
    'slug': slug,
    'diagnosed_year': diagnosedYear,
  };
}

/// The food a condition's page opens with: one it is advised to eat, standing in the colour of its group.
class ConditionPickDto {
  const ConditionPickDto({required this.slug, required this.name, required this.cutout, required this.category});

  static ConditionPickDto read(Object? json, String at) {
    final map = readObject(json, at);
    return ConditionPickDto(
      slug: readText(map['slug'], '$at.slug'),
      name: readText(map['name'], '$at.name'),
      cutout: readText(map['cutout'], '$at.cutout'),
      category: readText(map['category'], '$at.category'),
    );
  }

  final String slug;
  final String name;
  final String cutout;
  final String category;

  Map<String, Object?> toJson() => {
    'slug': slug,
    'name': name,
    'cutout': cutout,
    'category': category,
  };
}

class ConditionSummaryDto {
  const ConditionSummaryDto({this.image, required this.summary, required this.counts, required this.slug, required this.name, required this.icon, required this.color});

  static ConditionSummaryDto read(Object? json, String at) {
    final map = readObject(json, at);
    return ConditionSummaryDto(
      image: readMaybe(map['image'], (json) => readText(json, '$at.image')),
      summary: readText(map['summary'], '$at.summary'),
      counts: VerdictCounts.read(map['counts'], '$at.counts'),
      slug: readText(map['slug'], '$at.slug'),
      name: readText(map['name'], '$at.name'),
      icon: readText(map['icon'], '$at.icon'),
      color: readText(map['color'], '$at.color'),
    );
  }

  final String? image;
  final String summary;
  final VerdictCounts counts;
  final String slug;
  final String name;
  final String icon;
  final String color;

  Map<String, Object?> toJson() => {
    'image': image,
    'summary': summary,
    'counts': counts.toJson(),
    'slug': slug,
    'name': name,
    'icon': icon,
    'color': color,
  };
}

class ConditionTagDto {
  const ConditionTagDto({required this.slug, required this.name, required this.icon, required this.color});

  static ConditionTagDto read(Object? json, String at) {
    final map = readObject(json, at);
    return ConditionTagDto(
      slug: readText(map['slug'], '$at.slug'),
      name: readText(map['name'], '$at.name'),
      icon: readText(map['icon'], '$at.icon'),
      color: readText(map['color'], '$at.color'),
    );
  }

  final String slug;
  final String name;
  final String icon;
  final String color;

  Map<String, Object?> toJson() => {
    'slug': slug,
    'name': name,
    'icon': icon,
    'color': color,
  };
}

/// Fat added by a way of cooking, lightest first: none (water/steam), little (dry heat), added (pan, butter), deep (deep-fried).
enum CookingFat {
  none('none'),
  little('little'),
  added('added'),
  deep('deep'),

  /// a value this version of the app does not know yet
  unknown('');

  const CookingFat(this.wire);

  /// the word the API uses
  final String wire;

  static CookingFat read(Object? json, String at) {
    final text = readText(json, at);
    for (final value in values) {
      if (value.wire == text) return value;
    }
    return unknown;
  }
}

/// How a food was cooked, taken from its dataset description (USDA "cooked, poached", "fried, batter"…).
enum CookingMethod {
  raw('raw'),
  boiled('boiled'),
  poached('poached'),
  steamed('steamed'),
  stewed('stewed'),
  dryHeat('dry_heat'),
  roasted('roasted'),
  baked('baked'),
  scrambled('scrambled'),
  omelette('omelette'),
  mashed('mashed'),
  fried('fried'),
  deepFried('deep_fried'),

  /// a value this version of the app does not know yet
  unknown('');

  const CookingMethod(this.wire);

  /// the word the API uses
  final String wire;

  static CookingMethod read(Object? json, String at) {
    final text = readText(json, at);
    for (final value in values) {
      if (value.wire == text) return value;
    }
    return unknown;
  }
}

class CountryDto {
  const CountryDto({required this.code, required this.name});

  static CountryDto read(Object? json, String at) {
    final map = readObject(json, at);
    return CountryDto(
      code: readText(map['code'], '$at.code'),
      name: readText(map['name'], '$at.name'),
    );
  }

  final String code;
  final String name;

  Map<String, Object?> toJson() => {
    'code': code,
    'name': name,
  };
}

/// What a finding is about: a body measure, a habit, or a lab value against its range.
enum Criterion {
  bmi('bmi'),
  waist('waist'),
  activity('activity'),
  sleep('sleep'),
  hba1c('hba1c'),
  fastingGlucose('fasting_glucose'),
  bloodPressure('blood_pressure'),
  hemoglobin('hemoglobin'),

  /// a value this version of the app does not know yet
  unknown('');

  const Criterion(this.wire);

  /// the word the API uses
  final String wire;

  static Criterion read(Object? json, String at) {
    final text = readText(json, at);
    for (final value in values) {
      if (value.wire == text) return value;
    }
    return unknown;
  }
}

class DayLogDto {
  const DayLogDto({required this.date, required this.profileId, required this.entries, required this.dishes, required this.meals, required this.totals, required this.meters, required this.unreported, required this.note});

  static DayLogDto read(Object? json, String at) {
    final map = readObject(json, at);
    return DayLogDto(
      date: readText(map['date'], '$at.date'),
      profileId: readNumber(map['profile_id'], '$at.profile_id'),
      entries: readList(map['entries'], '$at.entries', (json, at) => MealEntryDto.read(json, at)),
      dishes: readList(map['dishes'], '$at.dishes', (json, at) => DishMealDto.read(json, at)),
      meals: readList(map['meals'], '$at.meals', (json, at) => MealTotalDto.read(json, at)),
      totals: NutrientsDto.read(map['totals'], '$at.totals'),
      meters: readList(map['meters'], '$at.meters', (json, at) => MeterDto.read(json, at)),
      unreported: readNumber(map['unreported'], '$at.unreported'),
      note: readText(map['note'], '$at.note'),
    );
  }

  final String date;
  final num profileId;
  final List<MealEntryDto> entries;
  final List<DishMealDto> dishes;
  final List<MealTotalDto> meals;
  final NutrientsDto totals;
  final List<MeterDto> meters;
  /// entries whose food has no calorie figure in the dataset (the totals leave them out)
  final num unreported;
  /// shown with every total: the reference is a typical adult's, not advice
  final String note;

  Map<String, Object?> toJson() => {
    'date': date,
    'profile_id': profileId,
    'entries': [for (final item in entries) item.toJson()],
    'dishes': [for (final item in dishes) item.toJson()],
    'meals': [for (final item in meals) item.toJson()],
    'totals': totals.toJson(),
    'meters': [for (final item in meters) item.toJson()],
    'unreported': unreported,
    'note': note,
  };
}

/// When in the day a medicine is taken.
enum DayPart {
  morning('morning'),
  noon('noon'),
  evening('evening'),
  night('night'),

  /// a value this version of the app does not know yet
  unknown('');

  const DayPart(this.wire);

  /// the word the API uses
  final String wire;

  static DayPart read(Object? json, String at) {
    final text = readText(json, at);
    for (final value in values) {
      if (value.wire == text) return value;
    }
    return unknown;
  }
}

/// One day in a range, for trend charts: the totals and which limits were passed.
class DaySummaryDto {
  const DaySummaryDto({required this.date, required this.entries, required this.totals, required this.over});

  static DaySummaryDto read(Object? json, String at) {
    final map = readObject(json, at);
    return DaySummaryDto(
      date: readText(map['date'], '$at.date'),
      entries: readNumber(map['entries'], '$at.entries'),
      totals: NutrientsDto.read(map['totals'], '$at.totals'),
      over: readList(map['over'], '$at.over', (json, at) => MeterKey.read(json, at)),
    );
  }

  final String date;
  final num entries;
  final NutrientsDto totals;
  final List<MeterKey> over;

  Map<String, Object?> toJson() => {
    'date': date,
    'entries': entries,
    'totals': totals.toJson(),
    'over': [for (final item in over) item.wire],
  };
}

/// The times of one day in one place.
class DayTimesDto {
  const DayTimesDto({required this.sehriEnds, required this.fajr, required this.iftar, required this.sehriAt, required this.iftarAt, required this.official, this.night});

  static DayTimesDto read(Object? json, String at) {
    final map = readObject(json, at);
    return DayTimesDto(
      sehriEnds: readText(map['sehri_ends'], '$at.sehri_ends'),
      fajr: readText(map['fajr'], '$at.fajr'),
      iftar: readText(map['iftar'], '$at.iftar'),
      sehriAt: readText(map['sehri_at'], '$at.sehri_at'),
      iftarAt: readText(map['iftar_at'], '$at.iftar_at'),
      official: readSwitch(map['official'], '$at.official'),
      night: readMaybe(map['night'], (json) => NightRule.read(json, '$at.night')),
    );
  }

  /// "HH:MM", 24-hour, local time
  final String sehriEnds;
  final String fajr;
  final String iftar;
  /// the same moments with their offset, to count down on a device in any time zone
  final String sehriAt;
  final String iftarAt;
  /// true = from the official table; false = worked out from the sun, with minutes of care
  final bool official;
  /// the rule that stood in for a first light that never comes that night
  final NightRule? night;

  Map<String, Object?> toJson() => {
    'sehri_ends': sehriEnds,
    'fajr': fajr,
    'iftar': iftar,
    'sehri_at': sehriAt,
    'iftar_at': iftarAt,
    'official': official,
    'night': writeMaybe(night, (value) => value.wire),
  };
}

/// The lines of one part of a condition's detail, in the asked language.
class DetailGroupDto {
  const DetailGroupDto({required this.kind, required this.items});

  static DetailGroupDto read(Object? json, String at) {
    final map = readObject(json, at);
    return DetailGroupDto(
      kind: DetailKind.read(map['kind'], '$at.kind'),
      items: readList(map['items'], '$at.items', (json, at) => readText(json, at)),
    );
  }

  final DetailKind kind;
  final List<String> items;

  Map<String, Object?> toJson() => {
    'kind': kind.wire,
    'items': items,
  };
}

/// A part of a condition's detail: what it is, its symptoms, its causes and risks, when to book a visit, and when to get help now.
enum DetailKind {
  about('about'),
  symptoms('symptoms'),
  causes('causes'),
  seeDoctor('see_doctor'),
  urgent('urgent'),

  /// a value this version of the app does not know yet
  unknown('');

  const DetailKind(this.wire);

  /// the word the API uses
  final String wire;

  static DetailKind read(Object? json, String at) {
    final text = readText(json, at);
    for (final value in values) {
      if (value.wire == text) return value;
    }
    return unknown;
  }
}

class DeviceDto {
  const DeviceDto({required this.id, required this.kind, required this.name, required this.lastSeenOn, required this.isThis});

  static DeviceDto read(Object? json, String at) {
    final map = readObject(json, at);
    return DeviceDto(
      id: readWhole(map['id'], '$at.id'),
      kind: ClientKind.read(map['kind'], '$at.kind'),
      name: readText(map['name'], '$at.name'),
      lastSeenOn: readText(map['last_seen_on'], '$at.last_seen_on'),
      isThis: readSwitch(map['is_this'], '$at.is_this'),
    );
  }

  final int id;
  final ClientKind kind;
  /// the phone's name, or the browser and its system: "Chrome · Windows"
  final String name;
  /// YYYY-MM-DD; empty = before this was kept
  final String lastSeenOn;
  final bool isThis;

  Map<String, Object?> toJson() => {
    'id': id,
    'kind': kind.wire,
    'name': name,
    'last_seen_on': lastSeenOn,
    'is_this': isThis,
  };
}

class DietModeBriefDto {
  const DietModeBriefDto({required this.slug, required this.kind, required this.name, required this.summary, this.window, required this.needsTier});

  static DietModeBriefDto read(Object? json, String at) {
    final map = readObject(json, at);
    return DietModeBriefDto(
      slug: readText(map['slug'], '$at.slug'),
      kind: DietModeKind.read(map['kind'], '$at.kind'),
      name: readText(map['name'], '$at.name'),
      summary: readText(map['summary'], '$at.summary'),
      window: readMaybe(map['window'], (json) => readText(json, '$at.window')),
      needsTier: readSwitch(map['needs_tier'], '$at.needs_tier'),
    );
  }

  final String slug;
  final DietModeKind kind;
  final String name;
  final String summary;
  /// the eating window in words ("From Maghrib to Fajr"); None for everyday eating
  final String? window;
  /// needs the `diet_modes` tier feature; false = open to every account
  final bool needsTier;

  Map<String, Object?> toJson() => {
    'slug': slug,
    'kind': kind.wire,
    'name': name,
    'summary': summary,
    'window': window,
    'needs_tier': needsTier,
  };
}

class DietModeDto {
  const DietModeDto({required this.slots, required this.tips, required this.conditions, required this.cautions, required this.slug, required this.kind, required this.name, required this.summary, this.window, required this.needsTier});

  static DietModeDto read(Object? json, String at) {
    final map = readObject(json, at);
    return DietModeDto(
      slots: readList(map['slots'], '$at.slots', (json, at) => ModeSlotDto.read(json, at)),
      tips: readList(map['tips'], '$at.tips', (json, at) => ModeTipDto.read(json, at)),
      conditions: readList(map['conditions'], '$at.conditions', (json, at) => ModeConditionDto.read(json, at)),
      cautions: readList(map['cautions'], '$at.cautions', (json, at) => ModeCautionDto.read(json, at)),
      slug: readText(map['slug'], '$at.slug'),
      kind: DietModeKind.read(map['kind'], '$at.kind'),
      name: readText(map['name'], '$at.name'),
      summary: readText(map['summary'], '$at.summary'),
      window: readMaybe(map['window'], (json) => readText(json, '$at.window')),
      needsTier: readSwitch(map['needs_tier'], '$at.needs_tier'),
    );
  }

  /// the mode's own meals; empty = the country's everyday meal slots
  final List<ModeSlotDto> slots;
  final List<ModeTipDto> tips;
  /// how each condition fits this mode (only the plan's conditions inside a plan)
  final List<ModeConditionDto> conditions;
  /// cautions about the person (inside a plan: only those that apply)
  final List<ModeCautionDto> cautions;
  final String slug;
  final DietModeKind kind;
  final String name;
  final String summary;
  /// the eating window in words ("From Maghrib to Fajr"); None for everyday eating
  final String? window;
  /// needs the `diet_modes` tier feature; false = open to every account
  final bool needsTier;

  Map<String, Object?> toJson() => {
    'slots': [for (final item in slots) item.toJson()],
    'tips': [for (final item in tips) item.toJson()],
    'conditions': [for (final item in conditions) item.toJson()],
    'cautions': [for (final item in cautions) item.toJson()],
    'slug': slug,
    'kind': kind.wire,
    'name': name,
    'summary': summary,
    'window': window,
    'needs_tier': needsTier,
  };
}

/// What a diet mode is: everyday eating, a religious fast (Ramadan), or time-restricted eating (16:8).
enum DietModeKind {
  general('general'),
  religiousFast('religious_fast'),
  timeRestricted('time_restricted'),

  /// a value this version of the app does not know yet
  unknown('');

  const DietModeKind(this.wire);

  /// the word the API uses
  final String wire;

  static DietModeKind read(Object? json, String at) {
    final text = readText(json, at);
    for (final value in values) {
      if (value.wire == text) return value;
    }
    return unknown;
  }
}

enum Difficulty {
  easy('easy'),
  medium('medium'),
  hard('hard'),

  /// a value this version of the app does not know yet
  unknown('');

  const Difficulty(this.wire);

  /// the word the API uses
  final String wire;

  static Difficulty read(Object? json, String at) {
    final text = readText(json, at);
    for (final value in values) {
      if (value.wire == text) return value;
    }
    return unknown;
  }
}

class DishAskDto {
  const DishAskDto({required this.servings, required this.parts});

  static DishAskDto read(Object? json, String at) {
    final map = readObject(json, at);
    return DishAskDto(
      servings: readNumber(map['servings'], '$at.servings'),
      parts: readList(map['parts'], '$at.parts', (json, at) => DishPartAskDto.read(json, at)),
    );
  }

  final num servings;
  final List<DishPartAskDto> parts;

  Map<String, Object?> toJson() => {
    'servings': servings,
    'parts': [for (final item in parts) item.toJson()],
  };
}

/// Enough to name a dish and link to it.
class DishBriefDto {
  const DishBriefDto({required this.kind, required this.slug, required this.name});

  static DishBriefDto read(Object? json, String at) {
    final map = readObject(json, at);
    return DishBriefDto(
      kind: DishKind.read(map['kind'], '$at.kind'),
      slug: readText(map['slug'], '$at.slug'),
      name: readText(map['name'], '$at.name'),
    );
  }

  final DishKind kind;
  final String slug;
  final String name;

  Map<String, Object?> toJson() => {
    'kind': kind.wire,
    'slug': slug,
    'name': name,
  };
}

class DishDto {
  const DishDto({required this.partValue, this.image, this.cutout, this.category, this.minutes, required this.verdict, required this.ease, required this.swaps, required this.kind, required this.slug, required this.name});

  static DishDto read(Object? json, String at) {
    final map = readObject(json, at);
    return DishDto(
      partValue: MenuPart.read(map['part'], '$at.part'),
      image: readMaybe(map['image'], (json) => readText(json, '$at.image')),
      cutout: readMaybe(map['cutout'], (json) => readText(json, '$at.cutout')),
      category: readMaybe(map['category'], (json) => readText(json, '$at.category')),
      minutes: readMaybe(map['minutes'], (json) => readNumber(json, '$at.minutes')),
      verdict: Verdict.read(map['verdict'], '$at.verdict'),
      ease: readList(map['ease'], '$at.ease', (json, at) => readText(json, at)),
      swaps: readList(map['swaps'], '$at.swaps', (json, at) => DishBriefDto.read(json, at)),
      kind: DishKind.read(map['kind'], '$at.kind'),
      slug: readText(map['slug'], '$at.slug'),
      name: readText(map['name'], '$at.name'),
    );
  }

  final MenuPart partValue;
  final String? image;
  final String? cutout;
  /// the food's category, for its stand-in picture (None for a recipe)
  final String? category;
  /// how long a recipe takes
  final num? minutes;
  final Verdict verdict;
  /// salt or chilli in it that this person should go easy on
  final List<String> ease;
  /// what else suits this person in its place
  final List<DishBriefDto> swaps;
  final DishKind kind;
  final String slug;
  final String name;

  Map<String, Object?> toJson() => {
    'part': partValue.wire,
    'image': image,
    'cutout': cutout,
    'category': category,
    'minutes': minutes,
    'verdict': verdict.wire,
    'ease': ease,
    'swaps': [for (final item in swaps) item.toJson()],
    'kind': kind.wire,
    'slug': slug,
    'name': name,
  };
}

class DishFiguresDto {
  const DishFiguresDto({required this.servings, required this.grams, required this.total, required this.each, required this.meters, required this.parts, required this.fit, required this.uncounted, required this.gone, required this.note});

  static DishFiguresDto read(Object? json, String at) {
    final map = readObject(json, at);
    return DishFiguresDto(
      servings: readNumber(map['servings'], '$at.servings'),
      grams: readNumber(map['grams'], '$at.grams'),
      total: NutrientsDto.read(map['total'], '$at.total'),
      each: NutrientsDto.read(map['each'], '$at.each'),
      meters: readList(map['meters'], '$at.meters', (json, at) => MeterDto.read(json, at)),
      parts: readList(map['parts'], '$at.parts', (json, at) => DishPartDto.read(json, at)),
      fit: readList(map['fit'], '$at.fit', (json, at) => RecipeFitDto.read(json, at)),
      uncounted: readList(map['uncounted'], '$at.uncounted', (json, at) => readText(json, at)),
      gone: readList(map['gone'], '$at.gone', (json, at) => readText(json, at)),
      note: readText(map['note'], '$at.note'),
    );
  }

  final num servings;
  /// what goes in, as weighed; water lost in the pot changes the weight and not the energy
  final num grams;
  final NutrientsDto total;
  final NutrientsDto each;
  /// one serving against a typical adult's day, limits first then goals
  final List<MeterDto> meters;
  final List<DishPartDto> parts;
  /// how the dish sits with each condition: its strictest ingredient decides
  final List<RecipeFitDto> fit;
  /// ingredients without a figure for their energy: the sum is too low by these
  final List<String> uncounted;
  /// asked for, but no longer in the catalogue
  final List<String> gone;
  final String note;

  Map<String, Object?> toJson() => {
    'servings': servings,
    'grams': grams,
    'total': total.toJson(),
    'each': each.toJson(),
    'meters': [for (final item in meters) item.toJson()],
    'parts': [for (final item in parts) item.toJson()],
    'fit': [for (final item in fit) item.toJson()],
    'uncounted': uncounted,
    'gone': gone,
    'note': note,
  };
}

/// A form the food has figures for.
class DishFormDto {
  const DishFormDto({required this.slug, required this.name});

  static DishFormDto read(Object? json, String at) {
    final map = readObject(json, at);
    return DishFormDto(
      slug: readText(map['slug'], '$at.slug'),
      name: readText(map['name'], '$at.name'),
    );
  }

  final String slug;
  final String name;

  Map<String, Object?> toJson() => {
    'slug': slug,
    'name': name,
  };
}

/// What a dish of a menu is.
enum DishKind {
  food('food'),
  recipe('recipe'),

  /// a value this version of the app does not know yet
  unknown('');

  const DishKind(this.wire);

  /// the word the API uses
  final String wire;

  static DishKind read(Object? json, String at) {
    final text = readText(json, at);
    for (final value in values) {
      if (value.wire == text) return value;
    }
    return unknown;
  }
}

class DishMealDto {
  const DishMealDto({required this.id, required this.meal, required this.name, this.recipe, this.image, required this.eaten, required this.grams, required this.nutrients});

  static DishMealDto read(Object? json, String at) {
    final map = readObject(json, at);
    return DishMealDto(
      id: readNumber(map['id'], '$at.id'),
      meal: MealTime.read(map['meal'], '$at.meal'),
      name: readText(map['name'], '$at.name'),
      recipe: readMaybe(map['recipe'], (json) => readText(json, '$at.recipe')),
      image: readMaybe(map['image'], (json) => readText(json, '$at.image')),
      eaten: readNumber(map['eaten'], '$at.eaten'),
      grams: readNumber(map['grams'], '$at.grams'),
      nutrients: NutrientsDto.read(map['nutrients'], '$at.nutrients'),
    );
  }

  final num id;
  final MealTime meal;
  final String name;
  /// the recipe's slug when it is one of ours
  final String? recipe;
  final String? image;
  /// servings
  final num eaten;
  /// what the eaten part weighs as it went into the pot, without the water
  final num grams;
  final NutrientsDto nutrients;

  Map<String, Object?> toJson() => {
    'id': id,
    'meal': meal.wire,
    'name': name,
    'recipe': recipe,
    'image': image,
    'eaten': eaten,
    'grams': grams,
    'nutrients': nutrients.toJson(),
  };
}

/// What one spoon, cup or piece of it weighs.
class DishMeasureDto {
  const DishMeasureDto({required this.measure, required this.grams});

  static DishMeasureDto read(Object? json, String at) {
    final map = readObject(json, at);
    return DishMeasureDto(
      measure: Measure.read(map['measure'], '$at.measure'),
      grams: readNumber(map['grams'], '$at.grams'),
    );
  }

  final Measure measure;
  final num grams;

  Map<String, Object?> toJson() => {
    'measure': measure.wire,
    'grams': grams,
  };
}

class DishPartAskDto {
  const DishPartAskDto({required this.food, this.form, required this.grams});

  static DishPartAskDto read(Object? json, String at) {
    final map = readObject(json, at);
    return DishPartAskDto(
      food: readText(map['food'], '$at.food'),
      form: readMaybe(map['form'], (json) => readText(json, '$at.form')),
      grams: readNumber(map['grams'], '$at.grams'),
    );
  }

  final String food;
  /// which form of the food was weighed (raw, boiled…); None = its usual one
  final String? form;
  final num grams;

  Map<String, Object?> toJson() => {
    'food': food,
    'form': form,
    'grams': grams,
  };
}

class DishPartDto {
  const DishPartDto({required this.food, required this.name, this.image, required this.category, this.form, required this.forms, required this.grams, required this.measures, this.kcal, required this.share});

  static DishPartDto read(Object? json, String at) {
    final map = readObject(json, at);
    return DishPartDto(
      food: readText(map['food'], '$at.food'),
      name: readText(map['name'], '$at.name'),
      image: readMaybe(map['image'], (json) => readText(json, '$at.image')),
      category: readText(map['category'], '$at.category'),
      form: readMaybe(map['form'], (json) => readText(json, '$at.form')),
      forms: readList(map['forms'], '$at.forms', (json, at) => DishFormDto.read(json, at)),
      grams: readNumber(map['grams'], '$at.grams'),
      measures: readList(map['measures'], '$at.measures', (json, at) => DishMeasureDto.read(json, at)),
      kcal: readMaybe(map['kcal'], (json) => readNumber(json, '$at.kcal')),
      share: readNumber(map['share'], '$at.share'),
    );
  }

  final String food;
  final String name;
  final String? image;
  final String category;
  /// the form the figures are for: it has to be weighed in this one
  final String? form;
  final List<DishFormDto> forms;
  final num grams;
  /// of this form; empty where nobody has checked what one weighs
  final List<DishMeasureDto> measures;
  /// None = no source reports its energy
  final num? kcal;
  /// of the whole dish's energy (0 to 1)
  final num share;

  Map<String, Object?> toJson() => {
    'food': food,
    'name': name,
    'image': image,
    'category': category,
    'form': form,
    'forms': [for (final item in forms) item.toJson()],
    'grams': grams,
    'measures': [for (final item in measures) item.toJson()],
    'kcal': kcal,
    'share': share,
  };
}

class DrugConflictDto {
  const DrugConflictDto({required this.first, required this.second, required this.firstSlug, required this.secondSlug, required this.severity, required this.reason, this.source});

  static DrugConflictDto read(Object? json, String at) {
    final map = readObject(json, at);
    return DrugConflictDto(
      first: readText(map['first'], '$at.first'),
      second: readText(map['second'], '$at.second'),
      firstSlug: readText(map['first_slug'], '$at.first_slug'),
      secondSlug: readText(map['second_slug'], '$at.second_slug'),
      severity: Severity.read(map['severity'], '$at.severity'),
      reason: readText(map['reason'], '$at.reason'),
      source: readMaybe(map['source'], (json) => SourceDto.read(json, '$at.source')),
    );
  }

  final String first;
  final String second;
  final String firstSlug;
  final String secondSlug;
  final Severity severity;
  final String reason;
  final SourceDto? source;

  Map<String, Object?> toJson() => {
    'first': first,
    'second': second,
    'first_slug': firstSlug,
    'second_slug': secondSlug,
    'severity': severity.wire,
    'reason': reason,
    'source': writeMaybe(source, (value) => value.toJson()),
  };
}

class FastCalendarDto {
  const FastCalendarDto({required this.today, this.place, required this.days, required this.fasts, this.next, this.method, required this.methods, this.night});

  static FastCalendarDto read(Object? json, String at) {
    final map = readObject(json, at);
    return FastCalendarDto(
      today: readText(map['today'], '$at.today'),
      place: readMaybe(map['place'], (json) => PlaceDto.read(json, '$at.place')),
      days: readList(map['days'], '$at.days', (json, at) => CalendarDayDto.read(json, at)),
      fasts: readList(map['fasts'], '$at.fasts', (json, at) => FastDto.read(json, at)),
      next: readMaybe(map['next'], (json) => CalendarDayDto.read(json, '$at.next')),
      method: readMaybe(map['method'], (json) => TimeMethodDto.read(json, '$at.method')),
      methods: readList(map['methods'], '$at.methods', (json, at) => TimeMethodDto.read(json, at)),
      night: readMaybe(map['night'], (json) => NightRule.read(json, '$at.night')),
    );
  }

  final String today;
  final PlaceDto? place;
  final List<CalendarDayDto> days;
  final List<FastDto> fasts;
  /// the next day of a fast in `keep` (or of Ramadan) whose iftar is still ahead
  final CalendarDayDto? next;
  final TimeMethodDto? method;
  /// what else the person may choose; one entry = nothing to choose
  final List<TimeMethodDto> methods;
  /// the rule in use for nights that never get dark; None where that cannot happen
  final NightRule? night;

  Map<String, Object?> toJson() => {
    'today': today,
    'place': writeMaybe(place, (value) => value.toJson()),
    'days': [for (final item in days) item.toJson()],
    'fasts': [for (final item in fasts) item.toJson()],
    'next': writeMaybe(next, (value) => value.toJson()),
    'method': writeMaybe(method, (value) => value.toJson()),
    'methods': [for (final item in methods) item.toJson()],
    'night': writeMaybe(night, (value) => value.wire),
  };
}

/// One day of the fast. A time is None when the official table lacks that day, or where the sun does not set or rise.
class FastDayDto {
  const FastDayDto({required this.number, required this.day, this.sehriEnds, this.fajr, this.iftar, this.sehriAt, this.iftarAt, required this.waterEnds});

  static FastDayDto read(Object? json, String at) {
    final map = readObject(json, at);
    return FastDayDto(
      number: readNumber(map['number'], '$at.number'),
      day: readText(map['day'], '$at.day'),
      sehriEnds: readMaybe(map['sehri_ends'], (json) => readText(json, '$at.sehri_ends')),
      fajr: readMaybe(map['fajr'], (json) => readText(json, '$at.fajr')),
      iftar: readMaybe(map['iftar'], (json) => readText(json, '$at.iftar')),
      sehriAt: readMaybe(map['sehri_at'], (json) => readText(json, '$at.sehri_at')),
      iftarAt: readMaybe(map['iftar_at'], (json) => readText(json, '$at.iftar_at')),
      waterEnds: readText(map['water_ends'], '$at.water_ends'),
    );
  }

  /// 1 = the first fast
  final num number;
  /// ISO date
  final String day;
  /// "HH:MM", 24-hour, local time
  final String? sehriEnds;
  final String? fajr;
  final String? iftar;
  /// the same moments with their offset
  final String? sehriAt;
  final String? iftarAt;
  /// when the water count of the night before this fast ends: with sehri, or at noon where its time is not known. Without an offset
  /// ("2027-02-09T12:00:00") it is by the device's own clock, as no place was chosen
  final String waterEnds;

  Map<String, Object?> toJson() => {
    'number': number,
    'day': day,
    'sehri_ends': sehriEnds,
    'fajr': fajr,
    'iftar': iftar,
    'sehri_at': sehriAt,
    'iftar_at': iftarAt,
    'water_ends': waterEnds,
  };
}

/// A kind of fast (or of day without one).
class FastDto {
  const FastDto({required this.slug, required this.kind, required this.stance, required this.name, required this.reason, this.pick, this.source, this.note, this.nextDay, this.nextLast});

  static FastDto read(Object? json, String at) {
    final map = readObject(json, at);
    return FastDto(
      slug: readText(map['slug'], '$at.slug'),
      kind: FastKind.read(map['kind'], '$at.kind'),
      stance: FastStance.read(map['stance'], '$at.stance'),
      name: readText(map['name'], '$at.name'),
      reason: readText(map['reason'], '$at.reason'),
      pick: readMaybe(map['pick'], (json) => readNumber(json, '$at.pick')),
      source: readMaybe(map['source'], (json) => SourceDto.read(json, '$at.source')),
      note: readMaybe(map['note'], (json) => readText(json, '$at.note')),
      nextDay: readMaybe(map['next_day'], (json) => readText(json, '$at.next_day')),
      nextLast: readMaybe(map['next_last'], (json) => readText(json, '$at.next_last')),
    );
  }

  final String slug;
  final FastKind kind;
  final FastStance stance;
  final String name;
  final String reason;
  /// any so many of its days; None = each of them
  final num? pick;
  final SourceDto? source;
  /// what the chosen school of law says, once a scholar has read it
  final String? note;
  /// when it comes round next: first and last day of that stretch
  final String? nextDay;
  final String? nextLast;

  Map<String, Object?> toJson() => {
    'slug': slug,
    'kind': kind.wire,
    'stance': stance.wire,
    'name': name,
    'reason': reason,
    'pick': pick,
    'source': writeMaybe(source, (value) => value.toJson()),
    'note': note,
    'next_day': nextDay,
    'next_last': nextLast,
  };
}

/// A sehri or iftar still to come.
class FastEventDto {
  const FastEventDto({required this.kind, required this.number, required this.day, required this.time, required this.at});

  static FastEventDto read(Object? json, String at) {
    final map = readObject(json, at);
    return FastEventDto(
      kind: FastMoment.read(map['kind'], '$at.kind'),
      number: readNumber(map['number'], '$at.number'),
      day: readText(map['day'], '$at.day'),
      time: readText(map['time'], '$at.time'),
      at: readText(map['at'], '$at.at'),
    );
  }

  final FastMoment kind;
  final num number;
  /// the day of the fast; far north an iftar can come after midnight, and `at` has the real date
  final String day;
  final String time;
  /// the same moment with its offset ("2027-02-09T05:18:00+06:00"), to count down on a device in any time zone
  final String at;

  Map<String, Object?> toJson() => {
    'kind': kind.wire,
    'number': number,
    'day': day,
    'time': time,
    'at': at,
  };
}

/// Does a fast come round with the week, or with the moon?
enum FastKind {
  weekly('weekly'),
  lunar('lunar'),

  /// a value this version of the app does not know yet
  unknown('');

  const FastKind(this.wire);

  /// the word the API uses
  final String wire;

  static FastKind read(Object? json, String at) {
    final text = readText(json, at);
    for (final value in values) {
      if (value.wire == text) return value;
    }
    return unknown;
  }
}

class FastMenuDto {
  const FastMenuDto({required this.days, required this.sets, required this.next, required this.treats});

  static FastMenuDto read(Object? json, String at) {
    final map = readObject(json, at);
    return FastMenuDto(
      days: readNumber(map['days'], '$at.days'),
      sets: readList(map['sets'], '$at.sets', (json, at) => readList(json, at, (json, at) => MenuMealDto.read(json, at))),
      next: readList(map['next'], '$at.next', (json, at) => MenuStepDto.read(json, at)),
      treats: readList(map['treats'], '$at.treats', (json, at) => MenuTreatDto.read(json, at)),
    );
  }

  /// how many fasts there are; fast n uses menu (n - 1) % menus + 1
  final num days;
  /// the menus in order, each with the mode's meals
  final List<List<MenuMealDto>> sets;
  /// the next three meals from now
  final List<MenuStepDto> next;
  final List<MenuTreatDto> treats;

  Map<String, Object?> toJson() => {
    'days': days,
    'sets': [for (final item in sets) [for (final item in item) item.toJson()]],
    'next': [for (final item in next) item.toJson()],
    'treats': [for (final item in treats) item.toJson()],
  };
}

/// The two moments a fasting day turns on: eating ends (sehri), eating begins (iftar).
enum FastMoment {
  sehri('sehri'),
  iftar('iftar'),

  /// a value this version of the app does not know yet
  unknown('');

  const FastMoment(this.wire);

  /// the word the API uses
  final String wire;

  static FastMoment read(Object? json, String at) {
    final text = readText(json, at);
    for (final value in values) {
      if (value.wire == text) return value;
    }
    return unknown;
  }
}

enum FastStance {
  obligatory('obligatory'),
  sunnah('sunnah'),
  forbidden('forbidden'),

  /// a value this version of the app does not know yet
  unknown('');

  const FastStance(this.wire);

  /// the word the API uses
  final String wire;

  static FastStance read(Object? json, String at) {
    final text = readText(json, at);
    for (final value in values) {
      if (value.wire == text) return value;
    }
    return unknown;
  }
}

class FastingChoiceDto {
  const FastingChoiceDto({this.place, this.method, this.night, this.madhab, required this.fasts, required this.doctorFirst});

  static FastingChoiceDto read(Object? json, String at) {
    final map = readObject(json, at);
    return FastingChoiceDto(
      place: readMaybe(map['place'], (json) => readText(json, '$at.place')),
      method: readMaybe(map['method'], (json) => readText(json, '$at.method')),
      night: readMaybe(map['night'], (json) => NightRule.read(json, '$at.night')),
      madhab: readMaybe(map['madhab'], (json) => Madhab.read(json, '$at.madhab')),
      fasts: readList(map['fasts'], '$at.fasts', (json, at) => readText(json, at)),
      doctorFirst: readList(map['doctor_first'], '$at.doctor_first', (json, at) => FastingReasonDto.read(json, at)),
    );
  }

  final String? place;
  /// slug of a method; None = as the country does
  final String? method;
  final NightRule? night;
  final Madhab? madhab;
  final List<String> fasts;
  /// why this person should see a doctor before fasting (empty = no reason known)
  final List<FastingReasonDto> doctorFirst;

  Map<String, Object?> toJson() => {
    'place': place,
    'method': method,
    'night': writeMaybe(night, (value) => value.wire),
    'madhab': writeMaybe(madhab, (value) => value.wire),
    'fasts': fasts,
    'doctor_first': [for (final item in doctorFirst) item.toJson()],
  };
}

/// Where a person fasts, their school of law and the voluntary fasts they keep.
class FastingChoiceInputDto {
  const FastingChoiceInputDto({this.place, this.method, this.night, this.madhab, required this.fasts});

  static FastingChoiceInputDto read(Object? json, String at) {
    final map = readObject(json, at);
    return FastingChoiceInputDto(
      place: readMaybe(map['place'], (json) => readText(json, '$at.place')),
      method: readMaybe(map['method'], (json) => readText(json, '$at.method')),
      night: readMaybe(map['night'], (json) => NightRule.read(json, '$at.night')),
      madhab: readMaybe(map['madhab'], (json) => Madhab.read(json, '$at.madhab')),
      fasts: readList(map['fasts'], '$at.fasts', (json, at) => readText(json, at)),
    );
  }

  final String? place;
  /// slug of a method; None = as the country does
  final String? method;
  final NightRule? night;
  final Madhab? madhab;
  final List<String> fasts;

  Map<String, Object?> toJson() => {
    'place': place,
    'method': method,
    'night': writeMaybe(night, (value) => value.wire),
    'madhab': writeMaybe(madhab, (value) => value.wire),
    'fasts': fasts,
  };
}

/// The fast that is on or comes next.
class FastingDto {
  const FastingDto({required this.mode, required this.name, required this.hijriYear, required this.firstDay, required this.lastDay, required this.confirmed, this.today, this.place, this.method, required this.days, required this.upcoming, this.source, this.timesOn});

  static FastingDto read(Object? json, String at) {
    final map = readObject(json, at);
    return FastingDto(
      mode: readText(map['mode'], '$at.mode'),
      name: readText(map['name'], '$at.name'),
      hijriYear: readNumber(map['hijri_year'], '$at.hijri_year'),
      firstDay: readText(map['first_day'], '$at.first_day'),
      lastDay: readText(map['last_day'], '$at.last_day'),
      confirmed: readSwitch(map['confirmed'], '$at.confirmed'),
      today: readMaybe(map['today'], (json) => readNumber(json, '$at.today')),
      place: readMaybe(map['place'], (json) => PlaceDto.read(json, '$at.place')),
      method: readMaybe(map['method'], (json) => TimeMethodDto.read(json, '$at.method')),
      days: readList(map['days'], '$at.days', (json, at) => FastDayDto.read(json, at)),
      upcoming: readList(map['upcoming'], '$at.upcoming', (json, at) => FastEventDto.read(json, at)),
      source: readMaybe(map['source'], (json) => SourceDto.read(json, '$at.source')),
      timesOn: readMaybe(map['times_on'], (json) => readText(json, '$at.times_on')),
    );
  }

  /// the mode's slug and name
  final String mode;
  final String name;
  final num hijriYear;
  final String firstDay;
  final String lastDay;
  /// false = the first day still depends on the moon
  final bool confirmed;
  /// today's fast; None before the first one
  final num? today;
  /// None = no place was asked for, and then there are no times
  final PlaceDto? place;
  /// how the times were worked out; None = they are from the official table
  final TimeMethodDto? method;
  final List<FastDayDto> days;
  /// every sehri and iftar still to come, the next one first
  final List<FastEventDto> upcoming;
  final SourceDto? source;
  /// ISO date the times were last loaded
  final String? timesOn;

  Map<String, Object?> toJson() => {
    'mode': mode,
    'name': name,
    'hijri_year': hijriYear,
    'first_day': firstDay,
    'last_day': lastDay,
    'confirmed': confirmed,
    'today': today,
    'place': writeMaybe(place, (value) => value.toJson()),
    'method': writeMaybe(method, (value) => value.toJson()),
    'days': [for (final item in days) item.toJson()],
    'upcoming': [for (final item in upcoming) item.toJson()],
    'source': writeMaybe(source, (value) => value.toJson()),
    'times_on': timesOn,
  };
}

/// A fast is near and this person should see a doctor first. Never says whether they may fast.
class FastingNoticeDto {
  const FastingNoticeDto({required this.mode, required this.name, required this.hijriYear, required this.firstDay, required this.confirmed, required this.daysLeft, required this.reasons, required this.conditions, required this.medicines});

  static FastingNoticeDto read(Object? json, String at) {
    final map = readObject(json, at);
    return FastingNoticeDto(
      mode: readText(map['mode'], '$at.mode'),
      name: readText(map['name'], '$at.name'),
      hijriYear: readNumber(map['hijri_year'], '$at.hijri_year'),
      firstDay: readText(map['first_day'], '$at.first_day'),
      confirmed: readSwitch(map['confirmed'], '$at.confirmed'),
      daysLeft: readNumber(map['days_left'], '$at.days_left'),
      reasons: readList(map['reasons'], '$at.reasons', (json, at) => FastingReasonDto.read(json, at)),
      conditions: readList(map['conditions'], '$at.conditions', (json, at) => readText(json, at)),
      medicines: readList(map['medicines'], '$at.medicines', (json, at) => readText(json, at)),
    );
  }

  /// the mode's slug, name and the Hijri year of the season
  final String mode;
  final String name;
  final num hijriYear;
  /// ISO date of the first fast
  final String firstDay;
  /// false = the day still depends on the moon
  final bool confirmed;
  final num daysLeft;
  final List<FastingReasonDto> reasons;
  /// what to take along to the doctor
  final List<String> conditions;
  final List<String> medicines;

  Map<String, Object?> toJson() => {
    'mode': mode,
    'name': name,
    'hijri_year': hijriYear,
    'first_day': firstDay,
    'confirmed': confirmed,
    'days_left': daysLeft,
    'reasons': [for (final item in reasons) item.toJson()],
    'conditions': conditions,
    'medicines': medicines,
  };
}

/// One reason to see a doctor before the fast.
class FastingReasonDto {
  const FastingReasonDto({required this.title, required this.reason, this.source, required this.noted});

  static FastingReasonDto read(Object? json, String at) {
    final map = readObject(json, at);
    return FastingReasonDto(
      title: readText(map['title'], '$at.title'),
      reason: readText(map['reason'], '$at.reason'),
      source: readMaybe(map['source'], (json) => SourceDto.read(json, '$at.source')),
      noted: readSwitch(map['noted'], '$at.noted'),
    );
  }

  final String title;
  final String reason;
  final SourceDto? source;
  final bool noted;

  Map<String, Object?> toJson() => {
    'title': title,
    'reason': reason,
    'source': writeMaybe(source, (value) => value.toJson()),
    'noted': noted,
  };
}

/// A tier feature: a count (-1 = unlimited) or a switch (1 / 0). Enforced by the API, not only hidden in the page.
enum FeatureKey {
  profiles('profiles'),
  conditions('conditions'),
  suggestions('suggestions'),
  mealAlternatives('meal_alternatives'),
  dietModes('diet_modes'),
  medicines('medicines'),
  history('history'),
  reports('reports'),
  mealLog('meal_log'),
  chartsPack('charts_pack'),
  weeklyReport('weekly_report'),
  familySharing('family_sharing'),
  dataExport('data_export'),
  spotlight('spotlight'),
  treatDay('treat_day'),
  dishes('dishes'),

  /// a value this version of the app does not know yet
  unknown('');

  const FeatureKey(this.wire);

  /// the word the API uses
  final String wire;

  static FeatureKey read(Object? json, String at) {
    final text = readText(json, at);
    for (final value in values) {
      if (value.wire == text) return value;
    }
    return unknown;
  }
}

/// A feature's value: a count (-1 = unlimited) or a switch (1 / 0).
class FeatureValueDto {
  const FeatureValueDto({required this.feature, required this.value});

  static FeatureValueDto read(Object? json, String at) {
    final map = readObject(json, at);
    return FeatureValueDto(
      feature: FeatureKey.read(map['feature'], '$at.feature'),
      value: readNumber(map['value'], '$at.value'),
    );
  }

  final FeatureKey feature;
  final num value;

  Map<String, Object?> toJson() => {
    'feature': feature.wire,
    'value': value,
  };
}

class FoodBoardDto {
  const FoodBoardDto({required this.avoid, required this.limit, required this.ok, required this.recommended});

  static FoodBoardDto read(Object? json, String at) {
    final map = readObject(json, at);
    return FoodBoardDto(
      avoid: readList(map['avoid'], '$at.avoid', (json, at) => FoodItemDto.read(json, at)),
      limit: readList(map['limit'], '$at.limit', (json, at) => FoodItemDto.read(json, at)),
      ok: readList(map['ok'], '$at.ok', (json, at) => FoodItemDto.read(json, at)),
      recommended: readList(map['recommended'], '$at.recommended', (json, at) => FoodItemDto.read(json, at)),
    );
  }

  final List<FoodItemDto> avoid;
  final List<FoodItemDto> limit;
  final List<FoodItemDto> ok;
  final List<FoodItemDto> recommended;

  Map<String, Object?> toJson() => {
    'avoid': [for (final item in avoid) item.toJson()],
    'limit': [for (final item in limit) item.toJson()],
    'ok': [for (final item in ok) item.toJson()],
    'recommended': [for (final item in recommended) item.toJson()],
  };
}

class FoodConditionVerdictDto {
  const FoodConditionVerdictDto({required this.condition, required this.verdict, required this.reason, required this.ruleId, this.source, this.reviewedOn});

  static FoodConditionVerdictDto read(Object? json, String at) {
    final map = readObject(json, at);
    return FoodConditionVerdictDto(
      condition: ConditionTagDto.read(map['condition'], '$at.condition'),
      verdict: Verdict.read(map['verdict'], '$at.verdict'),
      reason: readText(map['reason'], '$at.reason'),
      ruleId: readNumber(map['rule_id'], '$at.rule_id'),
      source: readMaybe(map['source'], (json) => SourceDto.read(json, '$at.source')),
      reviewedOn: readMaybe(map['reviewed_on'], (json) => readText(json, '$at.reviewed_on')),
    );
  }

  final ConditionTagDto condition;
  final Verdict verdict;
  final String reason;
  final num ruleId;
  /// the rule's own source, else the first source of its condition
  final SourceDto? source;
  final String? reviewedOn;

  Map<String, Object?> toJson() => {
    'condition': condition.toJson(),
    'verdict': verdict.wire,
    'reason': reason,
    'rule_id': ruleId,
    'source': writeMaybe(source, (value) => value.toJson()),
    'reviewed_on': reviewedOn,
  };
}

class FoodConflictDto {
  const FoodConflictDto({required this.medicine, required this.item, required this.foods, required this.inPlan, required this.severity, required this.advice, this.source});

  static FoodConflictDto read(Object? json, String at) {
    final map = readObject(json, at);
    return FoodConflictDto(
      medicine: readText(map['medicine'], '$at.medicine'),
      item: readText(map['item'], '$at.item'),
      foods: readList(map['foods'], '$at.foods', (json, at) => readList(json, at, (json, at) => readText(json, at))),
      inPlan: readList(map['in_plan'], '$at.in_plan', (json, at) => readText(json, at)),
      severity: Severity.read(map['severity'], '$at.severity'),
      advice: readText(map['advice'], '$at.advice'),
      source: readMaybe(map['source'], (json) => SourceDto.read(json, '$at.source')),
    );
  }

  final String medicine;
  final String item;
  /// catalogue foods it concerns (slug, name), linked on the page
  final List<List<String>> foods;
  /// of those, the ones in this plan's lists
  final List<String> inPlan;
  final Severity severity;
  final String advice;
  final SourceDto? source;

  Map<String, Object?> toJson() => {
    'medicine': medicine,
    'item': item,
    'foods': foods,
    'in_plan': inPlan,
    'severity': severity.wire,
    'advice': advice,
    'source': writeMaybe(source, (value) => value.toJson()),
  };
}

class FoodDetailDto {
  const FoodDetailDto({required this.slug, required this.name, this.image, this.cutout, required this.origin, required this.season, required this.inSeason, this.ageFromMonths, required this.photos, required this.variants, this.bestWay, this.glycemic, required this.category, this.subcategory, required this.recipes, required this.verdicts, required this.mealSlots, required this.swaps, required this.pairs, required this.sources});

  static FoodDetailDto read(Object? json, String at) {
    final map = readObject(json, at);
    return FoodDetailDto(
      slug: readText(map['slug'], '$at.slug'),
      name: readText(map['name'], '$at.name'),
      image: readMaybe(map['image'], (json) => readText(json, '$at.image')),
      cutout: readMaybe(map['cutout'], (json) => readText(json, '$at.cutout')),
      origin: FoodOrigin.read(map['origin'], '$at.origin'),
      season: readList(map['season'], '$at.season', (json, at) => readNumber(json, at)),
      inSeason: readSwitch(map['in_season'], '$at.in_season'),
      ageFromMonths: readMaybe(map['age_from_months'], (json) => readNumber(json, '$at.age_from_months')),
      photos: readList(map['photos'], '$at.photos', (json, at) => FoodPhotoDto.read(json, at)),
      variants: readList(map['variants'], '$at.variants', (json, at) => FoodVariantDto.read(json, at)),
      bestWay: readMaybe(map['best_way'], (json) => readText(json, '$at.best_way')),
      glycemic: readMaybe(map['glycemic'], (json) => GlycemicDto.read(json, '$at.glycemic')),
      category: CategoryDto.read(map['category'], '$at.category'),
      subcategory: readMaybe(map['subcategory'], (json) => SubcategoryDto.read(json, '$at.subcategory')),
      recipes: readList(map['recipes'], '$at.recipes', (json, at) => RecipeCardDto.read(json, at)),
      verdicts: readList(map['verdicts'], '$at.verdicts', (json, at) => FoodConditionVerdictDto.read(json, at)),
      mealSlots: readList(map['meal_slots'], '$at.meal_slots', (json, at) => MealSlotBriefDto.read(json, at)),
      swaps: readList(map['swaps'], '$at.swaps', (json, at) => FoodSwapDto.read(json, at)),
      pairs: readList(map['pairs'], '$at.pairs', (json, at) => FoodPairDto.read(json, at)),
      sources: readList(map['sources'], '$at.sources', (json, at) => SourceDto.read(json, at)),
    );
  }

  final String slug;
  final String name;
  final String? image;
  /// the same food as a transparent image (no background), when one exists
  final String? cutout;
  final FoodOrigin origin;
  final List<num> season;
  final bool inSeason;
  /// months from birth from which the food suits a baby (0 = from birth, 6 = about six months, 12 = one year); None = no age stated
  final num? ageFromMonths;
  /// the gallery: every picture of the food in order (the main photo and the cut-out first when they exist)
  final List<FoodPhotoDto> photos;
  final List<FoodVariantDto> variants;
  /// slug of the lightest way to cook it (least added fat, then fewest calories); None with one method only
  final String? bestWay;
  /// blood-sugar effect of the food as usually eaten (its default variant), when a glycemic index was measured
  final GlycemicDto? glycemic;
  final CategoryDto category;
  final SubcategoryDto? subcategory;
  /// recipes that use this food
  final List<RecipeCardDto> recipes;
  final List<FoodConditionVerdictDto> verdicts;
  final List<MealSlotBriefDto> mealSlots;
  final List<FoodSwapDto> swaps;
  /// foods that go well with this one, and foods better not eaten with it (helpful kinds first)
  final List<FoodPairDto> pairs;
  final List<SourceDto> sources;

  Map<String, Object?> toJson() => {
    'slug': slug,
    'name': name,
    'image': image,
    'cutout': cutout,
    'origin': origin.wire,
    'season': season,
    'in_season': inSeason,
    'age_from_months': ageFromMonths,
    'photos': [for (final item in photos) item.toJson()],
    'variants': [for (final item in variants) item.toJson()],
    'best_way': bestWay,
    'glycemic': writeMaybe(glycemic, (value) => value.toJson()),
    'category': category.toJson(),
    'subcategory': writeMaybe(subcategory, (value) => value.toJson()),
    'recipes': [for (final item in recipes) item.toJson()],
    'verdicts': [for (final item in verdicts) item.toJson()],
    'meal_slots': [for (final item in mealSlots) item.toJson()],
    'swaps': [for (final item in swaps) item.toJson()],
    'pairs': [for (final item in pairs) item.toJson()],
    'sources': [for (final item in sources) item.toJson()],
  };
}

class FoodItemDto {
  const FoodItemDto({required this.slug, required this.name, this.image, this.cutout, required this.category, required this.reason});

  static FoodItemDto read(Object? json, String at) {
    final map = readObject(json, at);
    return FoodItemDto(
      slug: readText(map['slug'], '$at.slug'),
      name: readText(map['name'], '$at.name'),
      image: readMaybe(map['image'], (json) => readText(json, '$at.image')),
      cutout: readMaybe(map['cutout'], (json) => readText(json, '$at.cutout')),
      category: readText(map['category'], '$at.category'),
      reason: readText(map['reason'], '$at.reason'),
    );
  }

  final String slug;
  final String name;
  final String? image;
  /// the same food as a transparent image (no background), when one exists
  final String? cutout;
  final String category;
  final String reason;

  Map<String, Object?> toJson() => {
    'slug': slug,
    'name': name,
    'image': image,
    'cutout': cutout,
    'category': category,
    'reason': reason,
  };
}

/// Where a food usually comes from in the country pack (shown as a badge; never changes a verdict).
enum FoodOrigin {
  local('local'),
  imported('imported'),

  /// a value this version of the app does not know yet
  unknown('');

  const FoodOrigin(this.wire);

  /// the word the API uses
  final String wire;

  static FoodOrigin read(Object? json, String at) {
    final text = readText(json, at);
    for (final value in values) {
      if (value.wire == text) return value;
    }
    return unknown;
  }
}

/// A pair seen from one food: the other food, how they relate and why.
class FoodPairDto {
  const FoodPairDto({required this.id, required this.relation, required this.withValue, required this.reason, this.source});

  static FoodPairDto read(Object? json, String at) {
    final map = readObject(json, at);
    return FoodPairDto(
      id: readNumber(map['id'], '$at.id'),
      relation: PairKind.read(map['relation'], '$at.relation'),
      withValue: PairFoodDto.read(map['with'], '$at.with'),
      reason: readText(map['reason'], '$at.reason'),
      source: readMaybe(map['source'], (json) => SourceDto.read(json, '$at.source')),
    );
  }

  final num id;
  final PairKind relation;
  final PairFoodDto withValue;
  final String reason;
  final SourceDto? source;

  Map<String, Object?> toJson() => {
    'id': id,
    'relation': relation.wire,
    'with': withValue.toJson(),
    'reason': reason,
    'source': writeMaybe(source, (value) => value.toJson()),
  };
}

/// One picture in a food's gallery.
class FoodPhotoDto {
  const FoodPhotoDto({required this.url, required this.transparent, this.variant});

  static FoodPhotoDto read(Object? json, String at) {
    final map = readObject(json, at);
    return FoodPhotoDto(
      url: readText(map['url'], '$at.url'),
      transparent: readSwitch(map['transparent'], '$at.transparent'),
      variant: readMaybe(map['variant'], (json) => readText(json, '$at.variant')),
    );
  }

  final String url;
  /// a cut-out with no background (placed straight on the page) rather than a photo
  final bool transparent;
  /// the way of cooking it shows, when it shows one
  final String? variant;

  Map<String, Object?> toJson() => {
    'url': url,
    'transparent': transparent,
    'variant': variant,
  };
}

class FoodSearchDto {
  const FoodSearchDto({required this.slug, required this.name, this.image, this.cutout, required this.origin, required this.season, required this.inSeason, required this.category, this.subcategory, this.gi, this.ageFromMonths, this.macros, required this.hasSwaps, required this.verdicts});

  static FoodSearchDto read(Object? json, String at) {
    final map = readObject(json, at);
    return FoodSearchDto(
      slug: readText(map['slug'], '$at.slug'),
      name: readText(map['name'], '$at.name'),
      image: readMaybe(map['image'], (json) => readText(json, '$at.image')),
      cutout: readMaybe(map['cutout'], (json) => readText(json, '$at.cutout')),
      origin: FoodOrigin.read(map['origin'], '$at.origin'),
      season: readList(map['season'], '$at.season', (json, at) => readNumber(json, at)),
      inSeason: readSwitch(map['in_season'], '$at.in_season'),
      category: readText(map['category'], '$at.category'),
      subcategory: readMaybe(map['subcategory'], (json) => readText(json, '$at.subcategory')),
      gi: readMaybe(map['gi'], (json) => readNumber(json, '$at.gi')),
      ageFromMonths: readMaybe(map['age_from_months'], (json) => readNumber(json, '$at.age_from_months')),
      macros: readMaybe(map['macros'], (json) => MacrosDto.read(json, '$at.macros')),
      hasSwaps: readSwitch(map['has_swaps'], '$at.has_swaps'),
      verdicts: readList(map['verdicts'], '$at.verdicts', (json, at) => FoodVerdictDto.read(json, at)),
    );
  }

  final String slug;
  final String name;
  final String? image;
  /// the same food as a transparent image (no background), when one exists
  final String? cutout;
  final FoodOrigin origin;
  /// typical months in season (1-12); empty = not seasonal
  final List<num> season;
  final bool inSeason;
  final String category;
  final String? subcategory;
  /// glycemic index (glucose = 100) when measured
  final num? gi;
  /// months from birth from which the food suits a baby (0 = from birth, 6 = about six months, 12 = one year); None = no age stated
  final num? ageFromMonths;
  /// energy and macronutrients per 100 g of the usual form, when the dataset has them
  final MacrosDto? macros;
  /// its page offers better choices from the same group (`swaps`)
  final bool hasSwaps;
  final List<FoodVerdictDto> verdicts;

  Map<String, Object?> toJson() => {
    'slug': slug,
    'name': name,
    'image': image,
    'cutout': cutout,
    'origin': origin.wire,
    'season': season,
    'in_season': inSeason,
    'category': category,
    'subcategory': subcategory,
    'gi': gi,
    'age_from_months': ageFromMonths,
    'macros': writeMaybe(macros, (value) => value.toJson()),
    'has_swaps': hasSwaps,
    'verdicts': [for (final item in verdicts) item.toJson()],
  };
}

class FoodSwapDto {
  const FoodSwapDto({required this.slug, required this.name, this.image, this.cutout, required this.recommendedFor});

  static FoodSwapDto read(Object? json, String at) {
    final map = readObject(json, at);
    return FoodSwapDto(
      slug: readText(map['slug'], '$at.slug'),
      name: readText(map['name'], '$at.name'),
      image: readMaybe(map['image'], (json) => readText(json, '$at.image')),
      cutout: readMaybe(map['cutout'], (json) => readText(json, '$at.cutout')),
      recommendedFor: readNumber(map['recommended_for'], '$at.recommended_for'),
    );
  }

  final String slug;
  final String name;
  final String? image;
  /// the same food as a transparent image (no background), when one exists
  final String? cutout;
  /// how many conditions recommend it
  final num recommendedFor;

  Map<String, Object?> toJson() => {
    'slug': slug,
    'name': name,
    'image': image,
    'cutout': cutout,
    'recommended_for': recommendedFor,
  };
}

/// How a medicine is taken relative to food (from its label, or as the person's doctor said).
enum FoodTiming {
  emptyStomach('empty_stomach'),
  beforeFood('before_food'),
  withFood('with_food'),
  afterFood('after_food'),
  any('any'),

  /// a value this version of the app does not know yet
  unknown('');

  const FoodTiming(this.wire);

  /// the word the API uses
  final String wire;

  static FoodTiming read(Object? json, String at) {
    final text = readText(json, at);
    for (final value in values) {
      if (value.wire == text) return value;
    }
    return unknown;
  }
}

class FoodVariantDto {
  const FoodVariantDto({required this.slug, required this.name, required this.isDefault, required this.per100g, required this.source, this.sourceUrl, this.method, this.fat, this.versusDefault, required this.verdicts, this.glycemic, this.cookScore, this.photo});

  static FoodVariantDto read(Object? json, String at) {
    final map = readObject(json, at);
    return FoodVariantDto(
      slug: readText(map['slug'], '$at.slug'),
      name: readText(map['name'], '$at.name'),
      isDefault: readSwitch(map['is_default'], '$at.is_default'),
      per100g: NutrientsDto.read(map['per_100g'], '$at.per_100g'),
      source: readText(map['source'], '$at.source'),
      sourceUrl: readMaybe(map['source_url'], (json) => readText(json, '$at.source_url')),
      method: readMaybe(map['method'], (json) => CookingMethod.read(json, '$at.method')),
      fat: readMaybe(map['fat'], (json) => CookingFat.read(json, '$at.fat')),
      versusDefault: readMaybe(map['versus_default'], (json) => VariantDeltaDto.read(json, '$at.versus_default')),
      verdicts: readList(map['verdicts'], '$at.verdicts', (json, at) => VariantVerdictDto.read(json, at)),
      glycemic: readMaybe(map['glycemic'], (json) => GlycemicDto.read(json, '$at.glycemic')),
      cookScore: readMaybe(map['cook_score'], (json) => readNumber(json, '$at.cook_score')),
      photo: readMaybe(map['photo'], (json) => FoodPhotoDto.read(json, '$at.photo')),
    );
  }

  final String slug;
  final String name;
  final bool isDefault;
  final NutrientsDto per100g;
  /// e.g. "USDA FoodData Central #171477"
  final String source;
  final String? sourceUrl;
  /// how it was cooked (None for cuts, oils, drinks…)
  final CookingMethod? method;
  /// fat the cooking adds: none / little / added / deep
  final CookingFat? fat;
  /// calories and fat per 100 g against the food's plain (default) version
  final VariantDeltaDto? versusDefault;
  /// conditions for which this way of cooking is stricter than the food itself
  final List<VariantVerdictDto> verdicts;
  /// how this way of cooking raises blood sugar, when a glycemic index was measured for it
  final GlycemicDto? glycemic;
  /// 0-100: how light the way of cooking is (100 = no added fat, 10 = deep-fried); None when the method is unknown
  final num? cookScore;
  /// a picture of the food cooked this way, when the gallery has one
  final FoodPhotoDto? photo;

  Map<String, Object?> toJson() => {
    'slug': slug,
    'name': name,
    'is_default': isDefault,
    'per_100g': per100g.toJson(),
    'source': source,
    'source_url': sourceUrl,
    'method': writeMaybe(method, (value) => value.wire),
    'fat': writeMaybe(fat, (value) => value.wire),
    'versus_default': writeMaybe(versusDefault, (value) => value.toJson()),
    'verdicts': [for (final item in verdicts) item.toJson()],
    'glycemic': writeMaybe(glycemic, (value) => value.toJson()),
    'cook_score': cookScore,
    'photo': writeMaybe(photo, (value) => value.toJson()),
  };
}

class FoodVerdictDto {
  const FoodVerdictDto({required this.condition, required this.verdict, required this.reason});

  static FoodVerdictDto read(Object? json, String at) {
    final map = readObject(json, at);
    return FoodVerdictDto(
      condition: readText(map['condition'], '$at.condition'),
      verdict: Verdict.read(map['verdict'], '$at.verdict'),
      reason: readText(map['reason'], '$at.reason'),
    );
  }

  final String condition;
  final Verdict verdict;
  final String reason;

  Map<String, Object?> toJson() => {
    'condition': condition,
    'verdict': verdict.wire,
    'reason': reason,
  };
}

/// The first screen of the home page: how much there is to look up, and today's food.
class FrontDto {
  const FrontDto({required this.foods, required this.recipes, required this.inSeason, this.pick});

  static FrontDto read(Object? json, String at) {
    final map = readObject(json, at);
    return FrontDto(
      foods: readNumber(map['foods'], '$at.foods'),
      recipes: readNumber(map['recipes'], '$at.recipes'),
      inSeason: readNumber(map['in_season'], '$at.in_season'),
      pick: readMaybe(map['pick'], (json) => FrontPickDto.read(json, '$at.pick')),
    );
  }

  final num foods;
  final num recipes;
  final num inSeason;
  /// one food a day, the same for everyone: in season, pictured without a background, advised somewhere, to be avoided nowhere
  final FrontPickDto? pick;

  Map<String, Object?> toJson() => {
    'foods': foods,
    'recipes': recipes,
    'in_season': inSeason,
    'pick': writeMaybe(pick, (value) => value.toJson()),
  };
}

class FrontPickDto {
  const FrontPickDto({required this.slug, required this.name, required this.cutout, required this.helps});

  static FrontPickDto read(Object? json, String at) {
    final map = readObject(json, at);
    return FrontPickDto(
      slug: readText(map['slug'], '$at.slug'),
      name: readText(map['name'], '$at.name'),
      cutout: readText(map['cutout'], '$at.cutout'),
      helps: readNumber(map['helps'], '$at.helps'),
    );
  }

  final String slug;
  final String name;
  final String cutout;
  /// for how many conditions it is advised
  final num helps;

  Map<String, Object?> toJson() => {
    'slug': slug,
    'name': name,
    'cutout': cutout,
    'helps': helps,
  };
}

enum Gender {
  male('male'),
  female('female'),
  other('other'),

  /// a value this version of the app does not know yet
  unknown('');

  const Gender(this.wire);

  /// the word the API uses
  final String wire;

  static Gender read(Object? json, String at) {
    final text = readText(json, at);
    for (final value in values) {
      if (value.wire == text) return value;
    }
    return unknown;
  }
}

class GenericBriefDto {
  const GenericBriefDto({required this.slug, required this.name, required this.groupSlug, required this.group, required this.foodTiming, required this.howToTake, this.source});

  static GenericBriefDto read(Object? json, String at) {
    final map = readObject(json, at);
    return GenericBriefDto(
      slug: readText(map['slug'], '$at.slug'),
      name: readText(map['name'], '$at.name'),
      groupSlug: readText(map['group_slug'], '$at.group_slug'),
      group: readText(map['group'], '$at.group'),
      foodTiming: FoodTiming.read(map['food_timing'], '$at.food_timing'),
      howToTake: readText(map['how_to_take'], '$at.how_to_take'),
      source: readMaybe(map['source'], (json) => SourceDto.read(json, '$at.source')),
    );
  }

  final String slug;
  final String name;
  final String groupSlug;
  final String group;
  final FoodTiming foodTiming;
  final String howToTake;
  final SourceDto? source;

  Map<String, Object?> toJson() => {
    'slug': slug,
    'name': name,
    'group_slug': groupSlug,
    'group': group,
    'food_timing': foodTiming.wire,
    'how_to_take': howToTake,
    'source': writeMaybe(source, (value) => value.toJson()),
  };
}

/// Glycemic index band (glucose = 100): low 55 or less, medium 56-69, high 70 or more.
enum GlycemicBand {
  low('low'),
  medium('medium'),
  high('high'),

  /// a value this version of the app does not know yet
  unknown('');

  const GlycemicBand(this.wire);

  /// the word the API uses
  final String wire;

  static GlycemicBand read(Object? json, String at) {
    final text = readText(json, at);
    for (final value in values) {
      if (value.wire == text) return value;
    }
    return unknown;
  }
}

/// Blood-sugar effect from a published glycemic index and this food's own carbohydrate.
class GlycemicDto {
  const GlycemicDto({required this.gi, required this.band, this.availableCarbG, this.loadPer100g, this.loadBand, this.source});

  static GlycemicDto read(Object? json, String at) {
    final map = readObject(json, at);
    return GlycemicDto(
      gi: readNumber(map['gi'], '$at.gi'),
      band: GlycemicBand.read(map['band'], '$at.band'),
      availableCarbG: readMaybe(map['available_carb_g'], (json) => readNumber(json, '$at.available_carb_g')),
      loadPer100g: readMaybe(map['load_per_100g'], (json) => readNumber(json, '$at.load_per_100g')),
      loadBand: readMaybe(map['load_band'], (json) => GlycemicBand.read(json, '$at.load_band')),
      source: readMaybe(map['source'], (json) => SourceDto.read(json, '$at.source')),
    );
  }

  /// glycemic index, glucose = 100
  final num gi;
  final GlycemicBand band;
  /// carbohydrate minus fibre per 100 g (what raises blood sugar)
  final num? availableCarbG;
  /// glycemic load of 100 g: GI x available carbohydrate / 100
  final num? loadPer100g;
  final GlycemicBand? loadBand;
  final SourceDto? source;

  Map<String, Object?> toJson() => {
    'gi': gi,
    'band': band.wire,
    'available_carb_g': availableCarbG,
    'load_per_100g': loadPer100g,
    'load_band': writeMaybe(loadBand, (value) => value.wire),
    'source': writeMaybe(source, (value) => value.toJson()),
  };
}

class HabitDto {
  const HabitDto({required this.icon, required this.title, required this.detail, this.condition});

  static HabitDto read(Object? json, String at) {
    final map = readObject(json, at);
    return HabitDto(
      icon: readText(map['icon'], '$at.icon'),
      title: readText(map['title'], '$at.title'),
      detail: readText(map['detail'], '$at.detail'),
      condition: readMaybe(map['condition'], (json) => ConditionTagDto.read(json, '$at.condition')),
    );
  }

  final String icon;
  final String title;
  final String detail;
  final ConditionTagDto? condition;

  Map<String, Object?> toJson() => {
    'icon': icon,
    'title': title,
    'detail': detail,
    'condition': writeMaybe(condition, (value) => value.toJson()),
  };
}

/// `idea` None = nothing fits what was asked.
class IdeaAnswerDto {
  const IdeaAnswerDto({this.idea});

  static IdeaAnswerDto read(Object? json, String at) {
    final map = readObject(json, at);
    return IdeaAnswerDto(
      idea: readMaybe(map['idea'], (json) => IdeaDto.read(json, '$at.idea')),
    );
  }

  final IdeaDto? idea;

  Map<String, Object?> toJson() => {
    'idea': writeMaybe(idea, (value) => value.toJson()),
  };
}

class IdeaAskDto {
  const IdeaAskDto({this.mood, this.kind, this.minutes, required this.servings, required this.conditions, required this.allergens, required this.without, required this.have, this.budget, this.seed, required this.seen});

  static IdeaAskDto read(Object? json, String at) {
    final map = readObject(json, at);
    return IdeaAskDto(
      mood: readMaybe(map['mood'], (json) => readText(json, '$at.mood')),
      kind: readMaybe(map['kind'], (json) => RecipeKind.read(json, '$at.kind')),
      minutes: readMaybe(map['minutes'], (json) => readNumber(json, '$at.minutes')),
      servings: readNumber(map['servings'], '$at.servings'),
      conditions: readList(map['conditions'], '$at.conditions', (json, at) => readText(json, at)),
      allergens: readList(map['allergens'], '$at.allergens', (json, at) => Allergen.read(json, at)),
      without: readList(map['without'], '$at.without', (json, at) => readText(json, at)),
      have: readList(map['have'], '$at.have', (json, at) => readText(json, at)),
      budget: readMaybe(map['budget'], (json) => Budget.read(json, '$at.budget')),
      seed: readMaybe(map['seed'], (json) => readNumber(json, '$at.seed')),
      seen: readList(map['seen'], '$at.seen', (json, at) => readText(json, at)),
    );
  }

  /// None = any
  final String? mood;
  final RecipeKind? kind;
  /// the most time there is, washing and cutting included
  final num? minutes;
  /// 1 to 12; 0 or left out = 2
  final num servings;
  /// slugs; nothing these conditions mark "avoid" goes in
  final List<String> conditions;
  final List<Allergen> allergens;
  /// foods that must not be in it
  final List<String> without;
  /// foods that are at home and come first
  final List<String> have;
  final Budget? budget;
  /// the same seed and the same question give the same dish; None = a new one
  final num? seed;
  /// patterns shown before, latest last: others come first
  final List<String> seen;

  Map<String, Object?> toJson() => {
    'mood': mood,
    'kind': writeMaybe(kind, (value) => value.wire),
    'minutes': minutes,
    'servings': servings,
    'conditions': conditions,
    'allergens': [for (final item in allergens) item.wire],
    'without': without,
    'have': have,
    'budget': writeMaybe(budget, (value) => value.wire),
    'seed': seed,
    'seen': seen,
  };
}

class IdeaDto {
  const IdeaDto({required this.seed, required this.pattern, required this.recipe, required this.figures, required this.ask, required this.why, required this.withoutAdvice});

  static IdeaDto read(Object? json, String at) {
    final map = readObject(json, at);
    return IdeaDto(
      seed: readNumber(map['seed'], '$at.seed'),
      pattern: readText(map['pattern'], '$at.pattern'),
      recipe: RecipeDto.read(map['recipe'], '$at.recipe'),
      figures: DishFiguresDto.read(map['figures'], '$at.figures'),
      ask: DishAskDto.read(map['ask'], '$at.ask'),
      why: readList(map['why'], '$at.why', (json, at) => IdeaWhyDto.read(json, at)),
      withoutAdvice: readList(map['without_advice'], '$at.without_advice', (json, at) => readText(json, at)),
    );
  }

  final num seed;
  /// for `seen` of the next question
  final String pattern;
  /// a recipe like any other: cook mode takes it
  final RecipeDto recipe;
  final DishFiguresDto figures;
  /// the same dish for the recipe maker
  final DishAskDto ask;
  final List<IdeaWhyDto> why;
  /// foods in it nobody has judged yet for a chosen condition
  final List<String> withoutAdvice;

  Map<String, Object?> toJson() => {
    'seed': seed,
    'pattern': pattern,
    'recipe': recipe.toJson(),
    'figures': figures.toJson(),
    'ask': ask.toJson(),
    'why': [for (final item in why) item.toJson()],
    'without_advice': withoutAdvice,
  };
}

/// Why a food is in a dish that was put together (services/ideas).
enum IdeaReason {
  atHome('at_home'),
  season('season'),
  advised('advised'),

  /// a value this version of the app does not know yet
  unknown('');

  const IdeaReason(this.wire);

  /// the word the API uses
  final String wire;

  static IdeaReason read(Object? json, String at) {
    final text = readText(json, at);
    for (final value in values) {
      if (value.wire == text) return value;
    }
    return unknown;
  }
}

class IdeaWhyDto {
  const IdeaWhyDto({required this.reason, required this.foods});

  static IdeaWhyDto read(Object? json, String at) {
    final map = readObject(json, at);
    return IdeaWhyDto(
      reason: IdeaReason.read(map['reason'], '$at.reason'),
      foods: readList(map['foods'], '$at.foods', (json, at) => readText(json, at)),
    );
  }

  final IdeaReason reason;
  final List<String> foods;

  Map<String, Object?> toJson() => {
    'reason': reason.wire,
    'foods': foods,
  };
}

class IngredientDto {
  const IngredientDto({required this.amount, required this.item, this.food, this.foodName});

  static IngredientDto read(Object? json, String at) {
    final map = readObject(json, at);
    return IngredientDto(
      amount: readText(map['amount'], '$at.amount'),
      item: readText(map['item'], '$at.item'),
      food: readMaybe(map['food'], (json) => readText(json, '$at.food')),
      foodName: readMaybe(map['food_name'], (json) => readText(json, '$at.food_name')),
    );
  }

  final String amount;
  final String item;
  /// the catalogue food, linked, when the ingredient is one
  final String? food;
  final String? foodName;

  Map<String, Object?> toJson() => {
    'amount': amount,
    'item': item,
    'food': food,
    'food_name': foodName,
  };
}

/// A finding from one criterion: where the value sits against its published range, in words, cited.
class InsightDto {
  const InsightDto({required this.criterion, required this.band, required this.value, required this.title, required this.detail, this.source, this.suggests});

  static InsightDto read(Object? json, String at) {
    final map = readObject(json, at);
    return InsightDto(
      criterion: Criterion.read(map['criterion'], '$at.criterion'),
      band: Band.read(map['band'], '$at.band'),
      value: readText(map['value'], '$at.value'),
      title: readText(map['title'], '$at.title'),
      detail: readText(map['detail'], '$at.detail'),
      source: readMaybe(map['source'], (json) => SourceDto.read(json, '$at.source')),
      suggests: readMaybe(map['suggests'], (json) => ConditionTagDto.read(json, '$at.suggests')),
    );
  }

  final Criterion criterion;
  final Band band;
  /// the number it is about, with its unit ("BMI 27.1", "HbA1c 6.1 %")
  final String value;
  final String title;
  final String detail;
  final SourceDto? source;
  /// a condition page worth opening for this finding (a pointer, never a diagnosis)
  final ConditionTagDto? suggests;

  Map<String, Object?> toJson() => {
    'criterion': criterion.wire,
    'band': band.wire,
    'value': value,
    'title': title,
    'detail': detail,
    'source': writeMaybe(source, (value) => value.toJson()),
    'suggests': writeMaybe(suggests, (value) => value.toJson()),
  };
}

/// A dish kept in the account.
class KeptDishDto {
  const KeptDishDto({required this.key, required this.name, required this.servings, required this.method, this.kcal, required this.parts});

  static KeptDishDto read(Object? json, String at) {
    final map = readObject(json, at);
    return KeptDishDto(
      key: readText(map['key'], '$at.key'),
      name: readText(map['name'], '$at.name'),
      servings: readNumber(map['servings'], '$at.servings'),
      method: readText(map['method'], '$at.method'),
      kcal: readMaybe(map['kcal'], (json) => readNumber(json, '$at.kcal')),
      parts: readList(map['parts'], '$at.parts', (json, at) => KeptPartDto.read(json, at)),
    );
  }

  /// the client's own key for it
  final String key;
  final String name;
  final num servings;
  final String method;
  /// of one serving; None = nothing in it has a figure
  final num? kcal;
  final List<KeptPartDto> parts;

  Map<String, Object?> toJson() => {
    'key': key,
    'name': name,
    'servings': servings,
    'method': method,
    'kcal': kcal,
    'parts': [for (final item in parts) item.toJson()],
  };
}

class KeptDishesDto {
  const KeptDishesDto({required this.dishes, this.most});

  static KeptDishesDto read(Object? json, String at) {
    final map = readObject(json, at);
    return KeptDishesDto(
      dishes: readList(map['dishes'], '$at.dishes', (json, at) => KeptDishDto.read(json, at)),
      most: readMaybe(map['most'], (json) => readNumber(json, '$at.most')),
    );
  }

  /// the last changed first
  final List<KeptDishDto> dishes;
  /// how many the tier keeps; None = no limit
  final num? most;

  Map<String, Object?> toJson() => {
    'dishes': [for (final item in dishes) item.toJson()],
    'most': most,
  };
}

/// An ingredient of a kept dish, with its name so that the list can be read at once.
class KeptPartDto {
  const KeptPartDto({required this.food, required this.name, this.form, required this.grams});

  static KeptPartDto read(Object? json, String at) {
    final map = readObject(json, at);
    return KeptPartDto(
      food: readText(map['food'], '$at.food'),
      name: readText(map['name'], '$at.name'),
      form: readMaybe(map['form'], (json) => readText(json, '$at.form')),
      grams: readNumber(map['grams'], '$at.grams'),
    );
  }

  final String food;
  final String name;
  final String? form;
  final num grams;

  Map<String, Object?> toJson() => {
    'food': food,
    'name': name,
    'form': form,
    'grams': grams,
  };
}

/// Who a profile is to the account holder.
enum Kinship {
  me('me'),
  spouse('spouse'),
  child('child'),
  parent('parent'),
  sibling('sibling'),
  other('other'),

  /// a value this version of the app does not know yet
  unknown('');

  const Kinship(this.wire);

  /// the word the API uses
  final String wire;

  static Kinship read(Object? json, String at) {
    final text = readText(json, at);
    for (final value in values) {
      if (value.wire == text) return value;
    }
    return unknown;
  }
}

class LabDto {
  const LabDto({required this.id, required this.kind, required this.value, required this.unit, required this.takenOn, required this.note});

  static LabDto read(Object? json, String at) {
    final map = readObject(json, at);
    return LabDto(
      id: readNumber(map['id'], '$at.id'),
      kind: LabKind.read(map['kind'], '$at.kind'),
      value: readNumber(map['value'], '$at.value'),
      unit: readText(map['unit'], '$at.unit'),
      takenOn: readText(map['taken_on'], '$at.taken_on'),
      note: readText(map['note'], '$at.note'),
    );
  }

  final num id;
  final LabKind kind;
  final num value;
  final String unit;
  final String takenOn;
  final String note;

  Map<String, Object?> toJson() => {
    'id': id,
    'kind': kind.wire,
    'value': value,
    'unit': unit,
    'taken_on': takenOn,
    'note': note,
  };
}

/// A dated lab value or measurement for history and compare.
enum LabKind {
  hba1c('hba1c'),
  fastingGlucose('fasting_glucose'),
  tsh('tsh'),
  alt('alt'),
  hemoglobin('hemoglobin'),
  weightKg('weight_kg'),
  bpSystolic('bp_systolic'),
  bpDiastolic('bp_diastolic'),

  /// a value this version of the app does not know yet
  unknown('');

  const LabKind(this.wire);

  /// the word the API uses
  final String wire;

  static LabKind read(Object? json, String at) {
    final text = readText(json, at);
    for (final value in values) {
      if (value.wire == text) return value;
    }
    return unknown;
  }
}

/// The usual dish of a part, left out for this person, and what decided it.
class LeftOutDto {
  const LeftOutDto({required this.name, required this.verdict, this.condition, this.allergen});

  static LeftOutDto read(Object? json, String at) {
    final map = readObject(json, at);
    return LeftOutDto(
      name: readText(map['name'], '$at.name'),
      verdict: Verdict.read(map['verdict'], '$at.verdict'),
      condition: readMaybe(map['condition'], (json) => readText(json, '$at.condition')),
      allergen: readMaybe(map['allergen'], (json) => Allergen.read(json, '$at.allergen')),
    );
  }

  final String name;
  final Verdict verdict;
  /// the condition that decided (None for an allergy)
  final String? condition;
  final Allergen? allergen;

  Map<String, Object?> toJson() => {
    'name': name,
    'verdict': verdict.wire,
    'condition': condition,
    'allergen': writeMaybe(allergen, (value) => value.wire),
  };
}

/// What the tier held back, so the page can say so and offer an upgrade.
class LimitedDto {
  const LimitedDto({required this.conditions, required this.suggestions, required this.mode, required this.medicines, required this.treatDay});

  static LimitedDto read(Object? json, String at) {
    final map = readObject(json, at);
    return LimitedDto(
      conditions: readList(map['conditions'], '$at.conditions', (json, at) => readText(json, at)),
      suggestions: readNumber(map['suggestions'], '$at.suggestions'),
      mode: readSwitch(map['mode'], '$at.mode'),
      medicines: readSwitch(map['medicines'], '$at.medicines'),
      treatDay: readSwitch(map['treat_day'], '$at.treat_day'),
    );
  }

  /// conditions beyond the tier's count, left out of this plan
  final List<String> conditions;
  /// suggestions not shown in the "eat more" and "fine" lists (avoid / go easy are never cut)
  final num suggestions;
  /// the profile's diet mode is not in the tier: the plan used everyday eating
  final bool mode;
  /// medicines are not in the tier: no conflict checks
  final bool medicines;
  /// the treat day is on but not in the tier
  final bool treatDay;

  Map<String, Object?> toJson() => {
    'conditions': conditions,
    'suggestions': suggestions,
    'mode': mode,
    'medicines': medicines,
    'treat_day': treatDay,
  };
}

/// Response language. Content is stored as `{"en": "...", "bn": "..."}` and resolved server side.
enum Locale {
  en('en'),
  bn('bn'),

  /// a value this version of the app does not know yet
  unknown('');

  const Locale(this.wire);

  /// the word the API uses
  final String wire;

  static Locale read(Object? json, String at) {
    final text = readText(json, at);
    for (final value in values) {
      if (value.wire == text) return value;
    }
    return unknown;
  }
}

class LunarDateDto {
  const LunarDateDto({required this.year, required this.month, required this.day, required this.confirmed});

  static LunarDateDto read(Object? json, String at) {
    final map = readObject(json, at);
    return LunarDateDto(
      year: readNumber(map['year'], '$at.year'),
      month: readNumber(map['month'], '$at.month'),
      day: readNumber(map['day'], '$at.day'),
      confirmed: readSwitch(map['confirmed'], '$at.confirmed'),
    );
  }

  final num year;
  /// 1 = Muharram
  final num month;
  final num day;
  /// false = expected; it can move by a day with the moon
  final bool confirmed;

  Map<String, Object?> toJson() => {
    'year': year,
    'month': month,
    'day': day,
    'confirmed': confirmed,
  };
}

/// Energy and the three macronutrients per 100 g of a food's usual form (its default nutrition variant, USDA or BD FCT).
class MacrosDto {
  const MacrosDto({required this.kcal, this.proteinG, this.carbG, this.fatG, required this.form});

  static MacrosDto read(Object? json, String at) {
    final map = readObject(json, at);
    return MacrosDto(
      kcal: readNumber(map['kcal'], '$at.kcal'),
      proteinG: readMaybe(map['protein_g'], (json) => readNumber(json, '$at.protein_g')),
      carbG: readMaybe(map['carb_g'], (json) => readNumber(json, '$at.carb_g')),
      fatG: readMaybe(map['fat_g'], (json) => readNumber(json, '$at.fat_g')),
      form: readText(map['form'], '$at.form'),
    );
  }

  final num kcal;
  final num? proteinG;
  final num? carbG;
  final num? fatG;
  /// the form the numbers are for ("Boiled", "Raw"…)
  final String form;

  Map<String, Object?> toJson() => {
    'kcal': kcal,
    'protein_g': proteinG,
    'carb_g': carbG,
    'fat_g': fatG,
    'form': form,
  };
}

/// The four Sunni schools of law. Sehri and iftar are the same in all of them.
enum Madhab {
  hanafi('hanafi'),
  shafii('shafii'),
  maliki('maliki'),
  hanbali('hanbali'),

  /// a value this version of the app does not know yet
  unknown('');

  const Madhab(this.wire);

  /// the word the API uses
  final String wire;

  static Madhab read(Object? json, String at) {
    final text = readText(json, at);
    for (final value in values) {
      if (value.wire == text) return value;
    }
    return unknown;
  }
}

class MeDto {
  const MeDto({required this.id, required this.email, required this.name, required this.role, required this.locale, required this.tier, this.tierExpiresOn});

  static MeDto read(Object? json, String at) {
    final map = readObject(json, at);
    return MeDto(
      id: readNumber(map['id'], '$at.id'),
      email: readText(map['email'], '$at.email'),
      name: readText(map['name'], '$at.name'),
      role: Role.read(map['role'], '$at.role'),
      locale: readText(map['locale'], '$at.locale'),
      tier: TierDto.read(map['tier'], '$at.tier'),
      tierExpiresOn: readMaybe(map['tier_expires_on'], (json) => readText(json, '$at.tier_expires_on')),
    );
  }

  final num id;
  final String email;
  final String name;
  final Role role;
  final String locale;
  final TierDto tier;
  /// the paid tier ends after this day (YYYY-MM-DD)
  final String? tierExpiresOn;

  Map<String, Object?> toJson() => {
    'id': id,
    'email': email,
    'name': name,
    'role': role.wire,
    'locale': locale,
    'tier': tier.toJson(),
    'tier_expires_on': tierExpiresOn,
  };
}

class MealDto {
  const MealDto({required this.slug, required this.name, required this.time, this.image, this.cutout, required this.items, required this.pairNotes});

  static MealDto read(Object? json, String at) {
    final map = readObject(json, at);
    return MealDto(
      slug: readText(map['slug'], '$at.slug'),
      name: readText(map['name'], '$at.name'),
      time: readText(map['time'], '$at.time'),
      image: readMaybe(map['image'], (json) => readText(json, '$at.image')),
      cutout: readMaybe(map['cutout'], (json) => readText(json, '$at.cutout')),
      items: readList(map['items'], '$at.items', (json, at) => MealItemDto.read(json, at)),
      pairNotes: readList(map['pair_notes'], '$at.pair_notes', (json, at) => MealPairDto.read(json, at)),
    );
  }

  final String slug;
  final String name;
  final String time;
  final String? image;
  /// the slot's dish as a transparent image, when one exists
  final String? cutout;
  final List<MealItemDto> items;
  /// foods of this meal that go well together, or are better not eaten together (cautions first)
  final List<MealPairDto> pairNotes;

  Map<String, Object?> toJson() => {
    'slug': slug,
    'name': name,
    'time': time,
    'image': image,
    'cutout': cutout,
    'items': [for (final item in items) item.toJson()],
    'pair_notes': [for (final item in pairNotes) item.toJson()],
  };
}

class MealEntryDto {
  const MealEntryDto({required this.id, required this.meal, required this.grams, required this.note, required this.food, required this.name, this.image, this.variant, required this.nutrients});

  static MealEntryDto read(Object? json, String at) {
    final map = readObject(json, at);
    return MealEntryDto(
      id: readNumber(map['id'], '$at.id'),
      meal: MealTime.read(map['meal'], '$at.meal'),
      grams: readNumber(map['grams'], '$at.grams'),
      note: readText(map['note'], '$at.note'),
      food: readText(map['food'], '$at.food'),
      name: readText(map['name'], '$at.name'),
      image: readMaybe(map['image'], (json) => readText(json, '$at.image')),
      variant: readMaybe(map['variant'], (json) => readText(json, '$at.variant')),
      nutrients: NutrientsDto.read(map['nutrients'], '$at.nutrients'),
    );
  }

  final num id;
  final MealTime meal;
  final num grams;
  final String note;
  final String food;
  final String name;
  final String? image;
  /// the way of cooking it was logged as (None = the food's usual form)
  final String? variant;
  /// what this portion brings (None = the source did not report it)
  final NutrientsDto nutrients;

  Map<String, Object?> toJson() => {
    'id': id,
    'meal': meal.wire,
    'grams': grams,
    'note': note,
    'food': food,
    'name': name,
    'image': image,
    'variant': variant,
    'nutrients': nutrients.toJson(),
  };
}

class MealInputDto {
  const MealInputDto({required this.food, this.variant, required this.grams, this.eatenOn, required this.meal, this.note});

  static MealInputDto read(Object? json, String at) {
    final map = readObject(json, at);
    return MealInputDto(
      food: readText(map['food'], '$at.food'),
      variant: readMaybe(map['variant'], (json) => readText(json, '$at.variant')),
      grams: readNumber(map['grams'], '$at.grams'),
      eatenOn: readMaybe(map['eaten_on'], (json) => readText(json, '$at.eaten_on')),
      meal: MealTime.read(map['meal'], '$at.meal'),
      note: readMaybe(map['note'], (json) => readText(json, '$at.note')),
    );
  }

  /// the food's slug
  final String food;
  /// the way of cooking (a variant slug); absent = the food's usual form
  final String? variant;
  /// grams eaten, 1 to 3000
  final num grams;
  /// YYYY-MM-DD; absent = today (Dhaka)
  final String? eatenOn;
  final MealTime meal;
  final String? note;

  Map<String, Object?> toJson() => {
    'food': food,
    'variant': variant,
    'grams': grams,
    'eaten_on': eatenOn,
    'meal': meal.wire,
    'note': note,
  };
}

class MealItemDto {
  const MealItemDto({required this.slug, required this.name, required this.verdict});

  static MealItemDto read(Object? json, String at) {
    final map = readObject(json, at);
    return MealItemDto(
      slug: readText(map['slug'], '$at.slug'),
      name: readText(map['name'], '$at.name'),
      verdict: Verdict.read(map['verdict'], '$at.verdict'),
    );
  }

  final String slug;
  final String name;
  final Verdict verdict;

  Map<String, Object?> toJson() => {
    'slug': slug,
    'name': name,
    'verdict': verdict.wire,
  };
}

class MealOptionsDto {
  const MealOptionsDto({required this.slot, required this.options});

  static MealOptionsDto read(Object? json, String at) {
    final map = readObject(json, at);
    return MealOptionsDto(
      slot: readText(map['slot'], '$at.slot'),
      options: readList(map['options'], '$at.options', (json, at) => readList(json, at, (json, at) => MealItemDto.read(json, at))),
    );
  }

  final String slot;
  /// each option is a full plate: one food from each group the slot offers, none the conditions mark "avoid"
  final List<List<MealItemDto>> options;

  Map<String, Object?> toJson() => {
    'slot': slot,
    'options': [for (final item in options) [for (final item in item) item.toJson()]],
  };
}

/// A pair of foods inside one planned meal, worded for the meal card.
class MealPairDto {
  const MealPairDto({required this.relation, required this.first, required this.second, required this.reason});

  static MealPairDto read(Object? json, String at) {
    final map = readObject(json, at);
    return MealPairDto(
      relation: PairKind.read(map['relation'], '$at.relation'),
      first: readText(map['first'], '$at.first'),
      second: readText(map['second'], '$at.second'),
      reason: readText(map['reason'], '$at.reason'),
    );
  }

  final PairKind relation;
  final String first;
  final String second;
  final String reason;

  Map<String, Object?> toJson() => {
    'relation': relation.wire,
    'first': first,
    'second': second,
    'reason': reason,
  };
}

class MealRangeDto {
  const MealRangeDto({required this.from, required this.to, required this.days, required this.references});

  static MealRangeDto read(Object? json, String at) {
    final map = readObject(json, at);
    return MealRangeDto(
      from: readText(map['from'], '$at.from'),
      to: readText(map['to'], '$at.to'),
      days: readList(map['days'], '$at.days', (json, at) => DaySummaryDto.read(json, at)),
      references: readList(map['references'], '$at.references', (json, at) => ReferenceDto.read(json, at)),
    );
  }

  final String from;
  final String to;
  final List<DaySummaryDto> days;
  /// limits first, then goals: a typical adult's day, not advice
  final List<ReferenceDto> references;

  Map<String, Object?> toJson() => {
    'from': from,
    'to': to,
    'days': [for (final item in days) item.toJson()],
    'references': [for (final item in references) item.toJson()],
  };
}

class MealSlotBriefDto {
  const MealSlotBriefDto({required this.country, required this.slug, required this.name, required this.time, this.image, this.cutout});

  static MealSlotBriefDto read(Object? json, String at) {
    final map = readObject(json, at);
    return MealSlotBriefDto(
      country: readText(map['country'], '$at.country'),
      slug: readText(map['slug'], '$at.slug'),
      name: readText(map['name'], '$at.name'),
      time: readText(map['time'], '$at.time'),
      image: readMaybe(map['image'], (json) => readText(json, '$at.image')),
      cutout: readMaybe(map['cutout'], (json) => readText(json, '$at.cutout')),
    );
  }

  final String country;
  final String slug;
  final String name;
  final String time;
  final String? image;
  /// the same food as a transparent image (no background), when one exists
  final String? cutout;

  Map<String, Object?> toJson() => {
    'country': country,
    'slug': slug,
    'name': name,
    'time': time,
    'image': image,
    'cutout': cutout,
  };
}

/// Which meal of the day a logged food belongs to.
enum MealTime {
  sehri('sehri'),
  breakfast('breakfast'),
  lunch('lunch'),
  snack('snack'),
  iftar('iftar'),
  dinner('dinner'),

  /// a value this version of the app does not know yet
  unknown('');

  const MealTime(this.wire);

  /// the word the API uses
  final String wire;

  static MealTime read(Object? json, String at) {
    final text = readText(json, at);
    for (final value in values) {
      if (value.wire == text) return value;
    }
    return unknown;
  }
}

class MealTotalDto {
  const MealTotalDto({required this.meal, required this.entries, required this.kcal});

  static MealTotalDto read(Object? json, String at) {
    final map = readObject(json, at);
    return MealTotalDto(
      meal: MealTime.read(map['meal'], '$at.meal'),
      entries: readNumber(map['entries'], '$at.entries'),
      kcal: readNumber(map['kcal'], '$at.kcal'),
    );
  }

  final MealTime meal;
  final num entries;
  final num kcal;

  Map<String, Object?> toJson() => {
    'meal': meal.wire,
    'entries': entries,
    'kcal': kcal,
  };
}

/// What a kitchen measures with when it does not weigh: spoons, a cup, a whole piece.
enum Measure {
  tea('tea'),
  table('table'),
  cup('cup'),
  piece('piece'),

  /// a value this version of the app does not know yet
  unknown('');

  const Measure(this.wire);

  /// the word the API uses
  final String wire;

  static Measure read(Object? json, String at) {
    final text = readText(json, at);
    for (final value in values) {
      if (value.wire == text) return value;
    }
    return unknown;
  }
}

class MedicationReportDto {
  const MedicationReportDto({required this.drugs, required this.foods, required this.timing});

  static MedicationReportDto read(Object? json, String at) {
    final map = readObject(json, at);
    return MedicationReportDto(
      drugs: readList(map['drugs'], '$at.drugs', (json, at) => DrugConflictDto.read(json, at)),
      foods: readList(map['foods'], '$at.foods', (json, at) => FoodConflictDto.read(json, at)),
      timing: readList(map['timing'], '$at.timing', (json, at) => MedicineTimingDto.read(json, at)),
    );
  }

  final List<DrugConflictDto> drugs;
  final List<FoodConflictDto> foods;
  final List<MedicineTimingDto> timing;

  Map<String, Object?> toJson() => {
    'drugs': [for (final item in drugs) item.toJson()],
    'foods': [for (final item in foods) item.toJson()],
    'timing': [for (final item in timing) item.toJson()],
  };
}

class MedicineCardDto {
  const MedicineCardDto({required this.slug, required this.name, required this.group, required this.groupSlug, required this.foodTiming, required this.howToTake, required this.foodNotes, required this.drugConflicts, this.image});

  static MedicineCardDto read(Object? json, String at) {
    final map = readObject(json, at);
    return MedicineCardDto(
      slug: readText(map['slug'], '$at.slug'),
      name: readText(map['name'], '$at.name'),
      group: readText(map['group'], '$at.group'),
      groupSlug: readText(map['group_slug'], '$at.group_slug'),
      foodTiming: FoodTiming.read(map['food_timing'], '$at.food_timing'),
      howToTake: readText(map['how_to_take'], '$at.how_to_take'),
      foodNotes: readNumber(map['food_notes'], '$at.food_notes'),
      drugConflicts: readNumber(map['drug_conflicts'], '$at.drug_conflicts'),
      image: readMaybe(map['image'], (json) => readText(json, '$at.image')),
    );
  }

  final String slug;
  final String name;
  final String group;
  final String groupSlug;
  final FoodTiming foodTiming;
  final String howToTake;
  /// notes about foods and drinks that matter with it
  final num foodNotes;
  /// other medicines it is known to conflict with
  final num drugConflicts;
  /// the medicine's photo from the media library; None shows the drawn tile
  final String? image;

  Map<String, Object?> toJson() => {
    'slug': slug,
    'name': name,
    'group': group,
    'group_slug': groupSlug,
    'food_timing': foodTiming.wire,
    'how_to_take': howToTake,
    'food_notes': foodNotes,
    'drug_conflicts': drugConflicts,
    'image': image,
  };
}

class MedicineCheckDto {
  const MedicineCheckDto({required this.medicines, required this.unknown, required this.report});

  static MedicineCheckDto read(Object? json, String at) {
    final map = readObject(json, at);
    return MedicineCheckDto(
      medicines: readList(map['medicines'], '$at.medicines', (json, at) => MedicineCardDto.read(json, at)),
      unknown: readList(map['unknown'], '$at.unknown', (json, at) => readText(json, at)),
      report: MedicationReportDto.read(map['report'], '$at.report'),
    );
  }

  /// those the library has, in the order asked
  final List<MedicineCardDto> medicines;
  /// asked for, but not in the library
  final List<String> unknown;
  final MedicationReportDto report;

  Map<String, Object?> toJson() => {
    'medicines': [for (final item in medicines) item.toJson()],
    'unknown': unknown,
    'report': report.toJson(),
  };
}

/// One of the four times of a day, with what is taken then.
class MedicineDayPartDto {
  const MedicineDayPartDto({required this.partValue, required this.medicines});

  static MedicineDayPartDto read(Object? json, String at) {
    final map = readObject(json, at);
    return MedicineDayPartDto(
      partValue: DayPart.read(map['part'], '$at.part'),
      medicines: readList(map['medicines'], '$at.medicines', (json, at) => ProfileMedicineDto.read(json, at)),
    );
  }

  final DayPart partValue;
  final List<ProfileMedicineDto> medicines;

  Map<String, Object?> toJson() => {
    'part': partValue.wire,
    'medicines': [for (final item in medicines) item.toJson()],
  };
}

class MedicineDetailDto {
  const MedicineDetailDto({required this.generic, this.image, required this.groupSlug, required this.foods, required this.drugs, required this.brands, required this.related});

  static MedicineDetailDto read(Object? json, String at) {
    final map = readObject(json, at);
    return MedicineDetailDto(
      generic: GenericBriefDto.read(map['generic'], '$at.generic'),
      image: readMaybe(map['image'], (json) => readText(json, '$at.image')),
      groupSlug: readText(map['group_slug'], '$at.group_slug'),
      foods: readList(map['foods'], '$at.foods', (json, at) => FoodConflictDto.read(json, at)),
      drugs: readList(map['drugs'], '$at.drugs', (json, at) => DrugConflictDto.read(json, at)),
      brands: readList(map['brands'], '$at.brands', (json, at) => BrandDto.read(json, at)),
      related: readList(map['related'], '$at.related', (json, at) => MedicineCardDto.read(json, at)),
    );
  }

  final GenericBriefDto generic;
  final String? image;
  final String groupSlug;
  /// foods and drinks that matter with it, each with its advice and source
  final List<FoodConflictDto> foods;
  /// other medicines it conflicts with
  final List<DrugConflictDto> drugs;
  /// brands sold in Bangladesh (up to 40; the admin keeps the list)
  final List<BrandDto> brands;
  /// other medicines of the same group
  final List<MedicineCardDto> related;

  Map<String, Object?> toJson() => {
    'generic': generic.toJson(),
    'image': image,
    'group_slug': groupSlug,
    'foods': [for (final item in foods) item.toJson()],
    'drugs': [for (final item in drugs) item.toJson()],
    'brands': [for (final item in brands) item.toJson()],
    'related': [for (final item in related) item.toJson()],
  };
}

enum MedicineForm {
  tablet('tablet'),
  capsule('capsule'),
  syrup('syrup'),
  suspension('suspension'),
  injection('injection'),
  inhaler('inhaler'),
  drops('drops'),
  cream('cream'),
  other('other'),

  /// a value this version of the app does not know yet
  unknown('');

  const MedicineForm(this.wire);

  /// the word the API uses
  final String wire;

  static MedicineForm read(Object? json, String at) {
    final text = readText(json, at);
    for (final value in values) {
      if (value.wire == text) return value;
    }
    return unknown;
  }
}

class MedicineGroupDto {
  const MedicineGroupDto({required this.slug, required this.name, required this.count});

  static MedicineGroupDto read(Object? json, String at) {
    final map = readObject(json, at);
    return MedicineGroupDto(
      slug: readText(map['slug'], '$at.slug'),
      name: readText(map['name'], '$at.name'),
      count: readNumber(map['count'], '$at.count'),
    );
  }

  final String slug;
  final String name;
  /// how many medicines this group would show now, every other filter kept
  final num count;

  Map<String, Object?> toJson() => {
    'slug': slug,
    'name': name,
    'count': count,
  };
}

class MedicineHitDto {
  const MedicineHitDto({this.medicineId, this.brand, this.company, this.strength, this.form, required this.generic});

  static MedicineHitDto read(Object? json, String at) {
    final map = readObject(json, at);
    return MedicineHitDto(
      medicineId: readMaybe(map['medicine_id'], (json) => readNumber(json, '$at.medicine_id')),
      brand: readMaybe(map['brand'], (json) => readText(json, '$at.brand')),
      company: readMaybe(map['company'], (json) => readText(json, '$at.company')),
      strength: readMaybe(map['strength'], (json) => readText(json, '$at.strength')),
      form: readMaybe(map['form'], (json) => MedicineForm.read(json, '$at.form')),
      generic: GenericBriefDto.read(map['generic'], '$at.generic'),
    );
  }

  /// set for a brand; None for a generic-only hit
  final num? medicineId;
  final String? brand;
  final String? company;
  final String? strength;
  final MedicineForm? form;
  final GenericBriefDto generic;

  Map<String, Object?> toJson() => {
    'medicine_id': medicineId,
    'brand': brand,
    'company': company,
    'strength': strength,
    'form': writeMaybe(form, (value) => value.wire),
    'generic': generic.toJson(),
  };
}

class MedicineInputDto {
  const MedicineInputDto({this.medicineId, this.generic, required this.customName, required this.doseText, required this.times, required this.foodTiming, this.startedOn, required this.note});

  static MedicineInputDto read(Object? json, String at) {
    final map = readObject(json, at);
    return MedicineInputDto(
      medicineId: readMaybe(map['medicine_id'], (json) => readNumber(json, '$at.medicine_id')),
      generic: readMaybe(map['generic'], (json) => readText(json, '$at.generic')),
      customName: readText(map['custom_name'], '$at.custom_name'),
      doseText: readText(map['dose_text'], '$at.dose_text'),
      times: readList(map['times'], '$at.times', (json, at) => DayPart.read(json, at)),
      foodTiming: FoodTiming.read(map['food_timing'], '$at.food_timing'),
      startedOn: readMaybe(map['started_on'], (json) => readText(json, '$at.started_on')),
      note: readText(map['note'], '$at.note'),
    );
  }

  /// a brand from the search
  final num? medicineId;
  /// or a generic from the search
  final String? generic;
  /// or a name typed by hand (not in the list)
  final String customName;
  final String doseText;
  final List<DayPart> times;
  final FoodTiming foodTiming;
  final String? startedOn;
  final String note;

  Map<String, Object?> toJson() => {
    'medicine_id': medicineId,
    'generic': generic,
    'custom_name': customName,
    'dose_text': doseText,
    'times': [for (final item in times) item.wire],
    'food_timing': foodTiming.wire,
    'started_on': startedOn,
    'note': note,
  };
}

class MedicinePageDto {
  const MedicinePageDto({required this.items, this.nextCursor, required this.total, required this.groups, required this.timings});

  static MedicinePageDto read(Object? json, String at) {
    final map = readObject(json, at);
    return MedicinePageDto(
      items: readList(map['items'], '$at.items', (json, at) => MedicineCardDto.read(json, at)),
      nextCursor: readMaybe(map['next_cursor'], (json) => readText(json, '$at.next_cursor')),
      total: readNumber(map['total'], '$at.total'),
      groups: readList(map['groups'], '$at.groups', (json, at) => MedicineGroupDto.read(json, at)),
      timings: readList(map['timings'], '$at.timings', (json, at) => MedicineWhenDto.read(json, at)),
    );
  }

  final List<MedicineCardDto> items;
  /// pass back as ?cursor= for the next page; None on the last page
  final String? nextCursor;
  final num total;
  final List<MedicineGroupDto> groups;
  /// every way of taking it, with how many medicines each would show (zero is listed, so a chip never disappears)
  final List<MedicineWhenDto> timings;

  Map<String, Object?> toJson() => {
    'items': [for (final item in items) item.toJson()],
    'next_cursor': nextCursor,
    'total': total,
    'groups': [for (final item in groups) item.toJson()],
    'timings': [for (final item in timings) item.toJson()],
  };
}

class MedicineTimingDto {
  const MedicineTimingDto({required this.medicine, required this.foodTiming, required this.howToTake, this.source});

  static MedicineTimingDto read(Object? json, String at) {
    final map = readObject(json, at);
    return MedicineTimingDto(
      medicine: readText(map['medicine'], '$at.medicine'),
      foodTiming: FoodTiming.read(map['food_timing'], '$at.food_timing'),
      howToTake: readText(map['how_to_take'], '$at.how_to_take'),
      source: readMaybe(map['source'], (json) => SourceDto.read(json, '$at.source')),
    );
  }

  final String medicine;
  final FoodTiming foodTiming;
  final String howToTake;
  final SourceDto? source;

  Map<String, Object?> toJson() => {
    'medicine': medicine,
    'food_timing': foodTiming.wire,
    'how_to_take': howToTake,
    'source': writeMaybe(source, (value) => value.toJson()),
  };
}

class MedicineWhenDto {
  const MedicineWhenDto({required this.value, required this.count});

  static MedicineWhenDto read(Object? json, String at) {
    final map = readObject(json, at);
    return MedicineWhenDto(
      value: FoodTiming.read(map['value'], '$at.value'),
      count: readNumber(map['count'], '$at.count'),
    );
  }

  final FoodTiming value;
  /// how many medicines this choice would show now, every other filter kept
  final num count;

  Map<String, Object?> toJson() => {
    'value': value.wire,
    'count': count,
  };
}

class MenuMealDto {
  const MenuMealDto({required this.slot, required this.dishes, required this.leftOut, required this.pairNotes});

  static MenuMealDto read(Object? json, String at) {
    final map = readObject(json, at);
    return MenuMealDto(
      slot: readText(map['slot'], '$at.slot'),
      dishes: readList(map['dishes'], '$at.dishes', (json, at) => DishDto.read(json, at)),
      leftOut: readList(map['left_out'], '$at.left_out', (json, at) => LeftOutDto.read(json, at)),
      pairNotes: readList(map['pair_notes'], '$at.pair_notes', (json, at) => MealPairDto.read(json, at)),
    );
  }

  /// the mode's meal: "sehri", "iftar", "dinner"
  final String slot;
  final List<DishDto> dishes;
  final List<LeftOutDto> leftOut;
  final List<MealPairDto> pairNotes;

  Map<String, Object?> toJson() => {
    'slot': slot,
    'dishes': [for (final item in dishes) item.toJson()],
    'left_out': [for (final item in leftOut) item.toJson()],
    'pair_notes': [for (final item in pairNotes) item.toJson()],
  };
}

/// The part a dish plays in a meal, in the order it is eaten.
enum MenuPart {
  opener('opener'),
  drink('drink'),
  staple('staple'),
  protein('protein'),
  side('side'),
  fruit('fruit'),

  /// a value this version of the app does not know yet
  unknown('');

  const MenuPart(this.wire);

  /// the word the API uses
  final String wire;

  static MenuPart read(Object? json, String at) {
    final text = readText(json, at);
    for (final value in values) {
      if (value.wire == text) return value;
    }
    return unknown;
  }
}

/// A meal still to come, and of which fast.
class MenuStepDto {
  const MenuStepDto({required this.slot, required this.number});

  static MenuStepDto read(Object? json, String at) {
    final map = readObject(json, at);
    return MenuStepDto(
      slot: readText(map['slot'], '$at.slot'),
      number: readNumber(map['number'], '$at.number'),
    );
  }

  final String slot;
  final num number;

  Map<String, Object?> toJson() => {
    'slot': slot,
    'number': number,
  };
}

/// Fried or sweet: not in a menu, only now and then, with a swap. Left out entirely for a person who should avoid it.
class MenuTreatDto {
  const MenuTreatDto({required this.slug, required this.name, this.image, this.cutout, required this.category, required this.note, required this.swap});

  static MenuTreatDto read(Object? json, String at) {
    final map = readObject(json, at);
    return MenuTreatDto(
      slug: readText(map['slug'], '$at.slug'),
      name: readText(map['name'], '$at.name'),
      image: readMaybe(map['image'], (json) => readText(json, '$at.image')),
      cutout: readMaybe(map['cutout'], (json) => readText(json, '$at.cutout')),
      category: readText(map['category'], '$at.category'),
      note: readText(map['note'], '$at.note'),
      swap: DishBriefDto.read(map['swap'], '$at.swap'),
    );
  }

  final String slug;
  final String name;
  final String? image;
  final String? cutout;
  final String category;
  final String note;
  final DishBriefDto swap;

  Map<String, Object?> toJson() => {
    'slug': slug,
    'name': name,
    'image': image,
    'cutout': cutout,
    'category': category,
    'note': note,
    'swap': swap.toJson(),
  };
}

/// One number of the day against its reference: a limit to stay under or a goal to reach.
class MeterDto {
  const MeterDto({required this.key, required this.kind, required this.unit, required this.amount, required this.target, required this.share, required this.over});

  static MeterDto read(Object? json, String at) {
    final map = readObject(json, at);
    return MeterDto(
      key: MeterKey.read(map['key'], '$at.key'),
      kind: MeterKind.read(map['kind'], '$at.kind'),
      unit: readText(map['unit'], '$at.unit'),
      amount: readNumber(map['amount'], '$at.amount'),
      target: readNumber(map['target'], '$at.target'),
      share: readNumber(map['share'], '$at.share'),
      over: readSwitch(map['over'], '$at.over'),
    );
  }

  final MeterKey key;
  final MeterKind kind;
  final String unit;
  final num amount;
  final num target;
  /// amount / target (1 = exactly at it)
  final num share;
  /// a limit that is passed (never true for a goal)
  final bool over;

  Map<String, Object?> toJson() => {
    'key': key.wire,
    'kind': kind.wire,
    'unit': unit,
    'amount': amount,
    'target': target,
    'share': share,
    'over': over,
  };
}

/// A number a day is measured by: energy and three nutrients to stay under, five to reach.
enum MeterKey {
  kcal('kcal'),
  sugar('sugar'),
  satFat('sat_fat'),
  sodium('sodium'),
  protein('protein'),
  fibre('fibre'),
  iron('iron'),
  calcium('calcium'),
  potassium('potassium'),

  /// a value this version of the app does not know yet
  unknown('');

  const MeterKey(this.wire);

  /// the word the API uses
  final String wire;

  static MeterKey read(Object? json, String at) {
    final text = readText(json, at);
    for (final value in values) {
      if (value.wire == text) return value;
    }
    return unknown;
  }
}

/// Stay under it (a limit) or reach it (a goal).
enum MeterKind {
  limit('limit'),
  goal('goal'),

  /// a value this version of the app does not know yet
  unknown('');

  const MeterKind(this.wire);

  /// the word the API uses
  final String wire;

  static MeterKind read(Object? json, String at) {
    final text = readText(json, at);
    for (final value in values) {
      if (value.wire == text) return value;
    }
    return unknown;
  }
}

/// A caution that hangs on the person and not on a condition: pregnancy, age, a medicine.
class ModeCautionDto {
  const ModeCautionDto({required this.basis, required this.key, required this.title, required this.stance, required this.reason, this.source, required this.noted});

  static ModeCautionDto read(Object? json, String at) {
    final map = readObject(json, at);
    return ModeCautionDto(
      basis: CautionBasis.read(map['basis'], '$at.basis'),
      key: readText(map['key'], '$at.key'),
      title: readText(map['title'], '$at.title'),
      stance: ModeStance.read(map['stance'], '$at.stance'),
      reason: readText(map['reason'], '$at.reason'),
      source: readMaybe(map['source'], (json) => SourceDto.read(json, '$at.source')),
      noted: readSwitch(map['noted'], '$at.noted'),
    );
  }

  final CautionBasis basis;
  final String key;
  final String title;
  final ModeStance stance;
  final String reason;
  final SourceDto? source;
  /// as in `ModeConditionDto`
  final bool noted;

  Map<String, Object?> toJson() => {
    'basis': basis.wire,
    'key': key,
    'title': title,
    'stance': stance.wire,
    'reason': reason,
    'source': writeMaybe(source, (value) => value.toJson()),
    'noted': noted,
  };
}

class ModeConditionDto {
  const ModeConditionDto({required this.condition, required this.stance, required this.reason, this.source, required this.noted});

  static ModeConditionDto read(Object? json, String at) {
    final map = readObject(json, at);
    return ModeConditionDto(
      condition: ConditionTagDto.read(map['condition'], '$at.condition'),
      stance: ModeStance.read(map['stance'], '$at.stance'),
      reason: readText(map['reason'], '$at.reason'),
      source: readMaybe(map['source'], (json) => SourceDto.read(json, '$at.source')),
      noted: readSwitch(map['noted'], '$at.noted'),
    );
  }

  final ConditionTagDto condition;
  final ModeStance stance;
  final String reason;
  final SourceDto? source;
  /// false = no reviewed note yet: `reason` is the mode's neutral line ("ask your doctor before fasting")
  final bool noted;

  Map<String, Object?> toJson() => {
    'condition': condition.toJson(),
    'stance': stance.wire,
    'reason': reason,
    'source': writeMaybe(source, (value) => value.toJson()),
    'noted': noted,
  };
}

class ModeSlotDto {
  const ModeSlotDto({required this.slug, required this.name, this.time, required this.moment, required this.note});

  static ModeSlotDto read(Object? json, String at) {
    final map = readObject(json, at);
    return ModeSlotDto(
      slug: readText(map['slug'], '$at.slug'),
      name: readText(map['name'], '$at.name'),
      time: readMaybe(map['time'], (json) => readText(json, '$at.time')),
      moment: readText(map['moment'], '$at.moment'),
      note: readText(map['note'], '$at.note'),
    );
  }

  final String slug;
  final String name;
  /// "HH:MM" when fixed; None when it follows prayer times (see `moment`)
  final String? time;
  final String moment;
  final String note;

  Map<String, Object?> toJson() => {
    'slug': slug,
    'name': name,
    'time': time,
    'moment': moment,
    'note': note,
  };
}

/// How a condition fits a diet mode: suits it, take care, or see a doctor first (a medicine or risk needs a plan).
enum ModeStance {
  suits('suits'),
  caution('caution'),
  doctorFirst('doctor_first'),

  /// a value this version of the app does not know yet
  unknown('');

  const ModeStance(this.wire);

  /// the word the API uses
  final String wire;

  static ModeStance read(Object? json, String at) {
    final text = readText(json, at);
    for (final value in values) {
      if (value.wire == text) return value;
    }
    return unknown;
  }
}

class ModeTipDto {
  const ModeTipDto({required this.kind, required this.text, this.source});

  static ModeTipDto read(Object? json, String at) {
    final map = readObject(json, at);
    return ModeTipDto(
      kind: ModeTipKind.read(map['kind'], '$at.kind'),
      text: readText(map['text'], '$at.text'),
      source: readMaybe(map['source'], (json) => SourceDto.read(json, '$at.source')),
    );
  }

  final ModeTipKind kind;
  final String text;
  final SourceDto? source;

  Map<String, Object?> toJson() => {
    'kind': kind.wire,
    'text': text,
    'source': writeMaybe(source, (value) => value.toJson()),
  };
}

/// A diet mode tip: something to do, to avoid, a safety line, or the order to eat a meal in.
enum ModeTipKind {
  doValue('do'),
  dont('dont'),
  safety('safety'),
  order('order'),

  /// a value this version of the app does not know yet
  unknown('');

  const ModeTipKind(this.wire);

  /// the word the API uses
  final String wire;

  static ModeTipKind read(Object? json, String at) {
    final text = readText(json, at);
    for (final value in values) {
      if (value.wire == text) return value;
    }
    return unknown;
  }
}

class MoodDto {
  const MoodDto({required this.slug, required this.name, required this.lead, required this.icon});

  static MoodDto read(Object? json, String at) {
    final map = readObject(json, at);
    return MoodDto(
      slug: readText(map['slug'], '$at.slug'),
      name: readText(map['name'], '$at.name'),
      lead: readText(map['lead'], '$at.lead'),
      icon: readText(map['icon'], '$at.icon'),
    );
  }

  final String slug;
  final String name;
  final String lead;
  final String icon;

  Map<String, Object?> toJson() => {
    'slug': slug,
    'name': name,
    'lead': lead,
    'icon': icon,
  };
}

/// What can be asked for: the moods, and the meals there are ways of cooking for.
class MoodsDto {
  const MoodsDto({required this.moods, required this.kinds});

  static MoodsDto read(Object? json, String at) {
    final map = readObject(json, at);
    return MoodsDto(
      moods: readList(map['moods'], '$at.moods', (json, at) => MoodDto.read(json, at)),
      kinds: readList(map['kinds'], '$at.kinds', (json, at) => RecipeKind.read(json, at)),
    );
  }

  final List<MoodDto> moods;
  final List<RecipeKind> kinds;

  Map<String, Object?> toJson() => {
    'moods': [for (final item in moods) item.toJson()],
    'kinds': [for (final item in kinds) item.wire],
  };
}

/// A person's medicines as their page shows them.
class MyMedicinesDto {
  const MyMedicinesDto({required this.profileId, required this.taking, required this.day, required this.noTime, required this.stopped, required this.checks});

  static MyMedicinesDto read(Object? json, String at) {
    final map = readObject(json, at);
    return MyMedicinesDto(
      profileId: readNumber(map['profile_id'], '$at.profile_id'),
      taking: readNumber(map['taking'], '$at.taking'),
      day: readList(map['day'], '$at.day', (json, at) => MedicineDayPartDto.read(json, at)),
      noTime: readList(map['no_time'], '$at.no_time', (json, at) => ProfileMedicineDto.read(json, at)),
      stopped: readList(map['stopped'], '$at.stopped', (json, at) => ProfileMedicineDto.read(json, at)),
      checks: MedicationReportDto.read(map['checks'], '$at.checks'),
    );
  }

  final num profileId;
  /// how many they take now
  final num taking;
  /// all four times, also the empty ones; within one, by how it stands to food
  final List<MedicineDayPartDto> day;
  /// taken now, with no time of day written down
  final List<ProfileMedicineDto> noTime;
  final List<ProfileMedicineDto> stopped;
  /// what is recorded among them and with food (`in_plan` stays empty here; the plan fills it)
  final MedicationReportDto checks;

  Map<String, Object?> toJson() => {
    'profile_id': profileId,
    'taking': taking,
    'day': [for (final item in day) item.toJson()],
    'no_time': [for (final item in noTime) item.toJson()],
    'stopped': [for (final item in stopped) item.toJson()],
    'checks': checks.toJson(),
  };
}

/// Where the sky never gets fully dark there is no first light to go by: what stands in for it.
enum NightRule {
  middle('middle'),
  seventh('seventh'),

  /// a value this version of the app does not know yet
  unknown('');

  const NightRule(this.wire);

  /// the word the API uses
  final String wire;

  static NightRule read(Object? json, String at) {
    final text = readText(json, at);
    for (final value in values) {
      if (value.wire == text) return value;
    }
    return unknown;
  }
}

/// Nutrients per 100 g (None = not reported by the source).
class NutrientsDto {
  const NutrientsDto({this.kcal, this.proteinG, this.fatG, this.carbG, this.fibreG, this.sugarG, this.satFatG, this.sodiumMg, this.potassiumMg, this.ironMg, this.calciumMg});

  static NutrientsDto read(Object? json, String at) {
    final map = readObject(json, at);
    return NutrientsDto(
      kcal: readMaybe(map['kcal'], (json) => readNumber(json, '$at.kcal')),
      proteinG: readMaybe(map['protein_g'], (json) => readNumber(json, '$at.protein_g')),
      fatG: readMaybe(map['fat_g'], (json) => readNumber(json, '$at.fat_g')),
      carbG: readMaybe(map['carb_g'], (json) => readNumber(json, '$at.carb_g')),
      fibreG: readMaybe(map['fibre_g'], (json) => readNumber(json, '$at.fibre_g')),
      sugarG: readMaybe(map['sugar_g'], (json) => readNumber(json, '$at.sugar_g')),
      satFatG: readMaybe(map['sat_fat_g'], (json) => readNumber(json, '$at.sat_fat_g')),
      sodiumMg: readMaybe(map['sodium_mg'], (json) => readNumber(json, '$at.sodium_mg')),
      potassiumMg: readMaybe(map['potassium_mg'], (json) => readNumber(json, '$at.potassium_mg')),
      ironMg: readMaybe(map['iron_mg'], (json) => readNumber(json, '$at.iron_mg')),
      calciumMg: readMaybe(map['calcium_mg'], (json) => readNumber(json, '$at.calcium_mg')),
    );
  }

  final num? kcal;
  final num? proteinG;
  final num? fatG;
  final num? carbG;
  final num? fibreG;
  final num? sugarG;
  final num? satFatG;
  final num? sodiumMg;
  final num? potassiumMg;
  final num? ironMg;
  final num? calciumMg;

  Map<String, Object?> toJson() => {
    'kcal': kcal,
    'protein_g': proteinG,
    'fat_g': fatG,
    'carb_g': carbG,
    'fibre_g': fibreG,
    'sugar_g': sugarG,
    'sat_fat_g': satFatG,
    'sodium_mg': sodiumMg,
    'potassium_mg': potassiumMg,
    'iron_mg': ironMg,
    'calcium_mg': calciumMg,
  };
}

class OptionDto {
  const OptionDto({required this.value, required this.label, this.hint});

  static OptionDto read(Object? json, String at) {
    final map = readObject(json, at);
    return OptionDto(
      value: readText(map['value'], '$at.value'),
      label: readText(map['label'], '$at.label'),
      hint: readMaybe(map['hint'], (json) => readText(json, '$at.hint')),
    );
  }

  final String value;
  final String label;
  /// a second line under the label: a food's group, a medicine's class
  final String? hint;

  Map<String, Object?> toJson() => {
    'value': value,
    'label': label,
    'hint': hint,
  };
}

class OptionsPageDto {
  const OptionsPageDto({required this.items, this.nextCursor, required this.total});

  static OptionsPageDto read(Object? json, String at) {
    final map = readObject(json, at);
    return OptionsPageDto(
      items: readList(map['items'], '$at.items', (json, at) => OptionDto.read(json, at)),
      nextCursor: readMaybe(map['next_cursor'], (json) => readText(json, '$at.next_cursor')),
      total: readNumber(map['total'], '$at.total'),
    );
  }

  final List<OptionDto> items;
  /// pass back as ?cursor= for the next page; None on the last page
  final String? nextCursor;
  final num total;

  Map<String, Object?> toJson() => {
    'items': [for (final item in items) item.toJson()],
    'next_cursor': nextCursor,
    'total': total,
  };
}

/// A food at one end of a pair: enough to draw a tile and link to its page.
class PairFoodDto {
  const PairFoodDto({required this.slug, required this.name, this.image, this.cutout, required this.category});

  static PairFoodDto read(Object? json, String at) {
    final map = readObject(json, at);
    return PairFoodDto(
      slug: readText(map['slug'], '$at.slug'),
      name: readText(map['name'], '$at.name'),
      image: readMaybe(map['image'], (json) => readText(json, '$at.image')),
      cutout: readMaybe(map['cutout'], (json) => readText(json, '$at.cutout')),
      category: readText(map['category'], '$at.category'),
    );
  }

  final String slug;
  final String name;
  final String? image;
  /// the same food as a transparent image (no background), when one exists
  final String? cutout;
  final String category;

  Map<String, Object?> toJson() => {
    'slug': slug,
    'name': name,
    'image': image,
    'cutout': cutout,
    'category': category,
  };
}

/// How two foods relate when eaten together (food_pairs.relation; the SQL CHECK holds the same words). The first two are good news,
/// the last two a caution: the page groups them as "Pairs well with" and "Better not together".
enum PairKind {
  pairsWell('pairs_well'),
  boostsAbsorption('boosts_absorption'),
  avoidTogether('avoid_together'),
  keepApart('keep_apart'),

  /// a value this version of the app does not know yet
  unknown('');

  const PairKind(this.wire);

  /// the word the API uses
  final String wire;

  static PairKind read(Object? json, String at) {
    final text = readText(json, at);
    for (final value in values) {
      if (value.wire == text) return value;
    }
    return unknown;
  }
}

class PersonDto {
  const PersonDto({required this.id, required this.name, required this.relation, this.birthYear, this.age, required this.gender, required this.country, required this.pregnancy, required this.mode, required this.allergies, required this.surgeries, required this.conditions, this.heightCm, this.waistCm, this.activity, this.sleepHours, this.budget, required this.allergens, this.place, this.timeMethod, this.night, this.madhab, required this.fasts, required this.medicines, required this.labs});

  static PersonDto read(Object? json, String at) {
    final map = readObject(json, at);
    return PersonDto(
      id: readNumber(map['id'], '$at.id'),
      name: readText(map['name'], '$at.name'),
      relation: Kinship.read(map['relation'], '$at.relation'),
      birthYear: readMaybe(map['birth_year'], (json) => readNumber(json, '$at.birth_year')),
      age: readMaybe(map['age'], (json) => readNumber(json, '$at.age')),
      gender: Gender.read(map['gender'], '$at.gender'),
      country: readText(map['country'], '$at.country'),
      pregnancy: Pregnancy.read(map['pregnancy'], '$at.pregnancy'),
      mode: readText(map['mode'], '$at.mode'),
      allergies: readList(map['allergies'], '$at.allergies', (json, at) => readText(json, at)),
      surgeries: readList(map['surgeries'], '$at.surgeries', (json, at) => readText(json, at)),
      conditions: readList(map['conditions'], '$at.conditions', (json, at) => ProfileConditionDto.read(json, at)),
      heightCm: readMaybe(map['height_cm'], (json) => readNumber(json, '$at.height_cm')),
      waistCm: readMaybe(map['waist_cm'], (json) => readNumber(json, '$at.waist_cm')),
      activity: readMaybe(map['activity'], (json) => Activity.read(json, '$at.activity')),
      sleepHours: readMaybe(map['sleep_hours'], (json) => readNumber(json, '$at.sleep_hours')),
      budget: readMaybe(map['budget'], (json) => Budget.read(json, '$at.budget')),
      allergens: readList(map['allergens'], '$at.allergens', (json, at) => Allergen.read(json, at)),
      place: readMaybe(map['place'], (json) => readText(json, '$at.place')),
      timeMethod: readMaybe(map['time_method'], (json) => readText(json, '$at.time_method')),
      night: readMaybe(map['night'], (json) => NightRule.read(json, '$at.night')),
      madhab: readMaybe(map['madhab'], (json) => Madhab.read(json, '$at.madhab')),
      fasts: readList(map['fasts'], '$at.fasts', (json, at) => readText(json, at)),
      medicines: readList(map['medicines'], '$at.medicines', (json, at) => ProfileMedicineDto.read(json, at)),
      labs: readList(map['labs'], '$at.labs', (json, at) => LabDto.read(json, at)),
    );
  }

  final num id;
  final String name;
  final Kinship relation;
  final num? birthYear;
  final num? age;
  final Gender gender;
  final String country;
  final Pregnancy pregnancy;
  final String mode;
  final List<String> allergies;
  final List<String> surgeries;
  final List<ProfileConditionDto> conditions;
  final num? heightCm;
  final num? waistCm;
  final Activity? activity;
  final num? sleepHours;
  final Budget? budget;
  final List<Allergen> allergens;
  /// code of a place; None = not chosen
  final String? place;
  /// slug of the method fasting times are worked out by; None = as the country does
  final String? timeMethod;
  final NightRule? night;
  final Madhab? madhab;
  /// slugs of the voluntary fasts they keep
  final List<String> fasts;
  final List<ProfileMedicineDto> medicines;
  /// empty unless the tier includes history
  final List<LabDto> labs;

  Map<String, Object?> toJson() => {
    'id': id,
    'name': name,
    'relation': relation.wire,
    'birth_year': birthYear,
    'age': age,
    'gender': gender.wire,
    'country': country,
    'pregnancy': pregnancy.wire,
    'mode': mode,
    'allergies': allergies,
    'surgeries': surgeries,
    'conditions': [for (final item in conditions) item.toJson()],
    'height_cm': heightCm,
    'waist_cm': waistCm,
    'activity': writeMaybe(activity, (value) => value.wire),
    'sleep_hours': sleepHours,
    'budget': writeMaybe(budget, (value) => value.wire),
    'allergens': [for (final item in allergens) item.wire],
    'place': place,
    'time_method': timeMethod,
    'night': writeMaybe(night, (value) => value.wire),
    'madhab': writeMaybe(madhab, (value) => value.wire),
    'fasts': fasts,
    'medicines': [for (final item in medicines) item.toJson()],
    'labs': [for (final item in labs) item.toJson()],
  };
}

class PersonalPlanDto {
  const PersonalPlanDto({required this.profileId, required this.plan, required this.alternatives, this.medication, required this.limited, this.fasting, this.treat, this.place, this.timeMethod, this.night});

  static PersonalPlanDto read(Object? json, String at) {
    final map = readObject(json, at);
    return PersonalPlanDto(
      profileId: readNumber(map['profile_id'], '$at.profile_id'),
      plan: PlanDto.read(map['plan'], '$at.plan'),
      alternatives: readList(map['alternatives'], '$at.alternatives', (json, at) => MealOptionsDto.read(json, at)),
      medication: readMaybe(map['medication'], (json) => MedicationReportDto.read(json, '$at.medication')),
      limited: LimitedDto.read(map['limited'], '$at.limited'),
      fasting: readMaybe(map['fasting'], (json) => FastingNoticeDto.read(json, '$at.fasting')),
      treat: readMaybe(map['treat'], (json) => TreatDayDto.read(json, '$at.treat')),
      place: readMaybe(map['place'], (json) => readText(json, '$at.place')),
      timeMethod: readMaybe(map['time_method'], (json) => readText(json, '$at.time_method')),
      night: readMaybe(map['night'], (json) => NightRule.read(json, '$at.night')),
    );
  }

  final num profileId;
  final PlanDto plan;
  final List<MealOptionsDto> alternatives;
  final MedicationReportDto? medication;
  final LimitedDto limited;
  /// a fast is near and this person should see a doctor first; None = nothing to say
  final FastingNoticeDto? fasting;
  /// one meal a week for a favourite; None under 18 or when the tier has no treat day
  final TreatDayDto? treat;
  /// what this person's fasting times are asked for by, as in `PersonDto`
  final String? place;
  final String? timeMethod;
  final NightRule? night;

  Map<String, Object?> toJson() => {
    'profile_id': profileId,
    'plan': plan.toJson(),
    'alternatives': [for (final item in alternatives) item.toJson()],
    'medication': writeMaybe(medication, (value) => value.toJson()),
    'limited': limited.toJson(),
    'fasting': writeMaybe(fasting, (value) => value.toJson()),
    'treat': writeMaybe(treat, (value) => value.toJson()),
    'place': place,
    'time_method': timeMethod,
    'night': writeMaybe(night, (value) => value.wire),
  };
}

class PlaceDto {
  const PlaceDto({required this.code, required this.name, this.region, required this.country, required this.countryCode, required this.timezone, required this.hasTable});

  static PlaceDto read(Object? json, String at) {
    final map = readObject(json, at);
    return PlaceDto(
      code: readText(map['code'], '$at.code'),
      name: readText(map['name'], '$at.name'),
      region: readMaybe(map['region'], (json) => readText(json, '$at.region')),
      country: readText(map['country'], '$at.country'),
      countryCode: readText(map['country_code'], '$at.country_code'),
      timezone: readText(map['timezone'], '$at.timezone'),
      hasTable: readSwitch(map['has_table'], '$at.has_table'),
    );
  }

  final String code;
  final String name;
  /// tells two places of one name apart: a state, or the big city nearby
  final String? region;
  final String country;
  final String countryCode;
  /// IANA name, such as "Europe/London"
  final String timezone;
  /// true = a district of Bangladesh, whose times an official table gives
  final bool hasTable;

  Map<String, Object?> toJson() => {
    'code': code,
    'name': name,
    'region': region,
    'country': country,
    'country_code': countryCode,
    'timezone': timezone,
    'has_table': hasTable,
  };
}

class PlanDto {
  const PlanDto({required this.profile, required this.meals, required this.foods, required this.timing, required this.habits, required this.notes, required this.sources, this.mode, this.menu, required this.insights});

  static PlanDto read(Object? json, String at) {
    final map = readObject(json, at);
    return PlanDto(
      profile: ProfileDto.read(map['profile'], '$at.profile'),
      meals: readList(map['meals'], '$at.meals', (json, at) => MealDto.read(json, at)),
      foods: PlanFoodsDto.read(map['foods'], '$at.foods'),
      timing: PlanTimingDto.read(map['timing'], '$at.timing'),
      habits: readList(map['habits'], '$at.habits', (json, at) => HabitDto.read(json, at)),
      notes: readList(map['notes'], '$at.notes', (json, at) => readText(json, at)),
      sources: readList(map['sources'], '$at.sources', (json, at) => SourceDto.read(json, at)),
      mode: readMaybe(map['mode'], (json) => DietModeDto.read(json, '$at.mode')),
      menu: readMaybe(map['menu'], (json) => FastMenuDto.read(json, '$at.menu')),
      insights: readList(map['insights'], '$at.insights', (json, at) => InsightDto.read(json, at)),
    );
  }

  final ProfileDto profile;
  final List<MealDto> meals;
  final PlanFoodsDto foods;
  final PlanTimingDto timing;
  final List<HabitDto> habits;
  final List<String> notes;
  final List<SourceDto> sources;
  /// the diet mode the plan follows, with its meals, tips and how the chosen conditions fit it
  final DietModeDto? mode;
  /// what to eat at the mode's own meals; None when the mode has no menus of its own
  final FastMenuDto? menu;
  /// what the extra criteria (body measures, habits, labs) say, each cited; empty when none were given
  final List<InsightDto> insights;

  Map<String, Object?> toJson() => {
    'profile': profile.toJson(),
    'meals': [for (final item in meals) item.toJson()],
    'foods': foods.toJson(),
    'timing': timing.toJson(),
    'habits': [for (final item in habits) item.toJson()],
    'notes': notes,
    'sources': [for (final item in sources) item.toJson()],
    'mode': writeMaybe(mode, (value) => value.toJson()),
    'menu': writeMaybe(menu, (value) => value.toJson()),
    'insights': [for (final item in insights) item.toJson()],
  };
}

class PlanFoodDto {
  const PlanFoodDto({required this.slug, required this.name, this.image, this.cutout, required this.category, this.bestWay, required this.verdict, required this.conflict, required this.reasons, required this.why, this.cost});

  static PlanFoodDto read(Object? json, String at) {
    final map = readObject(json, at);
    return PlanFoodDto(
      slug: readText(map['slug'], '$at.slug'),
      name: readText(map['name'], '$at.name'),
      image: readMaybe(map['image'], (json) => readText(json, '$at.image')),
      cutout: readMaybe(map['cutout'], (json) => readText(json, '$at.cutout')),
      category: readText(map['category'], '$at.category'),
      bestWay: readMaybe(map['best_way'], (json) => readText(json, '$at.best_way')),
      verdict: Verdict.read(map['verdict'], '$at.verdict'),
      conflict: readSwitch(map['conflict'], '$at.conflict'),
      reasons: readList(map['reasons'], '$at.reasons', (json, at) => ReasonDto.read(json, at)),
      why: WhyDto.read(map['why'], '$at.why'),
      cost: readMaybe(map['cost'], (json) => readNumber(json, '$at.cost')),
    );
  }

  final String slug;
  final String name;
  final String? image;
  /// the same food as a transparent image (no background), when one exists
  final String? cutout;
  final String category;
  /// the lightest way to cook it, e.g. "Whole, poached" (None when the food has one way only)
  final String? bestWay;
  final Verdict verdict;
  /// Conditions disagree (one recommends, another restricts): the stricter one won.
  final bool conflict;
  final List<ReasonDto> reasons;
  /// the one reason that decided the verdict
  final WhyDto why;
  /// a rough cost band 1 (everyday) to 3 (costly), when known
  final num? cost;

  Map<String, Object?> toJson() => {
    'slug': slug,
    'name': name,
    'image': image,
    'cutout': cutout,
    'category': category,
    'best_way': bestWay,
    'verdict': verdict.wire,
    'conflict': conflict,
    'reasons': [for (final item in reasons) item.toJson()],
    'why': why.toJson(),
    'cost': cost,
  };
}

class PlanFoodsDto {
  const PlanFoodsDto({required this.avoid, required this.limit, required this.recommended});

  static PlanFoodsDto read(Object? json, String at) {
    final map = readObject(json, at);
    return PlanFoodsDto(
      avoid: readList(map['avoid'], '$at.avoid', (json, at) => PlanFoodDto.read(json, at)),
      limit: readList(map['limit'], '$at.limit', (json, at) => PlanFoodDto.read(json, at)),
      recommended: readList(map['recommended'], '$at.recommended', (json, at) => PlanFoodDto.read(json, at)),
    );
  }

  final List<PlanFoodDto> avoid;
  final List<PlanFoodDto> limit;
  final List<PlanFoodDto> recommended;

  Map<String, Object?> toJson() => {
    'avoid': [for (final item in avoid) item.toJson()],
    'limit': [for (final item in limit) item.toJson()],
    'recommended': [for (final item in recommended) item.toJson()],
  };
}

class PlanTimingDto {
  const PlanTimingDto({required this.doValue, required this.dont});

  static PlanTimingDto read(Object? json, String at) {
    final map = readObject(json, at);
    return PlanTimingDto(
      doValue: readList(map['do'], '$at.do', (json, at) => TimingDto.read(json, at)),
      dont: readList(map['dont'], '$at.dont', (json, at) => TimingDto.read(json, at)),
    );
  }

  final List<TimingDto> doValue;
  final List<TimingDto> dont;

  Map<String, Object?> toJson() => {
    'do': [for (final item in doValue) item.toJson()],
    'dont': [for (final item in dont) item.toJson()],
  };
}

class PostCardDto {
  const PostCardDto({required this.slug, required this.title, required this.excerpt, required this.tags, required this.readingMinutes, this.image, required this.publishedOn});

  static PostCardDto read(Object? json, String at) {
    final map = readObject(json, at);
    return PostCardDto(
      slug: readText(map['slug'], '$at.slug'),
      title: readText(map['title'], '$at.title'),
      excerpt: readText(map['excerpt'], '$at.excerpt'),
      tags: readList(map['tags'], '$at.tags', (json, at) => readText(json, at)),
      readingMinutes: readNumber(map['reading_minutes'], '$at.reading_minutes'),
      image: readMaybe(map['image'], (json) => readText(json, '$at.image')),
      publishedOn: readText(map['published_on'], '$at.published_on'),
    );
  }

  final String slug;
  final String title;
  final String excerpt;
  final List<String> tags;
  final num readingMinutes;
  final String? image;
  /// ISO date (YYYY-MM-DD)
  final String publishedOn;

  Map<String, Object?> toJson() => {
    'slug': slug,
    'title': title,
    'excerpt': excerpt,
    'tags': tags,
    'reading_minutes': readingMinutes,
    'image': image,
    'published_on': publishedOn,
  };
}

class PostDto {
  const PostDto({required this.body, required this.sources, required this.slug, required this.title, required this.excerpt, required this.tags, required this.readingMinutes, this.image, required this.publishedOn});

  static PostDto read(Object? json, String at) {
    final map = readObject(json, at);
    return PostDto(
      body: readList(map['body'], '$at.body', (json, at) => readText(json, at)),
      sources: readList(map['sources'], '$at.sources', (json, at) => SourceDto.read(json, at)),
      slug: readText(map['slug'], '$at.slug'),
      title: readText(map['title'], '$at.title'),
      excerpt: readText(map['excerpt'], '$at.excerpt'),
      tags: readList(map['tags'], '$at.tags', (json, at) => readText(json, at)),
      readingMinutes: readNumber(map['reading_minutes'], '$at.reading_minutes'),
      image: readMaybe(map['image'], (json) => readText(json, '$at.image')),
      publishedOn: readText(map['published_on'], '$at.published_on'),
    );
  }

  /// a line is a paragraph, "## " a subheading, "- " a bullet
  final List<String> body;
  final List<SourceDto> sources;
  final String slug;
  final String title;
  final String excerpt;
  final List<String> tags;
  final num readingMinutes;
  final String? image;
  /// ISO date (YYYY-MM-DD)
  final String publishedOn;

  Map<String, Object?> toJson() => {
    'body': body,
    'sources': [for (final item in sources) item.toJson()],
    'slug': slug,
    'title': title,
    'excerpt': excerpt,
    'tags': tags,
    'reading_minutes': readingMinutes,
    'image': image,
    'published_on': publishedOn,
  };
}

enum Pregnancy {
  none('none'),
  pregnant('pregnant'),
  breastfeeding('breastfeeding'),

  /// a value this version of the app does not know yet
  unknown('');

  const Pregnancy(this.wire);

  /// the word the API uses
  final String wire;

  static Pregnancy read(Object? json, String at) {
    final text = readText(json, at);
    for (final value in values) {
      if (value.wire == text) return value;
    }
    return unknown;
  }
}

class ProfileConditionDto {
  const ProfileConditionDto({required this.condition, this.diagnosedYear});

  static ProfileConditionDto read(Object? json, String at) {
    final map = readObject(json, at);
    return ProfileConditionDto(
      condition: ConditionTagDto.read(map['condition'], '$at.condition'),
      diagnosedYear: readMaybe(map['diagnosed_year'], (json) => readNumber(json, '$at.diagnosed_year')),
    );
  }

  final ConditionTagDto condition;
  final num? diagnosedYear;

  Map<String, Object?> toJson() => {
    'condition': condition.toJson(),
    'diagnosed_year': diagnosedYear,
  };
}

class ProfileDto {
  const ProfileDto({required this.country, required this.age, required this.ageGroup, required this.gender, required this.conditions});

  static ProfileDto read(Object? json, String at) {
    final map = readObject(json, at);
    return ProfileDto(
      country: readText(map['country'], '$at.country'),
      age: readNumber(map['age'], '$at.age'),
      ageGroup: AgeGroup.read(map['age_group'], '$at.age_group'),
      gender: Gender.read(map['gender'], '$at.gender'),
      conditions: readList(map['conditions'], '$at.conditions', (json, at) => ConditionTagDto.read(json, at)),
    );
  }

  final String country;
  final num age;
  final AgeGroup ageGroup;
  final Gender gender;
  final List<ConditionTagDto> conditions;

  Map<String, Object?> toJson() => {
    'country': country,
    'age': age,
    'age_group': ageGroup.wire,
    'gender': gender.wire,
    'conditions': [for (final item in conditions) item.toJson()],
  };
}

class ProfileInputDto {
  const ProfileInputDto({required this.name, required this.relation, this.birthYear, required this.gender, this.country, this.pregnancy, this.mode, required this.allergies, required this.surgeries, required this.conditions, this.heightCm, this.waistCm, this.activity, this.sleepHours, this.budget, required this.allergens, this.place});

  static ProfileInputDto read(Object? json, String at) {
    final map = readObject(json, at);
    return ProfileInputDto(
      name: readText(map['name'], '$at.name'),
      relation: Kinship.read(map['relation'], '$at.relation'),
      birthYear: readMaybe(map['birth_year'], (json) => readNumber(json, '$at.birth_year')),
      gender: Gender.read(map['gender'], '$at.gender'),
      country: readMaybe(map['country'], (json) => readText(json, '$at.country')),
      pregnancy: readMaybe(map['pregnancy'], (json) => Pregnancy.read(json, '$at.pregnancy')),
      mode: readMaybe(map['mode'], (json) => readText(json, '$at.mode')),
      allergies: readList(map['allergies'], '$at.allergies', (json, at) => readText(json, at)),
      surgeries: readList(map['surgeries'], '$at.surgeries', (json, at) => readText(json, at)),
      conditions: readList(map['conditions'], '$at.conditions', (json, at) => ConditionInputDto.read(json, at)),
      heightCm: readMaybe(map['height_cm'], (json) => readNumber(json, '$at.height_cm')),
      waistCm: readMaybe(map['waist_cm'], (json) => readNumber(json, '$at.waist_cm')),
      activity: readMaybe(map['activity'], (json) => Activity.read(json, '$at.activity')),
      sleepHours: readMaybe(map['sleep_hours'], (json) => readNumber(json, '$at.sleep_hours')),
      budget: readMaybe(map['budget'], (json) => Budget.read(json, '$at.budget')),
      allergens: readList(map['allergens'], '$at.allergens', (json, at) => Allergen.read(json, at)),
      place: readMaybe(map['place'], (json) => readText(json, '$at.place')),
    );
  }

  final String name;
  final Kinship relation;
  final num? birthYear;
  final Gender gender;
  final String? country;
  final Pregnancy? pregnancy;
  final String? mode;
  final List<String> allergies;
  final List<String> surgeries;
  final List<ConditionInputDto> conditions;
  final num? heightCm;
  final num? waistCm;
  final Activity? activity;
  final num? sleepHours;
  final Budget? budget;
  /// allergens and intolerances the engine matches foods on (a closed list)
  final List<Allergen> allergens;
  /// code of a place, for sehri and iftar times; absent = not chosen
  final String? place;

  Map<String, Object?> toJson() => {
    'name': name,
    'relation': relation.wire,
    'birth_year': birthYear,
    'gender': gender.wire,
    'country': country,
    'pregnancy': writeMaybe(pregnancy, (value) => value.wire),
    'mode': mode,
    'allergies': allergies,
    'surgeries': surgeries,
    'conditions': [for (final item in conditions) item.toJson()],
    'height_cm': heightCm,
    'waist_cm': waistCm,
    'activity': writeMaybe(activity, (value) => value.wire),
    'sleep_hours': sleepHours,
    'budget': writeMaybe(budget, (value) => value.wire),
    'allergens': [for (final item in allergens) item.wire],
    'place': place,
  };
}

class ProfileMedicineDto {
  const ProfileMedicineDto({required this.id, required this.name, this.generic, this.company, this.strength, this.form, required this.doseText, required this.times, required this.foodTiming, this.startedOn, this.stoppedOn, required this.note});

  static ProfileMedicineDto read(Object? json, String at) {
    final map = readObject(json, at);
    return ProfileMedicineDto(
      id: readNumber(map['id'], '$at.id'),
      name: readText(map['name'], '$at.name'),
      generic: readMaybe(map['generic'], (json) => GenericBriefDto.read(json, '$at.generic')),
      company: readMaybe(map['company'], (json) => readText(json, '$at.company')),
      strength: readMaybe(map['strength'], (json) => readText(json, '$at.strength')),
      form: readMaybe(map['form'], (json) => MedicineForm.read(json, '$at.form')),
      doseText: readText(map['dose_text'], '$at.dose_text'),
      times: readList(map['times'], '$at.times', (json, at) => DayPart.read(json, at)),
      foodTiming: FoodTiming.read(map['food_timing'], '$at.food_timing'),
      startedOn: readMaybe(map['started_on'], (json) => readText(json, '$at.started_on')),
      stoppedOn: readMaybe(map['stopped_on'], (json) => readText(json, '$at.stopped_on')),
      note: readText(map['note'], '$at.note'),
    );
  }

  final num id;
  /// brand, else the typed name, else the generic name
  final String name;
  final GenericBriefDto? generic;
  final String? company;
  final String? strength;
  final MedicineForm? form;
  /// as the person's doctor prescribed, in their words
  final String doseText;
  final List<DayPart> times;
  final FoodTiming foodTiming;
  final String? startedOn;
  final String? stoppedOn;
  final String note;

  Map<String, Object?> toJson() => {
    'id': id,
    'name': name,
    'generic': writeMaybe(generic, (value) => value.toJson()),
    'company': company,
    'strength': strength,
    'form': writeMaybe(form, (value) => value.wire),
    'dose_text': doseText,
    'times': [for (final item in times) item.wire],
    'food_timing': foodTiming.wire,
    'started_on': startedOn,
    'stopped_on': stoppedOn,
    'note': note,
  };
}

class ReasonDto {
  const ReasonDto({required this.condition, required this.color, required this.verdict, required this.reason});

  static ReasonDto read(Object? json, String at) {
    final map = readObject(json, at);
    return ReasonDto(
      condition: readText(map['condition'], '$at.condition'),
      color: readText(map['color'], '$at.color'),
      verdict: Verdict.read(map['verdict'], '$at.verdict'),
      reason: readText(map['reason'], '$at.reason'),
    );
  }

  final String condition;
  final String color;
  final Verdict verdict;
  final String reason;

  Map<String, Object?> toJson() => {
    'condition': condition,
    'color': color,
    'verdict': verdict.wire,
    'reason': reason,
  };
}

class RecipeCardDto {
  const RecipeCardDto({required this.slug, required this.kind, required this.title, required this.summary, required this.minutes, required this.servings, required this.difficulty, this.image, required this.fit, required this.hasVideo, required this.prepMinutes, required this.cookMinutes, required this.ingredientCount, this.kcal});

  static RecipeCardDto read(Object? json, String at) {
    final map = readObject(json, at);
    return RecipeCardDto(
      slug: readText(map['slug'], '$at.slug'),
      kind: RecipeKind.read(map['kind'], '$at.kind'),
      title: readText(map['title'], '$at.title'),
      summary: readText(map['summary'], '$at.summary'),
      minutes: readNumber(map['minutes'], '$at.minutes'),
      servings: readNumber(map['servings'], '$at.servings'),
      difficulty: Difficulty.read(map['difficulty'], '$at.difficulty'),
      image: readMaybe(map['image'], (json) => readText(json, '$at.image')),
      fit: readList(map['fit'], '$at.fit', (json, at) => RecipeFitDto.read(json, at)),
      hasVideo: readSwitch(map['has_video'], '$at.has_video'),
      prepMinutes: readNumber(map['prep_minutes'], '$at.prep_minutes'),
      cookMinutes: readNumber(map['cook_minutes'], '$at.cook_minutes'),
      ingredientCount: readNumber(map['ingredient_count'], '$at.ingredient_count'),
      kcal: readMaybe(map['kcal'], (json) => readNumber(json, '$at.kcal')),
    );
  }

  final String slug;
  final RecipeKind kind;
  final String title;
  final String summary;
  final num minutes;
  final num servings;
  final Difficulty difficulty;
  final String? image;
  final List<RecipeFitDto> fit;
  /// a cooking video is attached
  final bool hasVideo;
  final num prepMinutes;
  final num cookMinutes;
  /// how many ingredients the recipe lists
  final num ingredientCount;
  /// of one serving, about; None = it cannot be counted
  final num? kcal;

  Map<String, Object?> toJson() => {
    'slug': slug,
    'kind': kind.wire,
    'title': title,
    'summary': summary,
    'minutes': minutes,
    'servings': servings,
    'difficulty': difficulty.wire,
    'image': image,
    'fit': [for (final item in fit) item.toJson()],
    'has_video': hasVideo,
    'prep_minutes': prepMinutes,
    'cook_minutes': cookMinutes,
    'ingredient_count': ingredientCount,
    'kcal': kcal,
  };
}

class RecipeDto {
  const RecipeDto({required this.amountsFor, required this.ingredients, required this.steps, required this.timers, required this.tips, this.figures, this.videoUrl, this.videoChannel, required this.slug, required this.kind, required this.title, required this.summary, required this.minutes, required this.servings, required this.difficulty, this.image, required this.fit, required this.hasVideo, required this.prepMinutes, required this.cookMinutes, required this.ingredientCount, this.kcal});

  static RecipeDto read(Object? json, String at) {
    final map = readObject(json, at);
    return RecipeDto(
      amountsFor: readNumber(map['amounts_for'], '$at.amounts_for'),
      ingredients: readList(map['ingredients'], '$at.ingredients', (json, at) => IngredientDto.read(json, at)),
      steps: readList(map['steps'], '$at.steps', (json, at) => readText(json, at)),
      timers: readList(map['timers'], '$at.timers', (json, at) => StepTimerDto.read(json, at)),
      tips: readList(map['tips'], '$at.tips', (json, at) => readText(json, at)),
      figures: readMaybe(map['figures'], (json) => RecipeFiguresDto.read(json, '$at.figures')),
      videoUrl: readMaybe(map['video_url'], (json) => readText(json, '$at.video_url')),
      videoChannel: readMaybe(map['video_channel'], (json) => readText(json, '$at.video_channel')),
      slug: readText(map['slug'], '$at.slug'),
      kind: RecipeKind.read(map['kind'], '$at.kind'),
      title: readText(map['title'], '$at.title'),
      summary: readText(map['summary'], '$at.summary'),
      minutes: readNumber(map['minutes'], '$at.minutes'),
      servings: readNumber(map['servings'], '$at.servings'),
      difficulty: Difficulty.read(map['difficulty'], '$at.difficulty'),
      image: readMaybe(map['image'], (json) => readText(json, '$at.image')),
      fit: readList(map['fit'], '$at.fit', (json, at) => RecipeFitDto.read(json, at)),
      hasVideo: readSwitch(map['has_video'], '$at.has_video'),
      prepMinutes: readNumber(map['prep_minutes'], '$at.prep_minutes'),
      cookMinutes: readNumber(map['cook_minutes'], '$at.cook_minutes'),
      ingredientCount: readNumber(map['ingredient_count'], '$at.ingredient_count'),
      kcal: readMaybe(map['kcal'], (json) => readNumber(json, '$at.kcal')),
    );
  }

  /// how many people `ingredients` is for: `?servings=`, else the recipe's own number
  final num amountsFor;
  final List<IngredientDto> ingredients;
  final List<String> steps;
  /// the times the steps name, in their order; not longer for more people
  final List<StepTimerDto> timers;
  final List<String> tips;
  /// None = it cannot be counted
  final RecipeFiguresDto? figures;
  final String? videoUrl;
  /// who made the video (credit)
  final String? videoChannel;
  final String slug;
  final RecipeKind kind;
  final String title;
  final String summary;
  final num minutes;
  final num servings;
  final Difficulty difficulty;
  final String? image;
  final List<RecipeFitDto> fit;
  /// a cooking video is attached
  final bool hasVideo;
  final num prepMinutes;
  final num cookMinutes;
  /// how many ingredients the recipe lists
  final num ingredientCount;
  /// of one serving, about; None = it cannot be counted
  final num? kcal;

  Map<String, Object?> toJson() => {
    'amounts_for': amountsFor,
    'ingredients': [for (final item in ingredients) item.toJson()],
    'steps': steps,
    'timers': [for (final item in timers) item.toJson()],
    'tips': tips,
    'figures': writeMaybe(figures, (value) => value.toJson()),
    'video_url': videoUrl,
    'video_channel': videoChannel,
    'slug': slug,
    'kind': kind.wire,
    'title': title,
    'summary': summary,
    'minutes': minutes,
    'servings': servings,
    'difficulty': difficulty.wire,
    'image': image,
    'fit': [for (final item in fit) item.toJson()],
    'has_video': hasVideo,
    'prep_minutes': prepMinutes,
    'cook_minutes': cookMinutes,
    'ingredient_count': ingredientCount,
    'kcal': kcal,
  };
}

/// What one serving comes to, from weights that were estimated from the amounts.
class RecipeFiguresDto {
  const RecipeFiguresDto({required this.each, required this.grams, required this.uncounted});

  static RecipeFiguresDto read(Object? json, String at) {
    final map = readObject(json, at);
    return RecipeFiguresDto(
      each: NutrientsDto.read(map['each'], '$at.each'),
      grams: readNumber(map['grams'], '$at.grams'),
      uncounted: readList(map['uncounted'], '$at.uncounted', (json, at) => readText(json, at)),
    );
  }

  final NutrientsDto each;
  /// of one serving, as it goes into the pot and without the water
  final num grams;
  /// what the figures leave out (salt to taste)
  final List<String> uncounted;

  Map<String, Object?> toJson() => {
    'each': each.toJson(),
    'grams': grams,
    'uncounted': uncounted,
  };
}

/// How a recipe sits with one condition: the strictest verdict among the catalogue foods it uses.
class RecipeFitDto {
  const RecipeFitDto({required this.condition, required this.verdict, required this.because});

  static RecipeFitDto read(Object? json, String at) {
    final map = readObject(json, at);
    return RecipeFitDto(
      condition: ConditionTagDto.read(map['condition'], '$at.condition'),
      verdict: Verdict.read(map['verdict'], '$at.verdict'),
      because: readText(map['because'], '$at.because'),
    );
  }

  final ConditionTagDto condition;
  final Verdict verdict;
  /// the ingredient that decided it (the strictest one)
  final String because;

  Map<String, Object?> toJson() => {
    'condition': condition.toJson(),
    'verdict': verdict.wire,
    'because': because,
  };
}

/// What a recipe is for in the day.
enum RecipeKind {
  main('main'),
  side('side'),
  breakfast('breakfast'),
  snack('snack'),
  drink('drink'),

  /// a value this version of the app does not know yet
  unknown('');

  const RecipeKind(this.wire);

  /// the word the API uses
  final String wire;

  static RecipeKind read(Object? json, String at) {
    final text = readText(json, at);
    for (final value in values) {
      if (value.wire == text) return value;
    }
    return unknown;
  }
}

/// What a number of the day is measured against, without a day: for a line across a chart.
class ReferenceDto {
  const ReferenceDto({required this.key, required this.kind, required this.unit, required this.target});

  static ReferenceDto read(Object? json, String at) {
    final map = readObject(json, at);
    return ReferenceDto(
      key: MeterKey.read(map['key'], '$at.key'),
      kind: MeterKind.read(map['kind'], '$at.kind'),
      unit: readText(map['unit'], '$at.unit'),
      target: readNumber(map['target'], '$at.target'),
    );
  }

  final MeterKey key;
  final MeterKind kind;
  final String unit;
  final num target;

  Map<String, Object?> toJson() => {
    'key': key.wire,
    'kind': kind.wire,
    'unit': unit,
    'target': target,
  };
}

/// What a signed-in account may do. Super admin also edits tiers and roles; editor edits content only.
enum Role {
  superAdmin('super_admin'),
  admin('admin'),
  editor('editor'),
  medicalReviewer('medical_reviewer'),
  user('user'),

  /// a value this version of the app does not know yet
  unknown('');

  const Role(this.wire);

  /// the word the API uses
  final String wire;

  static Role read(Object? json, String at) {
    final text = readText(json, at);
    for (final value in values) {
      if (value.wire == text) return value;
    }
    return unknown;
  }
}

/// What the app does on a phone whose protection was taken off (rooted, jailbroken).
enum RootedPolicy {
  nothing('nothing'),
  warn('warn'),
  noPersonalData('no_personal_data'),

  /// a value this version of the app does not know yet
  unknown('');

  const RootedPolicy(this.wire);

  /// the word the API uses
  final String wire;

  static RootedPolicy read(Object? json, String at) {
    final text = readText(json, at);
    for (final value in values) {
      if (value.wire == text) return value;
    }
    return unknown;
  }
}

class SavedDto {
  const SavedDto({required this.id});

  static SavedDto read(Object? json, String at) {
    final map = readObject(json, at);
    return SavedDto(
      id: readNumber(map['id'], '$at.id'),
    );
  }

  final num id;

  Map<String, Object?> toJson() => {
    'id': id,
  };
}

enum Severity {
  caution('caution'),
  serious('serious'),

  /// a value this version of the app does not know yet
  unknown('');

  const Severity(this.wire);

  /// the word the API uses
  final String wire;

  static Severity read(Object? json, String at) {
    final text = readText(json, at);
    for (final value in values) {
      if (value.wire == text) return value;
    }
    return unknown;
  }
}

class SourceDto {
  const SourceDto({required this.title, required this.publisher, this.url, this.year});

  static SourceDto read(Object? json, String at) {
    final map = readObject(json, at);
    return SourceDto(
      title: readText(map['title'], '$at.title'),
      publisher: readText(map['publisher'], '$at.publisher'),
      url: readMaybe(map['url'], (json) => readText(json, '$at.url')),
      year: readMaybe(map['year'], (json) => readNumber(json, '$at.year')),
    );
  }

  final String title;
  final String publisher;
  final String? url;
  final num? year;

  Map<String, Object?> toJson() => {
    'title': title,
    'publisher': publisher,
    'url': url,
    'year': year,
  };
}

/// A time one step of the method names. Several can belong to one step.
class StepTimerDto {
  const StepTimerDto({required this.step, required this.seconds, this.mostSeconds});

  static StepTimerDto read(Object? json, String at) {
    final map = readObject(json, at);
    return StepTimerDto(
      step: readNumber(map['step'], '$at.step'),
      seconds: readNumber(map['seconds'], '$at.seconds'),
      mostSeconds: readMaybe(map['most_seconds'], (json) => readNumber(json, '$at.most_seconds')),
    );
  }

  /// which of `steps`, counted from 0
  final num step;
  final num seconds;
  /// "30 to 40 minutes": look at `seconds`, done by this
  final num? mostSeconds;

  Map<String, Object?> toJson() => {
    'step': step,
    'seconds': seconds,
    'most_seconds': mostSeconds,
  };
}

class StopMedicineDto {
  const StopMedicineDto({this.stoppedOn});

  static StopMedicineDto read(Object? json, String at) {
    final map = readObject(json, at);
    return StopMedicineDto(
      stoppedOn: readMaybe(map['stopped_on'], (json) => readText(json, '$at.stopped_on')),
    );
  }

  /// YYYY-MM-DD keeps it in history as stopped; null removes it
  final String? stoppedOn;

  Map<String, Object?> toJson() => {
    'stopped_on': stoppedOn,
  };
}

class SubcategoryDto {
  const SubcategoryDto({required this.slug, required this.category, required this.name});

  static SubcategoryDto read(Object? json, String at) {
    final map = readObject(json, at);
    return SubcategoryDto(
      slug: readText(map['slug'], '$at.slug'),
      category: readText(map['category'], '$at.category'),
      name: readText(map['name'], '$at.name'),
    );
  }

  final String slug;
  final String category;
  final String name;

  Map<String, Object?> toJson() => {
    'slug': slug,
    'category': category,
    'name': name,
  };
}

class TierDto {
  const TierDto({required this.slug, required this.name, required this.summary, this.priceBdt, required this.isDefault, required this.features});

  static TierDto read(Object? json, String at) {
    final map = readObject(json, at);
    return TierDto(
      slug: readText(map['slug'], '$at.slug'),
      name: readText(map['name'], '$at.name'),
      summary: readText(map['summary'], '$at.summary'),
      priceBdt: readMaybe(map['price_bdt'], (json) => readNumber(json, '$at.price_bdt')),
      isDefault: readSwitch(map['is_default'], '$at.is_default'),
      features: readList(map['features'], '$at.features', (json, at) => FeatureValueDto.read(json, at)),
    );
  }

  final String slug;
  final String name;
  final String summary;
  final num? priceBdt;
  final bool isDefault;
  final List<FeatureValueDto> features;

  Map<String, Object?> toJson() => {
    'slug': slug,
    'name': name,
    'summary': summary,
    'price_bdt': priceBdt,
    'is_default': isDefault,
    'features': [for (final item in features) item.toJson()],
  };
}

/// How times are worked out where no official table exists.
class TimeMethodDto {
  const TimeMethodDto({required this.slug, required this.name, required this.fajrAngle, required this.sehriCare, required this.fajrCare, required this.iftarCare});

  static TimeMethodDto read(Object? json, String at) {
    final map = readObject(json, at);
    return TimeMethodDto(
      slug: readText(map['slug'], '$at.slug'),
      name: readText(map['name'], '$at.name'),
      fajrAngle: readNumber(map['fajr_angle'], '$at.fajr_angle'),
      sehriCare: readNumber(map['sehri_care'], '$at.sehri_care'),
      fajrCare: readNumber(map['fajr_care'], '$at.fajr_care'),
      iftarCare: readNumber(map['iftar_care'], '$at.iftar_care'),
    );
  }

  final String slug;
  final String name;
  final num fajrAngle;
  final num sehriCare;
  final num fajrCare;
  final num iftarCare;

  Map<String, Object?> toJson() => {
    'slug': slug,
    'name': name,
    'fajr_angle': fajrAngle,
    'sehri_care': sehriCare,
    'fajr_care': fajrCare,
    'iftar_care': iftarCare,
  };
}

class TimingDto {
  const TimingDto({required this.kind, this.time, required this.title, required this.detail, this.condition});

  static TimingDto read(Object? json, String at) {
    final map = readObject(json, at);
    return TimingDto(
      kind: TimingKind.read(map['kind'], '$at.kind'),
      time: readMaybe(map['time'], (json) => readText(json, '$at.time')),
      title: readText(map['title'], '$at.title'),
      detail: readText(map['detail'], '$at.detail'),
      condition: readMaybe(map['condition'], (json) => ConditionTagDto.read(json, '$at.condition')),
    );
  }

  final TimingKind kind;
  final String? time;
  final String title;
  final String detail;
  final ConditionTagDto? condition;

  Map<String, Object?> toJson() => {
    'kind': kind.wire,
    'time': time,
    'title': title,
    'detail': detail,
    'condition': writeMaybe(condition, (value) => value.toJson()),
  };
}

enum TimingKind {
  doValue('do'),
  dont('dont'),

  /// a value this version of the app does not know yet
  unknown('');

  const TimingKind(this.wire);

  /// the word the API uses
  final String wire;

  static TimingKind read(Object? json, String at) {
    final text = readText(json, at);
    for (final value in values) {
      if (value.wire == text) return value;
    }
    return unknown;
  }
}

/// Why to ask a doctor before turning it on.
class TreatAskDto {
  const TreatAskDto({required this.basis, required this.key, this.name});

  static TreatAskDto read(Object? json, String at) {
    final map = readObject(json, at);
    return TreatAskDto(
      basis: CautionBasis.read(map['basis'], '$at.basis'),
      key: readText(map['key'], '$at.key'),
      name: readMaybe(map['name'], (json) => readText(json, '$at.name')),
    );
  }

  final CautionBasis basis;
  /// "pregnant", or the medicine's slug
  final String key;
  /// the medicine's name
  final String? name;

  Map<String, Object?> toJson() => {
    'basis': basis.wire,
    'key': key,
    'name': name,
  };
}

/// Absent from the plan for anybody under 18.
class TreatDayDto {
  const TreatDayDto({required this.on, required this.weekday, required this.meal, this.dish, required this.needsBirthYear, required this.askFirst, required this.asked, this.restsUntil, this.next, required this.plates, required this.lighter, required this.leftOut, required this.unchecked});

  static TreatDayDto read(Object? json, String at) {
    final map = readObject(json, at);
    return TreatDayDto(
      on: readSwitch(map['on'], '$at.on'),
      weekday: readNumber(map['weekday'], '$at.weekday'),
      meal: TreatMeal.read(map['meal'], '$at.meal'),
      dish: readMaybe(map['dish'], (json) => readText(json, '$at.dish')),
      needsBirthYear: readSwitch(map['needs_birth_year'], '$at.needs_birth_year'),
      askFirst: readList(map['ask_first'], '$at.ask_first', (json, at) => TreatAskDto.read(json, at)),
      asked: readSwitch(map['asked'], '$at.asked'),
      restsUntil: readMaybe(map['rests_until'], (json) => readText(json, '$at.rests_until')),
      next: readMaybe(map['next'], (json) => TreatNextDto.read(json, '$at.next')),
      plates: readList(map['plates'], '$at.plates', (json, at) => TreatPlateDto.read(json, at)),
      lighter: readList(map['lighter'], '$at.lighter', (json, at) => TreatRecipeDto.read(json, at)),
      leftOut: readList(map['left_out'], '$at.left_out', (json, at) => LeftOutDto.read(json, at)),
      unchecked: readList(map['unchecked'], '$at.unchecked', (json, at) => TreatUncheckedDto.read(json, at)),
    );
  }

  final bool on;
  /// 0 = Sunday ... 6 = Saturday; Friday until they choose
  final num weekday;
  final TreatMeal meal;
  /// the slug of the favourite they picked
  final String? dish;
  /// the birth year is not known: it cannot be turned on yet
  final bool needsBirthYear;
  /// reasons to ask a doctor first; `asked` = they said they have
  final List<TreatAskDto> askFirst;
  final bool asked;
  /// it rests during Ramadan: the last day of the fast it waits for
  final String? restsUntil;
  final TreatNextDto? next;
  /// the rest is empty until it is on and the doctor was asked where needed. Their pick, or the first that suits, leads.
  final List<TreatPlateDto> plates;
  final List<TreatRecipeDto> lighter;
  final List<LeftOutDto> leftOut;
  final List<TreatUncheckedDto> unchecked;

  Map<String, Object?> toJson() => {
    'on': on,
    'weekday': weekday,
    'meal': meal.wire,
    'dish': dish,
    'needs_birth_year': needsBirthYear,
    'ask_first': [for (final item in askFirst) item.toJson()],
    'asked': asked,
    'rests_until': restsUntil,
    'next': writeMaybe(next, (value) => value.toJson()),
    'plates': [for (final item in plates) item.toJson()],
    'lighter': [for (final item in lighter) item.toJson()],
    'left_out': [for (final item in leftOut) item.toJson()],
    'unchecked': [for (final item in unchecked) item.toJson()],
  };
}

class TreatDayInputDto {
  const TreatDayInputDto({this.weekday, required this.meal, this.dish, required this.asked});

  static TreatDayInputDto read(Object? json, String at) {
    final map = readObject(json, at);
    return TreatDayInputDto(
      weekday: readMaybe(map['weekday'], (json) => readNumber(json, '$at.weekday')),
      meal: TreatMeal.read(map['meal'], '$at.meal'),
      dish: readMaybe(map['dish'], (json) => readText(json, '$at.dish')),
      asked: readSwitch(map['asked'], '$at.asked'),
    );
  }

  /// null = off
  final num? weekday;
  final TreatMeal meal;
  final String? dish;
  final bool asked;

  Map<String, Object?> toJson() => {
    'weekday': weekday,
    'meal': meal.wire,
    'dish': dish,
    'asked': asked,
  };
}

/// The meal of the treat day. The values are the slugs of the everyday meals.
enum TreatMeal {
  lunch('lunch'),
  evening('evening'),
  dinner('dinner'),

  /// a value this version of the app does not know yet
  unknown('');

  const TreatMeal(this.wire);

  /// the word the API uses
  final String wire;

  static TreatMeal read(Object? json, String at) {
    final text = readText(json, at);
    for (final value in values) {
      if (value.wire == text) return value;
    }
    return unknown;
  }
}

class TreatMoveDto {
  const TreatMoveDto({required this.day});

  static TreatMoveDto read(Object? json, String at) {
    final map = readObject(json, at);
    return TreatMoveDto(
      day: readText(map['day'], '$at.day'),
    );
  }

  final String day;

  Map<String, Object?> toJson() => {
    'day': day,
  };
}

class TreatNextDto {
  const TreatNextDto({required this.day, required this.regularDay, required this.isToday, required this.days});

  static TreatNextDto read(Object? json, String at) {
    final map = readObject(json, at);
    return TreatNextDto(
      day: readText(map['day'], '$at.day'),
      regularDay: readText(map['regular_day'], '$at.regular_day'),
      isToday: readSwitch(map['is_today'], '$at.is_today'),
      days: readList(map['days'], '$at.days', (json, at) => readText(json, at)),
    );
  }

  /// ISO date
  final String day;
  /// the date it would be without a move
  final String regularDay;
  final bool isToday;
  /// the dates it can be moved to, its own among them
  final List<String> days;

  Map<String, Object?> toJson() => {
    'day': day,
    'regular_day': regularDay,
    'is_today': isToday,
    'days': days,
  };
}

/// A favourite that every condition and allergy of this person allows.
class TreatPlateDto {
  const TreatPlateDto({required this.slug, required this.name, this.image, this.cutout, required this.category, required this.verdict, this.beside, this.lighter});

  static TreatPlateDto read(Object? json, String at) {
    final map = readObject(json, at);
    return TreatPlateDto(
      slug: readText(map['slug'], '$at.slug'),
      name: readText(map['name'], '$at.name'),
      image: readMaybe(map['image'], (json) => readText(json, '$at.image')),
      cutout: readMaybe(map['cutout'], (json) => readText(json, '$at.cutout')),
      category: readText(map['category'], '$at.category'),
      verdict: Verdict.read(map['verdict'], '$at.verdict'),
      beside: readMaybe(map['beside'], (json) => DishBriefDto.read(json, '$at.beside')),
      lighter: readMaybe(map['lighter'], (json) => TreatRecipeDto.read(json, '$at.lighter')),
    );
  }

  final String slug;
  final String name;
  final String? image;
  final String? cutout;
  final String category;
  final Verdict verdict;
  /// what goes well beside it
  final DishBriefDto? beside;
  /// what to have in its place
  final TreatRecipeDto? lighter;

  Map<String, Object?> toJson() => {
    'slug': slug,
    'name': name,
    'image': image,
    'cutout': cutout,
    'category': category,
    'verdict': verdict.wire,
    'beside': writeMaybe(beside, (value) => value.toJson()),
    'lighter': writeMaybe(lighter, (value) => value.toJson()),
  };
}

/// A lighter dish from the home kitchen.
class TreatRecipeDto {
  const TreatRecipeDto({required this.slug, required this.name, this.image, required this.minutes});

  static TreatRecipeDto read(Object? json, String at) {
    final map = readObject(json, at);
    return TreatRecipeDto(
      slug: readText(map['slug'], '$at.slug'),
      name: readText(map['name'], '$at.name'),
      image: readMaybe(map['image'], (json) => readText(json, '$at.image')),
      minutes: readNumber(map['minutes'], '$at.minutes'),
    );
  }

  final String slug;
  final String name;
  final String? image;
  final num minutes;

  Map<String, Object?> toJson() => {
    'slug': slug,
    'name': name,
    'image': image,
    'minutes': minutes,
  };
}

/// A favourite nobody has judged yet for some condition of this person, so it is not offered.
class TreatUncheckedDto {
  const TreatUncheckedDto({required this.name, required this.conditions});

  static TreatUncheckedDto read(Object? json, String at) {
    final map = readObject(json, at);
    return TreatUncheckedDto(
      name: readText(map['name'], '$at.name'),
      conditions: readList(map['conditions'], '$at.conditions', (json, at) => readText(json, at)),
    );
  }

  final String name;
  final List<String> conditions;

  Map<String, Object?> toJson() => {
    'name': name,
    'conditions': conditions,
  };
}

/// Difference per 100 g against the default variant (positive = more).
class VariantDeltaDto {
  const VariantDeltaDto({required this.kcal, required this.fatG});

  static VariantDeltaDto read(Object? json, String at) {
    final map = readObject(json, at);
    return VariantDeltaDto(
      kcal: readNumber(map['kcal'], '$at.kcal'),
      fatG: readNumber(map['fat_g'], '$at.fat_g'),
    );
  }

  final num kcal;
  final num fatG;

  Map<String, Object?> toJson() => {
    'kcal': kcal,
    'fat_g': fatG,
  };
}

class VariantVerdictDto {
  const VariantVerdictDto({required this.condition, required this.verdict, required this.reason, this.source});

  static VariantVerdictDto read(Object? json, String at) {
    final map = readObject(json, at);
    return VariantVerdictDto(
      condition: ConditionTagDto.read(map['condition'], '$at.condition'),
      verdict: Verdict.read(map['verdict'], '$at.verdict'),
      reason: readText(map['reason'], '$at.reason'),
      source: readMaybe(map['source'], (json) => SourceDto.read(json, '$at.source')),
    );
  }

  final ConditionTagDto condition;
  final Verdict verdict;
  final String reason;
  final SourceDto? source;

  Map<String, Object?> toJson() => {
    'condition': condition.toJson(),
    'verdict': verdict.wire,
    'reason': reason,
    'source': writeMaybe(source, (value) => value.toJson()),
  };
}

/// How a food is judged for a condition. Strictest verdict wins when conditions are combined.
enum Verdict {
  avoid('avoid'),
  limit('limit'),
  ok('ok'),
  recommended('recommended'),

  /// a value this version of the app does not know yet
  unknown('');

  const Verdict(this.wire);

  /// the word the API uses
  final String wire;

  static Verdict read(Object? json, String at) {
    final text = readText(json, at);
    for (final value in values) {
      if (value.wire == text) return value;
    }
    return unknown;
  }
}

class VerdictCounts {
  const VerdictCounts({required this.avoid, required this.limit, required this.ok, required this.recommended});

  static VerdictCounts read(Object? json, String at) {
    final map = readObject(json, at);
    return VerdictCounts(
      avoid: readNumber(map['avoid'], '$at.avoid'),
      limit: readNumber(map['limit'], '$at.limit'),
      ok: readNumber(map['ok'], '$at.ok'),
      recommended: readNumber(map['recommended'], '$at.recommended'),
    );
  }

  final num avoid;
  final num limit;
  final num ok;
  final num recommended;

  Map<String, Object?> toJson() => {
    'avoid': avoid,
    'limit': limit,
    'ok': ok,
    'recommended': recommended,
  };
}

/// Whether the website counts its pages, and whether the counts can be passed on to another service (then the reader is asked, once).
class WebCountingDto {
  const WebCountingDto({required this.isOn, this.passesTo});

  static WebCountingDto read(Object? json, String at) {
    final map = readObject(json, at);
    return WebCountingDto(
      isOn: readSwitch(map['is_on'], '$at.is_on'),
      passesTo: readMaybe(map['passes_to'], (json) => readText(json, '$at.passes_to')),
    );
  }

  final bool isOn;
  /// the other service the counts can be passed on to, by name: ask once, and send `visit` only after a yes
  final String? passesTo;

  Map<String, Object?> toJson() => {
    'is_on': isOn,
    'passes_to': passesTo,
  };
}

/// How a verdict came about: a condition's rule, an allergen the person named, or a criterion.
enum WhyBasis {
  condition('condition'),
  allergy('allergy'),

  /// a value this version of the app does not know yet
  unknown('');

  const WhyBasis(this.wire);

  /// the word the API uses
  final String wire;

  static WhyBasis read(Object? json, String at) {
    final text = readText(json, at);
    for (final value in values) {
      if (value.wire == text) return value;
    }
    return unknown;
  }
}

/// Why a verdict is what it is: the rule that won, its condition, its source and when a reviewer last checked it.
class WhyDto {
  const WhyDto({required this.basis, this.ruleId, this.condition, this.allergen, required this.reason, this.source, this.reviewedOn, required this.also});

  static WhyDto read(Object? json, String at) {
    final map = readObject(json, at);
    return WhyDto(
      basis: WhyBasis.read(map['basis'], '$at.basis'),
      ruleId: readMaybe(map['rule_id'], (json) => readNumber(json, '$at.rule_id')),
      condition: readMaybe(map['condition'], (json) => ConditionTagDto.read(json, '$at.condition')),
      allergen: readMaybe(map['allergen'], (json) => Allergen.read(json, '$at.allergen')),
      reason: readText(map['reason'], '$at.reason'),
      source: readMaybe(map['source'], (json) => SourceDto.read(json, '$at.source')),
      reviewedOn: readMaybe(map['reviewed_on'], (json) => readText(json, '$at.reviewed_on')),
      also: readNumber(map['also'], '$at.also'),
    );
  }

  final WhyBasis basis;
  /// the winning rule (None for an allergy)
  final num? ruleId;
  /// the condition that won (None for an allergy)
  final ConditionTagDto? condition;
  final Allergen? allergen;
  final String reason;
  /// the rule's own source, else the first source of its condition
  final SourceDto? source;
  final String? reviewedOn;
  /// how many other conditions also had a say
  final num also;

  Map<String, Object?> toJson() => {
    'basis': basis.wire,
    'rule_id': ruleId,
    'condition': writeMaybe(condition, (value) => value.toJson()),
    'allergen': writeMaybe(allergen, (value) => value.wire),
    'reason': reason,
    'source': writeMaybe(source, (value) => value.toJson()),
    'reviewed_on': reviewedOn,
    'also': also,
  };
}
