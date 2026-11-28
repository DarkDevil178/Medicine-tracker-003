import 'dart:convert';

import '../l10n/strings.dart';

// ---------------------------------------------------------------------------
// Date helpers
// ---------------------------------------------------------------------------

DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

String dateKey(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

DateTime? parseDateKey(String? s) {
  if (s == null || s.isEmpty) return null;
  final p = s.split('-');
  if (p.length != 3) return null;
  return DateTime(int.parse(p[0]), int.parse(p[1]), int.parse(p[2]));
}

// ---------------------------------------------------------------------------
// Enums
// ---------------------------------------------------------------------------

enum MedForm { tablet, capsule, drops, puffs, injection, syrup, cream }

extension MedFormInfo on MedForm {
  String get label {
    switch (this) {
      case MedForm.tablet:
        return t('Tablet');
      case MedForm.capsule:
        return t('Capsule');
      case MedForm.drops:
        return t('Drops');
      case MedForm.puffs:
        return t('Inhaler');
      case MedForm.injection:
        return t('Injection');
      case MedForm.syrup:
        return t('Syrup');
      case MedForm.cream:
        return t('Cream');
    }
  }

  String unit(double amount) {
    final one = amount <= 1;
    switch (this) {
      case MedForm.tablet:
        return one ? t('tablet') : t('tablets');
      case MedForm.capsule:
        return one ? t('capsule') : t('capsules');
      case MedForm.drops:
        return one ? t('drop') : t('drops');
      case MedForm.puffs:
        return one ? t('puff') : t('puffs');
      case MedForm.injection:
        return one ? t('unit') : t('units');
      case MedForm.syrup:
        return t('ml');
      case MedForm.cream:
        return one ? t('application') : t('applications');
    }
  }

  /// Step used by the dose stepper.
  double get step {
    switch (this) {
      case MedForm.tablet:
        return 0.5;
      case MedForm.syrup:
        return 2.5;
      default:
        return 1;
    }
  }
}

enum Frequency {
  onceDaily,
  multipleDaily,
  specificDays,
  everyXHours,
  everyXDays,
  weekly,
  asNeeded,
}

extension FrequencyInfo on Frequency {
  String get label {
    switch (this) {
      case Frequency.onceDaily:
        return t('Once daily');
      case Frequency.multipleDaily:
        return t('Multiple times per day');
      case Frequency.specificDays:
        return t('Specific days');
      case Frequency.everyXHours:
        return t('Every X hours');
      case Frequency.everyXDays:
        return t('Every X days');
      case Frequency.weekly:
        return t('Weekly');
      case Frequency.asNeeded:
        return t('As needed');
    }
  }

  String get hint {
    switch (this) {
      case Frequency.onceDaily:
        return t('One dose every day');
      case Frequency.multipleDaily:
        return t('2 to 6 doses every day');
      case Frequency.specificDays:
        return t('Only on the weekdays you pick');
      case Frequency.everyXHours:
        return t('For example every 6 hours');
      case Frequency.everyXDays:
        return t('For example every 3 days');
      case Frequency.weekly:
        return t('Once a week on one day');
      case Frequency.asNeeded:
        return t('No alarm; log when you take it');
    }
  }
}

enum Meal { breakfast, lunch, dinner, bedtime }

extension MealInfo on Meal {
  String get label {
    switch (this) {
      case Meal.breakfast:
        return t('Breakfast');
      case Meal.lunch:
        return t('Lunch');
      case Meal.dinner:
        return t('Dinner');
      case Meal.bedtime:
        return t('Bedtime');
    }
  }
}

enum FoodTiming { before, after, withFood, emptyStomach, any }

extension FoodTimingInfo on FoodTiming {
  String get label {
    switch (this) {
      case FoodTiming.before:
        return t('Before food');
      case FoodTiming.after:
        return t('After food');
      case FoodTiming.withFood:
        return t('With food');
      case FoodTiming.emptyStomach:
        return t('Empty stomach');
      case FoodTiming.any:
        return t("Doesn't matter");
    }
  }

  bool get hasOffset =>
      this == FoodTiming.before ||
      this == FoodTiming.after ||
      this == FoodTiming.emptyStomach;
}

const List<String> weekdayShort = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
const List<String> monthShort = [
  'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
  'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
];

String formatDate(DateTime d) =>
    '${t(weekdayShort[d.weekday - 1])}, ${d.day} ${t(monthShort[d.month - 1])} ${d.year}';

String formatDateShort(DateTime d) => '${d.day} ${t(monthShort[d.month - 1])}';

String formatMinutes(int minutes) {
  final h = (minutes ~/ 60) % 24;
  final m = minutes % 60;
  final ampm = h < 12 ? 'AM' : 'PM';
  final h12 = h % 12 == 0 ? 12 : h % 12;
  return '$h12:${m.toString().padLeft(2, '0')} $ampm';
}

String formatAmount(double a) {
  if (a == a.roundToDouble()) return a.toInt().toString();
  if ((a * 2) == (a * 2).roundToDouble()) {
    final whole = a.floor();
    return whole == 0 ? '½' : '$whole½';
  }
  return a.toStringAsFixed(1);
}

// ---------------------------------------------------------------------------
// Profile
// ---------------------------------------------------------------------------

class MealTimes {
  int breakfast; // minutes from midnight
  int lunch;
  int dinner;
  int bedtime;

  MealTimes({
    this.breakfast = 8 * 60,
    this.lunch = 13 * 60,
    this.dinner = 20 * 60,
    this.bedtime = 22 * 60,
  });

  int of(Meal m) {
    switch (m) {
      case Meal.breakfast:
        return breakfast;
      case Meal.lunch:
        return lunch;
      case Meal.dinner:
        return dinner;
      case Meal.bedtime:
        return bedtime;
    }
  }

  void set(Meal m, int minutes) {
    switch (m) {
      case Meal.breakfast:
        breakfast = minutes;
        break;
      case Meal.lunch:
        lunch = minutes;
        break;
      case Meal.dinner:
        dinner = minutes;
        break;
      case Meal.bedtime:
        bedtime = minutes;
        break;
    }
  }

  MealTimes copy() => MealTimes(
      breakfast: breakfast, lunch: lunch, dinner: dinner, bedtime: bedtime);

  Map<String, dynamic> toJson() => {
        'breakfast': breakfast,
        'lunch': lunch,
        'dinner': dinner,
        'bedtime': bedtime,
      };

  factory MealTimes.fromJson(Map<String, dynamic> j) => MealTimes(
        breakfast: (j['breakfast'] as num?)?.toInt() ?? 480,
        lunch: (j['lunch'] as num?)?.toInt() ?? 780,
        dinner: (j['dinner'] as num?)?.toInt() ?? 1200,
        bedtime: (j['bedtime'] as num?)?.toInt() ?? 1320,
      );
}

class Profile {
  int? id;
  String name;
  String relation;
  int avatar;
  int colorIndex;
  MealTimes meals;

  // Stored in the "extra" JSON column.
  String ringtone; // content:// uri, empty = default alarm sound
  String ringtoneTitle;
  DateTime? birthDate;
  String bloodGroup;
  String allergies;
  String conditions;
  String emergencyContacts;
  String doctorPhone;
  bool emergencyOnLock;

  Profile({
    this.id,
    required this.name,
    this.relation = 'Self',
    this.avatar = 0,
    this.colorIndex = 0,
    MealTimes? meals,
    this.ringtone = '',
    this.ringtoneTitle = '',
    this.birthDate,
    this.bloodGroup = '',
    this.allergies = '',
    this.conditions = '',
    this.emergencyContacts = '',
    this.doctorPhone = '',
    this.emergencyOnLock = false,
  }) : meals = meals ?? MealTimes();

  int? get age {
    if (birthDate == null) return null;
    final now = DateTime.now();
    var a = now.year - birthDate!.year;
    if (now.month < birthDate!.month ||
        (now.month == birthDate!.month && now.day < birthDate!.day)) {
      a--;
    }
    return a;
  }

  bool get hasEmergencyInfo =>
      bloodGroup.isNotEmpty ||
      allergies.isNotEmpty ||
      conditions.isNotEmpty ||
      emergencyContacts.isNotEmpty ||
      doctorPhone.isNotEmpty;

  Map<String, Object?> toRow() => {
        'id': id,
        'name': name,
        'relation': relation,
        'avatar': avatar,
        'color': colorIndex,
        'meals': jsonEncode(meals.toJson()),
        'extra': jsonEncode({
          'ringtone': ringtone,
          'ringtoneTitle': ringtoneTitle,
          'birthDate': birthDate == null ? null : dateKey(birthDate!),
          'bloodGroup': bloodGroup,
          'allergies': allergies,
          'conditions': conditions,
          'emergencyContacts': emergencyContacts,
          'doctorPhone': doctorPhone,
          'emergencyOnLock': emergencyOnLock,
        }),
      };

  factory Profile.fromRow(Map<String, Object?> r) {
    final x = jsonDecode((r['extra'] as String?) ?? '{}') as Map<String, dynamic>;
    return Profile(
      id: r['id'] as int?,
      name: (r['name'] as String?) ?? '',
      relation: (r['relation'] as String?) ?? 'Self',
      avatar: (r['avatar'] as int?) ?? 0,
      colorIndex: (r['color'] as int?) ?? 0,
      meals: MealTimes.fromJson(
          jsonDecode((r['meals'] as String?) ?? '{}') as Map<String, dynamic>),
      ringtone: (x['ringtone'] as String?) ?? '',
      ringtoneTitle: (x['ringtoneTitle'] as String?) ?? '',
      birthDate: parseDateKey(x['birthDate'] as String?),
      bloodGroup: (x['bloodGroup'] as String?) ?? '',
      allergies: (x['allergies'] as String?) ?? '',
      conditions: (x['conditions'] as String?) ?? '',
      emergencyContacts: (x['emergencyContacts'] as String?) ?? '',
      doctorPhone: (x['doctorPhone'] as String?) ?? '',
      emergencyOnLock: x['emergencyOnLock'] == true,
    );
  }
}

// ---------------------------------------------------------------------------
// Reports and appointments
// ---------------------------------------------------------------------------

const reportTypes = [
  'Prescription',
  'Lab report',
  'Scan',
  'Discharge summary',
  'Bill',
  'Other',
];

class Report {
  int? id;
  int profileId;
  String title;
  String type;
  DateTime date;
  String doctor;
  String notes;
  List<String> files; // absolute paths inside app storage
  String fileType; // image | pdf

  Report({
    this.id,
    required this.profileId,
    this.title = '',
    this.type = 'Lab report',
    DateTime? date,
    this.doctor = '',
    this.notes = '',
    List<String>? files,
    this.fileType = 'image',
  })  : date = date ?? dateOnly(DateTime.now()),
        files = files ?? [];

  Map<String, Object?> toRow() => {
        'id': id,
        'profileId': profileId,
        'data': jsonEncode({
          'title': title,
          'type': type,
          'date': dateKey(date),
          'doctor': doctor,
          'notes': notes,
          'files': files,
          'fileType': fileType,
        }),
      };

  factory Report.fromRow(Map<String, Object?> r) {
    final j = jsonDecode((r['data'] as String?) ?? '{}') as Map<String, dynamic>;
    return Report(
      id: r['id'] as int?,
      profileId: (r['profileId'] as int?) ?? 0,
      title: (j['title'] as String?) ?? '',
      type: (j['type'] as String?) ?? 'Other',
      date: parseDateKey(j['date'] as String?) ?? dateOnly(DateTime.now()),
      doctor: (j['doctor'] as String?) ?? '',
      notes: (j['notes'] as String?) ?? '',
      files: ((j['files'] as List?) ?? []).map((e) => e.toString()).toList(),
      fileType: (j['fileType'] as String?) ?? 'image',
    );
  }
}

class Appointment {
  int? id;
  int profileId;
  String doctor;
  String speciality;
  String place;
  DateTime at;
  String phone;
  String notes;
  bool remindDayBefore;
  bool remindTwoHours;

  Appointment({
    this.id,
    required this.profileId,
    this.doctor = '',
    this.speciality = '',
    this.place = '',
    DateTime? at,
    this.phone = '',
    this.notes = '',
    this.remindDayBefore = true,
    this.remindTwoHours = true,
  }) : at = at ??
            DateTime.now().add(const Duration(days: 1)).copyWith(
                hour: 10, minute: 0, second: 0, millisecond: 0, microsecond: 0);

  Map<String, Object?> toRow() => {
        'id': id,
        'profileId': profileId,
        'data': jsonEncode({
          'doctor': doctor,
          'speciality': speciality,
          'place': place,
          'at': at.millisecondsSinceEpoch,
          'phone': phone,
          'notes': notes,
          'remindDayBefore': remindDayBefore,
          'remindTwoHours': remindTwoHours,
        }),
      };

  factory Appointment.fromRow(Map<String, Object?> r) {
    final j = jsonDecode((r['data'] as String?) ?? '{}') as Map<String, dynamic>;
    return Appointment(
      id: r['id'] as int?,
      profileId: (r['profileId'] as int?) ?? 0,
      doctor: (j['doctor'] as String?) ?? '',
      speciality: (j['speciality'] as String?) ?? '',
      place: (j['place'] as String?) ?? '',
      at: DateTime.fromMillisecondsSinceEpoch((j['at'] as num?)?.toInt() ?? 0),
      phone: (j['phone'] as String?) ?? '',
      notes: (j['notes'] as String?) ?? '',
      remindDayBefore: j['remindDayBefore'] != false,
      remindTwoHours: j['remindTwoHours'] != false,
    );
  }
}

// ---------------------------------------------------------------------------
// Medicine and schedule
// ---------------------------------------------------------------------------

class DoseTime {
  bool useMeal;
  int minutes; // exact time, minutes from midnight
  Meal meal;
  FoodTiming food;
  int offset; // minutes before/after food

  DoseTime({
    this.useMeal = false,
    this.minutes = 8 * 60,
    this.meal = Meal.breakfast,
    this.food = FoodTiming.any,
    this.offset = 30,
  });

  DoseTime copy() => DoseTime(
      useMeal: useMeal, minutes: minutes, meal: meal, food: food, offset: offset);

  /// Clock time for this dose for a profile, in minutes from midnight.
  int resolve(MealTimes meals) {
    if (!useMeal) return minutes;
    final base = meals.of(meal);
    int t;
    switch (food) {
      case FoodTiming.before:
      case FoodTiming.emptyStomach:
        t = base - offset;
        break;
      case FoodTiming.after:
        t = base + offset;
        break;
      default:
        t = base;
    }
    if (t < 0) t = 0;
    if (t > 1439) t = 1439;
    return t;
  }

  String describe() {
    if (!useMeal) return food.label;
    final meal = this.meal.label.toLowerCase();
    String out;
    if (food == FoodTiming.before || food == FoodTiming.emptyStomach) {
      out = tf('{n} min before {meal}', {'n': offset, 'meal': meal});
    } else if (food == FoodTiming.after) {
      out = tf('{n} min after {meal}', {'n': offset, 'meal': meal});
    } else if (food == FoodTiming.withFood) {
      out = tf('With {meal}', {'meal': meal});
    } else {
      out = tf('At {meal}', {'meal': meal});
    }
    if (food == FoodTiming.emptyStomach) out += ' (${t('empty stomach')})';
    return out;
  }

  Map<String, dynamic> toJson() => {
        'useMeal': useMeal,
        'minutes': minutes,
        'meal': meal.name,
        'food': food.name,
        'offset': offset,
      };

  factory DoseTime.fromJson(Map<String, dynamic> j) => DoseTime(
        useMeal: j['useMeal'] == true,
        minutes: (j['minutes'] as num?)?.toInt() ?? 480,
        meal: Meal.values.byName((j['meal'] as String?) ?? 'breakfast'),
        food: FoodTiming.values.byName((j['food'] as String?) ?? 'any'),
        offset: (j['offset'] as num?)?.toInt() ?? 30,
      );
}

class Schedule {
  Frequency frequency;
  List<DoseTime> times;
  List<int> weekdays; // 1 = Monday ... 7 = Sunday
  int intervalDays;
  int intervalHours;
  int windowEnd; // minutes from midnight, last allowed dose for every-X-hours
  int maxPerDay; // as needed
  int minGapHours; // as needed
  FoodTiming prnFood;

  Schedule({
    this.frequency = Frequency.onceDaily,
    List<DoseTime>? times,
    List<int>? weekdays,
    this.intervalDays = 2,
    this.intervalHours = 6,
    this.windowEnd = 22 * 60,
    this.maxPerDay = 3,
    this.minGapHours = 6,
    this.prnFood = FoodTiming.any,
  })  : times = times ?? [DoseTime()],
        weekdays = weekdays ?? [1];

  Schedule copy() => Schedule(
        frequency: frequency,
        times: times.map((t) => t.copy()).toList(),
        weekdays: List.of(weekdays),
        intervalDays: intervalDays,
        intervalHours: intervalHours,
        windowEnd: windowEnd,
        maxPerDay: maxPerDay,
        minGapHours: minGapHours,
        prnFood: prnFood,
      );

  String summary() {
    switch (frequency) {
      case Frequency.onceDaily:
        return t('Once daily');
      case Frequency.multipleDaily:
        return tf('{n} times a day', {'n': times.length});
      case Frequency.specificDays:
        final days = (List.of(weekdays)..sort())
            .map((d) => t(weekdayShort[d - 1]))
            .join(', ');
        return days;
      case Frequency.everyXHours:
        return tf('Every {n} hours', {'n': intervalHours});
      case Frequency.everyXDays:
        return tf('Every {n} days', {'n': intervalDays});
      case Frequency.weekly:
        return tf('Every {day}', {'day': t(weekdayShort[(weekdays.isEmpty ? 1 : weekdays.first) - 1])});
      case Frequency.asNeeded:
        return tf('As needed · max {n} a day', {'n': maxPerDay});
    }
  }

  Map<String, dynamic> toJson() => {
        'frequency': frequency.name,
        'times': times.map((t) => t.toJson()).toList(),
        'weekdays': weekdays,
        'intervalDays': intervalDays,
        'intervalHours': intervalHours,
        'windowEnd': windowEnd,
        'maxPerDay': maxPerDay,
        'minGapHours': minGapHours,
        'prnFood': prnFood.name,
      };

  factory Schedule.fromJson(Map<String, dynamic> j) => Schedule(
        frequency: Frequency.values.byName((j['frequency'] as String?) ?? 'onceDaily'),
        times: ((j['times'] as List?) ?? [])
            .map((e) => DoseTime.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList(),
        weekdays: ((j['weekdays'] as List?) ?? [1]).map((e) => (e as num).toInt()).toList(),
        intervalDays: (j['intervalDays'] as num?)?.toInt() ?? 2,
        intervalHours: (j['intervalHours'] as num?)?.toInt() ?? 6,
        windowEnd: (j['windowEnd'] as num?)?.toInt() ?? 1320,
        maxPerDay: (j['maxPerDay'] as num?)?.toInt() ?? 3,
        minGapHours: (j['minGapHours'] as num?)?.toInt() ?? 6,
        prnFood: FoodTiming.values.byName((j['prnFood'] as String?) ?? 'any'),
      );
}

class Medicine {
  int? id;
  int profileId;
  String name;
  String purpose;
  bool critical;
  MedForm form;
  double doseAmount;
  String strengthValue;
  String strengthUnit;
  Schedule schedule;
  DateTime startDate;
  DateTime? endDate;
  double? stock;
  int refillDays;
  int? pillColor; // ARGB
  String? pillShape;
  DateTime? expiry;
  String instructions;
  String doctor;
  bool paused;
  DateTime? pauseFrom;
  DateTime? pauseTo;

  Medicine({
    this.id,
    required this.profileId,
    this.name = '',
    this.purpose = '',
    this.critical = false,
    this.form = MedForm.tablet,
    this.doseAmount = 1,
    this.strengthValue = '',
    this.strengthUnit = 'mg',
    Schedule? schedule,
    DateTime? startDate,
    this.endDate,
    this.stock,
    this.refillDays = 5,
    this.pillColor,
    this.pillShape,
    this.expiry,
    this.instructions = '',
    this.doctor = '',
    this.paused = false,
    this.pauseFrom,
    this.pauseTo,
  })  : schedule = schedule ?? Schedule(),
        startDate = startDate ?? dateOnly(DateTime.now());

  String get strength =>
      strengthValue.trim().isEmpty ? '' : '${strengthValue.trim()} $strengthUnit';

  String get displayName => strength.isEmpty ? name : '$name $strength';

  String get doseText => '${formatAmount(doseAmount)} ${form.unit(doseAmount)}';

  bool isCompleted(DateTime today) =>
      endDate != null && dateOnly(today).isAfter(endDate!);

  bool isPausedOn(DateTime day) {
    if (!paused) return false;
    final d = dateOnly(day);
    if (pauseFrom != null && d.isBefore(pauseFrom!)) return false;
    if (pauseTo != null && d.isAfter(pauseTo!)) return false;
    return true;
  }

  /// Number of doses per day, used for "days left".
  double dosesPerDay() {
    switch (schedule.frequency) {
      case Frequency.onceDaily:
        return 1;
      case Frequency.multipleDaily:
        return schedule.times.length.toDouble();
      case Frequency.specificDays:
        return schedule.times.length * schedule.weekdays.length / 7;
      case Frequency.everyXHours:
        final first = schedule.times.isEmpty ? 0 : schedule.times.first.minutes;
        final span = schedule.windowEnd - first;
        if (span < 0) return 1;
        return (span ~/ (schedule.intervalHours * 60) + 1).toDouble();
      case Frequency.everyXDays:
        return schedule.times.length / schedule.intervalDays;
      case Frequency.weekly:
        return schedule.times.length / 7;
      case Frequency.asNeeded:
        return 1;
    }
  }

  int? daysLeft() {
    if (stock == null) return null;
    final perDay = dosesPerDay() * doseAmount;
    if (perDay <= 0) return null;
    return (stock! / perDay).floor();
  }

  Medicine copy() => Medicine.fromRow(toRow());

  Map<String, Object?> toRow() => {
        'id': id,
        'profileId': profileId,
        'data': jsonEncode({
          'name': name,
          'purpose': purpose,
          'critical': critical,
          'form': form.name,
          'doseAmount': doseAmount,
          'strengthValue': strengthValue,
          'strengthUnit': strengthUnit,
          'schedule': schedule.toJson(),
          'startDate': dateKey(startDate),
          'endDate': endDate == null ? null : dateKey(endDate!),
          'stock': stock,
          'refillDays': refillDays,
          'pillColor': pillColor,
          'pillShape': pillShape,
          'expiry': expiry == null ? null : dateKey(expiry!),
          'instructions': instructions,
          'doctor': doctor,
          'paused': paused,
          'pauseFrom': pauseFrom == null ? null : dateKey(pauseFrom!),
          'pauseTo': pauseTo == null ? null : dateKey(pauseTo!),
        }),
      };

  factory Medicine.fromRow(Map<String, Object?> r) {
    final j = jsonDecode((r['data'] as String?) ?? '{}') as Map<String, dynamic>;
    return Medicine(
      id: r['id'] as int?,
      profileId: (r['profileId'] as int?) ?? 0,
      name: (j['name'] as String?) ?? '',
      purpose: (j['purpose'] as String?) ?? '',
      critical: j['critical'] == true,
      form: MedForm.values.byName((j['form'] as String?) ?? 'tablet'),
      doseAmount: (j['doseAmount'] as num?)?.toDouble() ?? 1,
      strengthValue: (j['strengthValue'] as String?) ?? '',
      strengthUnit: (j['strengthUnit'] as String?) ?? 'mg',
      schedule: Schedule.fromJson(
          Map<String, dynamic>.from((j['schedule'] as Map?) ?? const {})),
      startDate: parseDateKey(j['startDate'] as String?) ?? dateOnly(DateTime.now()),
      endDate: parseDateKey(j['endDate'] as String?),
      stock: (j['stock'] as num?)?.toDouble(),
      refillDays: (j['refillDays'] as num?)?.toInt() ?? 5,
      pillColor: (j['pillColor'] as num?)?.toInt(),
      pillShape: j['pillShape'] as String?,
      expiry: parseDateKey(j['expiry'] as String?),
      instructions: (j['instructions'] as String?) ?? '',
      doctor: (j['doctor'] as String?) ?? '',
      paused: j['paused'] == true,
      pauseFrom: parseDateKey(j['pauseFrom'] as String?),
      pauseTo: parseDateKey(j['pauseTo'] as String?),
    );
  }
}

// ---------------------------------------------------------------------------
// Dose log
// ---------------------------------------------------------------------------

enum DoseStatus { taken, skipped, missed }

class DoseLog {
  final String key;
  final int medicineId;
  final int profileId;
  final DateTime scheduledAt;
  DoseStatus status;
  DateTime actionAt;
  double amount;
  String reason;

  DoseLog({
    required this.key,
    required this.medicineId,
    required this.profileId,
    required this.scheduledAt,
    required this.status,
    required this.actionAt,
    required this.amount,
    this.reason = '',
  });

  Map<String, Object?> toRow() => {
        'key': key,
        'medicineId': medicineId,
        'profileId': profileId,
        'scheduledAt': scheduledAt.millisecondsSinceEpoch,
        'status': status.name,
        'actionAt': actionAt.millisecondsSinceEpoch,
        'amount': amount,
        'reason': reason,
      };

  factory DoseLog.fromRow(Map<String, Object?> r) => DoseLog(
        key: r['key'] as String,
        medicineId: (r['medicineId'] as int?) ?? 0,
        profileId: (r['profileId'] as int?) ?? 0,
        scheduledAt:
            DateTime.fromMillisecondsSinceEpoch((r['scheduledAt'] as int?) ?? 0),
        status: DoseStatus.values.byName((r['status'] as String?) ?? 'taken'),
        actionAt: DateTime.fromMillisecondsSinceEpoch((r['actionAt'] as int?) ?? 0),
        amount: (r['amount'] as num?)?.toDouble() ?? 0,
        reason: (r['reason'] as String?) ?? '',
      );
}
