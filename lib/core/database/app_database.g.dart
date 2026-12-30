// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_database.dart';

// ignore_for_file: type=lint
class $DailyEntriesTable extends DailyEntries
    with TableInfo<$DailyEntriesTable, DailyEntry> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $DailyEntriesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
      'id', aliasedName, false,
      hasAutoIncrement: true,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('PRIMARY KEY AUTOINCREMENT'));
  static const VerificationMeta _dateKeyMeta =
      const VerificationMeta('dateKey');
  @override
  late final GeneratedColumn<String> dateKey = GeneratedColumn<String>(
      'date_key', aliasedName, false,
      additionalChecks:
          GeneratedColumn.checkTextLength(minTextLength: 10, maxTextLength: 10),
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      defaultConstraints: GeneratedColumn.constraintIsAlways('UNIQUE'));
  static const VerificationMeta _weightKgMeta =
      const VerificationMeta('weightKg');
  @override
  late final GeneratedColumn<double> weightKg = GeneratedColumn<double>(
      'weight_kg', aliasedName, true,
      type: DriftSqlType.double, requiredDuringInsert: false);
  static const VerificationMeta _heightCmMeta =
      const VerificationMeta('heightCm');
  @override
  late final GeneratedColumn<double> heightCm = GeneratedColumn<double>(
      'height_cm', aliasedName, true,
      type: DriftSqlType.double, requiredDuringInsert: false);
  static const VerificationMeta _sleepMinutesMeta =
      const VerificationMeta('sleepMinutes');
  @override
  late final GeneratedColumn<int> sleepMinutes = GeneratedColumn<int>(
      'sleep_minutes', aliasedName, true,
      type: DriftSqlType.int, requiredDuringInsert: false);
  static const VerificationMeta _sleepQualityMeta =
      const VerificationMeta('sleepQuality');
  @override
  late final GeneratedColumn<int> sleepQuality = GeneratedColumn<int>(
      'sleep_quality', aliasedName, true,
      type: DriftSqlType.int, requiredDuringInsert: false);
  static const VerificationMeta _hydrationMlMeta =
      const VerificationMeta('hydrationMl');
  @override
  late final GeneratedColumn<int> hydrationMl = GeneratedColumn<int>(
      'hydration_ml', aliasedName, true,
      type: DriftSqlType.int, requiredDuringInsert: false);
  static const VerificationMeta _stepsMeta = const VerificationMeta('steps');
  @override
  late final GeneratedColumn<int> steps = GeneratedColumn<int>(
      'steps', aliasedName, true,
      type: DriftSqlType.int, requiredDuringInsert: false);
  static const VerificationMeta _screenTimeMinutesMeta =
      const VerificationMeta('screenTimeMinutes');
  @override
  late final GeneratedColumn<int> screenTimeMinutes = GeneratedColumn<int>(
      'screen_time_minutes', aliasedName, true,
      type: DriftSqlType.int, requiredDuringInsert: false);
  static const VerificationMeta _pulseBpmMeta =
      const VerificationMeta('pulseBpm');
  @override
  late final GeneratedColumn<int> pulseBpm = GeneratedColumn<int>(
      'pulse_bpm', aliasedName, true,
      type: DriftSqlType.int, requiredDuringInsert: false);
  static const VerificationMeta _moodScoreMeta =
      const VerificationMeta('moodScore');
  @override
  late final GeneratedColumn<int> moodScore = GeneratedColumn<int>(
      'mood_score', aliasedName, true,
      type: DriftSqlType.int, requiredDuringInsert: false);
  static const VerificationMeta _notesMeta = const VerificationMeta('notes');
  @override
  late final GeneratedColumn<String> notes = GeneratedColumn<String>(
      'notes', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _dayTagsCsvMeta =
      const VerificationMeta('dayTagsCsv');
  @override
  late final GeneratedColumn<String> dayTagsCsv = GeneratedColumn<String>(
      'day_tags_csv', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _createdAtMeta =
      const VerificationMeta('createdAt');
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
      'created_at', aliasedName, false,
      type: DriftSqlType.dateTime,
      requiredDuringInsert: false,
      defaultValue: currentDateAndTime);
  static const VerificationMeta _updatedAtMeta =
      const VerificationMeta('updatedAt');
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
      'updated_at', aliasedName, false,
      type: DriftSqlType.dateTime,
      requiredDuringInsert: false,
      defaultValue: currentDateAndTime);
  @override
  List<GeneratedColumn> get $columns => [
        id,
        dateKey,
        weightKg,
        heightCm,
        sleepMinutes,
        sleepQuality,
        hydrationMl,
        steps,
        screenTimeMinutes,
        pulseBpm,
        moodScore,
        notes,
        dayTagsCsv,
        createdAt,
        updatedAt
      ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'daily_entries';
  @override
  VerificationContext validateIntegrity(Insertable<DailyEntry> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('date_key')) {
      context.handle(_dateKeyMeta,
          dateKey.isAcceptableOrUnknown(data['date_key']!, _dateKeyMeta));
    } else if (isInserting) {
      context.missing(_dateKeyMeta);
    }
    if (data.containsKey('weight_kg')) {
      context.handle(_weightKgMeta,
          weightKg.isAcceptableOrUnknown(data['weight_kg']!, _weightKgMeta));
    }
    if (data.containsKey('height_cm')) {
      context.handle(_heightCmMeta,
          heightCm.isAcceptableOrUnknown(data['height_cm']!, _heightCmMeta));
    }
    if (data.containsKey('sleep_minutes')) {
      context.handle(
          _sleepMinutesMeta,
          sleepMinutes.isAcceptableOrUnknown(
              data['sleep_minutes']!, _sleepMinutesMeta));
    }
    if (data.containsKey('sleep_quality')) {
      context.handle(
          _sleepQualityMeta,
          sleepQuality.isAcceptableOrUnknown(
              data['sleep_quality']!, _sleepQualityMeta));
    }
    if (data.containsKey('hydration_ml')) {
      context.handle(
          _hydrationMlMeta,
          hydrationMl.isAcceptableOrUnknown(
              data['hydration_ml']!, _hydrationMlMeta));
    }
    if (data.containsKey('steps')) {
      context.handle(
          _stepsMeta, steps.isAcceptableOrUnknown(data['steps']!, _stepsMeta));
    }
    if (data.containsKey('screen_time_minutes')) {
      context.handle(
          _screenTimeMinutesMeta,
          screenTimeMinutes.isAcceptableOrUnknown(
              data['screen_time_minutes']!, _screenTimeMinutesMeta));
    }
    if (data.containsKey('pulse_bpm')) {
      context.handle(_pulseBpmMeta,
          pulseBpm.isAcceptableOrUnknown(data['pulse_bpm']!, _pulseBpmMeta));
    }
    if (data.containsKey('mood_score')) {
      context.handle(_moodScoreMeta,
          moodScore.isAcceptableOrUnknown(data['mood_score']!, _moodScoreMeta));
    }
    if (data.containsKey('notes')) {
      context.handle(
          _notesMeta, notes.isAcceptableOrUnknown(data['notes']!, _notesMeta));
    }
    if (data.containsKey('day_tags_csv')) {
      context.handle(
          _dayTagsCsvMeta,
          dayTagsCsv.isAcceptableOrUnknown(
              data['day_tags_csv']!, _dayTagsCsvMeta));
    }
    if (data.containsKey('created_at')) {
      context.handle(_createdAtMeta,
          createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta));
    }
    if (data.containsKey('updated_at')) {
      context.handle(_updatedAtMeta,
          updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  DailyEntry map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return DailyEntry(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}id'])!,
      dateKey: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}date_key'])!,
      weightKg: attachedDatabase.typeMapping
          .read(DriftSqlType.double, data['${effectivePrefix}weight_kg']),
      heightCm: attachedDatabase.typeMapping
          .read(DriftSqlType.double, data['${effectivePrefix}height_cm']),
      sleepMinutes: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}sleep_minutes']),
      sleepQuality: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}sleep_quality']),
      hydrationMl: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}hydration_ml']),
      steps: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}steps']),
      screenTimeMinutes: attachedDatabase.typeMapping.read(
          DriftSqlType.int, data['${effectivePrefix}screen_time_minutes']),
      pulseBpm: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}pulse_bpm']),
      moodScore: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}mood_score']),
      notes: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}notes']),
      dayTagsCsv: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}day_tags_csv']),
      createdAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}created_at'])!,
      updatedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}updated_at'])!,
    );
  }

  @override
  $DailyEntriesTable createAlias(String alias) {
    return $DailyEntriesTable(attachedDatabase, alias);
  }
}

class DailyEntry extends DataClass implements Insertable<DailyEntry> {
  final int id;
  final String dateKey;
  final double? weightKg;
  final double? heightCm;
  final int? sleepMinutes;
  final int? sleepQuality;
  final int? hydrationMl;
  final int? steps;
  final int? screenTimeMinutes;
  final int? pulseBpm;
  final int? moodScore;
  final String? notes;
  final String? dayTagsCsv;
  final DateTime createdAt;
  final DateTime updatedAt;
  const DailyEntry(
      {required this.id,
      required this.dateKey,
      this.weightKg,
      this.heightCm,
      this.sleepMinutes,
      this.sleepQuality,
      this.hydrationMl,
      this.steps,
      this.screenTimeMinutes,
      this.pulseBpm,
      this.moodScore,
      this.notes,
      this.dayTagsCsv,
      required this.createdAt,
      required this.updatedAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['date_key'] = Variable<String>(dateKey);
    if (!nullToAbsent || weightKg != null) {
      map['weight_kg'] = Variable<double>(weightKg);
    }
    if (!nullToAbsent || heightCm != null) {
      map['height_cm'] = Variable<double>(heightCm);
    }
    if (!nullToAbsent || sleepMinutes != null) {
      map['sleep_minutes'] = Variable<int>(sleepMinutes);
    }
    if (!nullToAbsent || sleepQuality != null) {
      map['sleep_quality'] = Variable<int>(sleepQuality);
    }
    if (!nullToAbsent || hydrationMl != null) {
      map['hydration_ml'] = Variable<int>(hydrationMl);
    }
    if (!nullToAbsent || steps != null) {
      map['steps'] = Variable<int>(steps);
    }
    if (!nullToAbsent || screenTimeMinutes != null) {
      map['screen_time_minutes'] = Variable<int>(screenTimeMinutes);
    }
    if (!nullToAbsent || pulseBpm != null) {
      map['pulse_bpm'] = Variable<int>(pulseBpm);
    }
    if (!nullToAbsent || moodScore != null) {
      map['mood_score'] = Variable<int>(moodScore);
    }
    if (!nullToAbsent || notes != null) {
      map['notes'] = Variable<String>(notes);
    }
    if (!nullToAbsent || dayTagsCsv != null) {
      map['day_tags_csv'] = Variable<String>(dayTagsCsv);
    }
    map['created_at'] = Variable<DateTime>(createdAt);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  DailyEntriesCompanion toCompanion(bool nullToAbsent) {
    return DailyEntriesCompanion(
      id: Value(id),
      dateKey: Value(dateKey),
      weightKg: weightKg == null && nullToAbsent
          ? const Value.absent()
          : Value(weightKg),
      heightCm: heightCm == null && nullToAbsent
          ? const Value.absent()
          : Value(heightCm),
      sleepMinutes: sleepMinutes == null && nullToAbsent
          ? const Value.absent()
          : Value(sleepMinutes),
      sleepQuality: sleepQuality == null && nullToAbsent
          ? const Value.absent()
          : Value(sleepQuality),
      hydrationMl: hydrationMl == null && nullToAbsent
          ? const Value.absent()
          : Value(hydrationMl),
      steps:
          steps == null && nullToAbsent ? const Value.absent() : Value(steps),
      screenTimeMinutes: screenTimeMinutes == null && nullToAbsent
          ? const Value.absent()
          : Value(screenTimeMinutes),
      pulseBpm: pulseBpm == null && nullToAbsent
          ? const Value.absent()
          : Value(pulseBpm),
      moodScore: moodScore == null && nullToAbsent
          ? const Value.absent()
          : Value(moodScore),
      notes:
          notes == null && nullToAbsent ? const Value.absent() : Value(notes),
      dayTagsCsv: dayTagsCsv == null && nullToAbsent
          ? const Value.absent()
          : Value(dayTagsCsv),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
    );
  }

  factory DailyEntry.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return DailyEntry(
      id: serializer.fromJson<int>(json['id']),
      dateKey: serializer.fromJson<String>(json['dateKey']),
      weightKg: serializer.fromJson<double?>(json['weightKg']),
      heightCm: serializer.fromJson<double?>(json['heightCm']),
      sleepMinutes: serializer.fromJson<int?>(json['sleepMinutes']),
      sleepQuality: serializer.fromJson<int?>(json['sleepQuality']),
      hydrationMl: serializer.fromJson<int?>(json['hydrationMl']),
      steps: serializer.fromJson<int?>(json['steps']),
      screenTimeMinutes: serializer.fromJson<int?>(json['screenTimeMinutes']),
      pulseBpm: serializer.fromJson<int?>(json['pulseBpm']),
      moodScore: serializer.fromJson<int?>(json['moodScore']),
      notes: serializer.fromJson<String?>(json['notes']),
      dayTagsCsv: serializer.fromJson<String?>(json['dayTagsCsv']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'dateKey': serializer.toJson<String>(dateKey),
      'weightKg': serializer.toJson<double?>(weightKg),
      'heightCm': serializer.toJson<double?>(heightCm),
      'sleepMinutes': serializer.toJson<int?>(sleepMinutes),
      'sleepQuality': serializer.toJson<int?>(sleepQuality),
      'hydrationMl': serializer.toJson<int?>(hydrationMl),
      'steps': serializer.toJson<int?>(steps),
      'screenTimeMinutes': serializer.toJson<int?>(screenTimeMinutes),
      'pulseBpm': serializer.toJson<int?>(pulseBpm),
      'moodScore': serializer.toJson<int?>(moodScore),
      'notes': serializer.toJson<String?>(notes),
      'dayTagsCsv': serializer.toJson<String?>(dayTagsCsv),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  DailyEntry copyWith(
          {int? id,
          String? dateKey,
          Value<double?> weightKg = const Value.absent(),
          Value<double?> heightCm = const Value.absent(),
          Value<int?> sleepMinutes = const Value.absent(),
          Value<int?> sleepQuality = const Value.absent(),
          Value<int?> hydrationMl = const Value.absent(),
          Value<int?> steps = const Value.absent(),
          Value<int?> screenTimeMinutes = const Value.absent(),
          Value<int?> pulseBpm = const Value.absent(),
          Value<int?> moodScore = const Value.absent(),
          Value<String?> notes = const Value.absent(),
          Value<String?> dayTagsCsv = const Value.absent(),
          DateTime? createdAt,
          DateTime? updatedAt}) =>
      DailyEntry(
        id: id ?? this.id,
        dateKey: dateKey ?? this.dateKey,
        weightKg: weightKg.present ? weightKg.value : this.weightKg,
        heightCm: heightCm.present ? heightCm.value : this.heightCm,
        sleepMinutes:
            sleepMinutes.present ? sleepMinutes.value : this.sleepMinutes,
        sleepQuality:
            sleepQuality.present ? sleepQuality.value : this.sleepQuality,
        hydrationMl: hydrationMl.present ? hydrationMl.value : this.hydrationMl,
        steps: steps.present ? steps.value : this.steps,
        screenTimeMinutes: screenTimeMinutes.present
            ? screenTimeMinutes.value
            : this.screenTimeMinutes,
        pulseBpm: pulseBpm.present ? pulseBpm.value : this.pulseBpm,
        moodScore: moodScore.present ? moodScore.value : this.moodScore,
        notes: notes.present ? notes.value : this.notes,
        dayTagsCsv: dayTagsCsv.present ? dayTagsCsv.value : this.dayTagsCsv,
        createdAt: createdAt ?? this.createdAt,
        updatedAt: updatedAt ?? this.updatedAt,
      );
  DailyEntry copyWithCompanion(DailyEntriesCompanion data) {
    return DailyEntry(
      id: data.id.present ? data.id.value : this.id,
      dateKey: data.dateKey.present ? data.dateKey.value : this.dateKey,
      weightKg: data.weightKg.present ? data.weightKg.value : this.weightKg,
      heightCm: data.heightCm.present ? data.heightCm.value : this.heightCm,
      sleepMinutes: data.sleepMinutes.present
          ? data.sleepMinutes.value
          : this.sleepMinutes,
      sleepQuality: data.sleepQuality.present
          ? data.sleepQuality.value
          : this.sleepQuality,
      hydrationMl:
          data.hydrationMl.present ? data.hydrationMl.value : this.hydrationMl,
      steps: data.steps.present ? data.steps.value : this.steps,
      screenTimeMinutes: data.screenTimeMinutes.present
          ? data.screenTimeMinutes.value
          : this.screenTimeMinutes,
      pulseBpm: data.pulseBpm.present ? data.pulseBpm.value : this.pulseBpm,
      moodScore: data.moodScore.present ? data.moodScore.value : this.moodScore,
      notes: data.notes.present ? data.notes.value : this.notes,
      dayTagsCsv:
          data.dayTagsCsv.present ? data.dayTagsCsv.value : this.dayTagsCsv,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('DailyEntry(')
          ..write('id: $id, ')
          ..write('dateKey: $dateKey, ')
          ..write('weightKg: $weightKg, ')
          ..write('heightCm: $heightCm, ')
          ..write('sleepMinutes: $sleepMinutes, ')
          ..write('sleepQuality: $sleepQuality, ')
          ..write('hydrationMl: $hydrationMl, ')
          ..write('steps: $steps, ')
          ..write('screenTimeMinutes: $screenTimeMinutes, ')
          ..write('pulseBpm: $pulseBpm, ')
          ..write('moodScore: $moodScore, ')
          ..write('notes: $notes, ')
          ..write('dayTagsCsv: $dayTagsCsv, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
      id,
      dateKey,
      weightKg,
      heightCm,
      sleepMinutes,
      sleepQuality,
      hydrationMl,
      steps,
      screenTimeMinutes,
      pulseBpm,
      moodScore,
      notes,
      dayTagsCsv,
      createdAt,
      updatedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is DailyEntry &&
          other.id == this.id &&
          other.dateKey == this.dateKey &&
          other.weightKg == this.weightKg &&
          other.heightCm == this.heightCm &&
          other.sleepMinutes == this.sleepMinutes &&
          other.sleepQuality == this.sleepQuality &&
          other.hydrationMl == this.hydrationMl &&
          other.steps == this.steps &&
          other.screenTimeMinutes == this.screenTimeMinutes &&
          other.pulseBpm == this.pulseBpm &&
          other.moodScore == this.moodScore &&
          other.notes == this.notes &&
          other.dayTagsCsv == this.dayTagsCsv &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt);
}

class DailyEntriesCompanion extends UpdateCompanion<DailyEntry> {
  final Value<int> id;
  final Value<String> dateKey;
  final Value<double?> weightKg;
  final Value<double?> heightCm;
  final Value<int?> sleepMinutes;
  final Value<int?> sleepQuality;
  final Value<int?> hydrationMl;
  final Value<int?> steps;
  final Value<int?> screenTimeMinutes;
  final Value<int?> pulseBpm;
  final Value<int?> moodScore;
  final Value<String?> notes;
  final Value<String?> dayTagsCsv;
  final Value<DateTime> createdAt;
  final Value<DateTime> updatedAt;
  const DailyEntriesCompanion({
    this.id = const Value.absent(),
    this.dateKey = const Value.absent(),
    this.weightKg = const Value.absent(),
    this.heightCm = const Value.absent(),
    this.sleepMinutes = const Value.absent(),
    this.sleepQuality = const Value.absent(),
    this.hydrationMl = const Value.absent(),
    this.steps = const Value.absent(),
    this.screenTimeMinutes = const Value.absent(),
    this.pulseBpm = const Value.absent(),
    this.moodScore = const Value.absent(),
    this.notes = const Value.absent(),
    this.dayTagsCsv = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
  });
  DailyEntriesCompanion.insert({
    this.id = const Value.absent(),
    required String dateKey,
    this.weightKg = const Value.absent(),
    this.heightCm = const Value.absent(),
    this.sleepMinutes = const Value.absent(),
    this.sleepQuality = const Value.absent(),
    this.hydrationMl = const Value.absent(),
    this.steps = const Value.absent(),
    this.screenTimeMinutes = const Value.absent(),
    this.pulseBpm = const Value.absent(),
    this.moodScore = const Value.absent(),
    this.notes = const Value.absent(),
    this.dayTagsCsv = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
  }) : dateKey = Value(dateKey);
  static Insertable<DailyEntry> custom({
    Expression<int>? id,
    Expression<String>? dateKey,
    Expression<double>? weightKg,
    Expression<double>? heightCm,
    Expression<int>? sleepMinutes,
    Expression<int>? sleepQuality,
    Expression<int>? hydrationMl,
    Expression<int>? steps,
    Expression<int>? screenTimeMinutes,
    Expression<int>? pulseBpm,
    Expression<int>? moodScore,
    Expression<String>? notes,
    Expression<String>? dayTagsCsv,
    Expression<DateTime>? createdAt,
    Expression<DateTime>? updatedAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (dateKey != null) 'date_key': dateKey,
      if (weightKg != null) 'weight_kg': weightKg,
      if (heightCm != null) 'height_cm': heightCm,
      if (sleepMinutes != null) 'sleep_minutes': sleepMinutes,
      if (sleepQuality != null) 'sleep_quality': sleepQuality,
      if (hydrationMl != null) 'hydration_ml': hydrationMl,
      if (steps != null) 'steps': steps,
      if (screenTimeMinutes != null) 'screen_time_minutes': screenTimeMinutes,
      if (pulseBpm != null) 'pulse_bpm': pulseBpm,
      if (moodScore != null) 'mood_score': moodScore,
      if (notes != null) 'notes': notes,
      if (dayTagsCsv != null) 'day_tags_csv': dayTagsCsv,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
    });
  }

  DailyEntriesCompanion copyWith(
      {Value<int>? id,
      Value<String>? dateKey,
      Value<double?>? weightKg,
      Value<double?>? heightCm,
      Value<int?>? sleepMinutes,
      Value<int?>? sleepQuality,
      Value<int?>? hydrationMl,
      Value<int?>? steps,
      Value<int?>? screenTimeMinutes,
      Value<int?>? pulseBpm,
      Value<int?>? moodScore,
      Value<String?>? notes,
      Value<String?>? dayTagsCsv,
      Value<DateTime>? createdAt,
      Value<DateTime>? updatedAt}) {
    return DailyEntriesCompanion(
      id: id ?? this.id,
      dateKey: dateKey ?? this.dateKey,
      weightKg: weightKg ?? this.weightKg,
      heightCm: heightCm ?? this.heightCm,
      sleepMinutes: sleepMinutes ?? this.sleepMinutes,
      sleepQuality: sleepQuality ?? this.sleepQuality,
      hydrationMl: hydrationMl ?? this.hydrationMl,
      steps: steps ?? this.steps,
      screenTimeMinutes: screenTimeMinutes ?? this.screenTimeMinutes,
      pulseBpm: pulseBpm ?? this.pulseBpm,
      moodScore: moodScore ?? this.moodScore,
      notes: notes ?? this.notes,
      dayTagsCsv: dayTagsCsv ?? this.dayTagsCsv,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (dateKey.present) {
      map['date_key'] = Variable<String>(dateKey.value);
    }
    if (weightKg.present) {
      map['weight_kg'] = Variable<double>(weightKg.value);
    }
    if (heightCm.present) {
      map['height_cm'] = Variable<double>(heightCm.value);
    }
    if (sleepMinutes.present) {
      map['sleep_minutes'] = Variable<int>(sleepMinutes.value);
    }
    if (sleepQuality.present) {
      map['sleep_quality'] = Variable<int>(sleepQuality.value);
    }
    if (hydrationMl.present) {
      map['hydration_ml'] = Variable<int>(hydrationMl.value);
    }
    if (steps.present) {
      map['steps'] = Variable<int>(steps.value);
    }
    if (screenTimeMinutes.present) {
      map['screen_time_minutes'] = Variable<int>(screenTimeMinutes.value);
    }
    if (pulseBpm.present) {
      map['pulse_bpm'] = Variable<int>(pulseBpm.value);
    }
    if (moodScore.present) {
      map['mood_score'] = Variable<int>(moodScore.value);
    }
    if (notes.present) {
      map['notes'] = Variable<String>(notes.value);
    }
    if (dayTagsCsv.present) {
      map['day_tags_csv'] = Variable<String>(dayTagsCsv.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('DailyEntriesCompanion(')
          ..write('id: $id, ')
          ..write('dateKey: $dateKey, ')
          ..write('weightKg: $weightKg, ')
          ..write('heightCm: $heightCm, ')
          ..write('sleepMinutes: $sleepMinutes, ')
          ..write('sleepQuality: $sleepQuality, ')
          ..write('hydrationMl: $hydrationMl, ')
          ..write('steps: $steps, ')
          ..write('screenTimeMinutes: $screenTimeMinutes, ')
          ..write('pulseBpm: $pulseBpm, ')
          ..write('moodScore: $moodScore, ')
          ..write('notes: $notes, ')
          ..write('dayTagsCsv: $dayTagsCsv, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }
}

class $ActivityLogsTable extends ActivityLogs
    with TableInfo<$ActivityLogsTable, ActivityLog> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ActivityLogsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
      'id', aliasedName, false,
      hasAutoIncrement: true,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('PRIMARY KEY AUTOINCREMENT'));
  static const VerificationMeta _entryIdMeta =
      const VerificationMeta('entryId');
  @override
  late final GeneratedColumn<int> entryId = GeneratedColumn<int>(
      'entry_id', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: true,
      defaultConstraints: GeneratedColumn.constraintIsAlways(
          'REFERENCES daily_entries (id) ON DELETE CASCADE'));
  static const VerificationMeta _activityTypeMeta =
      const VerificationMeta('activityType');
  @override
  late final GeneratedColumn<String> activityType = GeneratedColumn<String>(
      'activity_type', aliasedName, false,
      additionalChecks:
          GeneratedColumn.checkTextLength(minTextLength: 1, maxTextLength: 32),
      type: DriftSqlType.string,
      requiredDuringInsert: true);
  static const VerificationMeta _durationMinutesMeta =
      const VerificationMeta('durationMinutes');
  @override
  late final GeneratedColumn<int> durationMinutes = GeneratedColumn<int>(
      'duration_minutes', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  static const VerificationMeta _intensityMeta =
      const VerificationMeta('intensity');
  @override
  late final GeneratedColumn<int> intensity = GeneratedColumn<int>(
      'intensity', aliasedName, true,
      type: DriftSqlType.int, requiredDuringInsert: false);
  static const VerificationMeta _estimatedCaloriesMeta =
      const VerificationMeta('estimatedCalories');
  @override
  late final GeneratedColumn<int> estimatedCalories = GeneratedColumn<int>(
      'estimated_calories', aliasedName, true,
      type: DriftSqlType.int, requiredDuringInsert: false);
  static const VerificationMeta _noteMeta = const VerificationMeta('note');
  @override
  late final GeneratedColumn<String> note = GeneratedColumn<String>(
      'note', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  @override
  List<GeneratedColumn> get $columns => [
        id,
        entryId,
        activityType,
        durationMinutes,
        intensity,
        estimatedCalories,
        note
      ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'activity_logs';
  @override
  VerificationContext validateIntegrity(Insertable<ActivityLog> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('entry_id')) {
      context.handle(_entryIdMeta,
          entryId.isAcceptableOrUnknown(data['entry_id']!, _entryIdMeta));
    } else if (isInserting) {
      context.missing(_entryIdMeta);
    }
    if (data.containsKey('activity_type')) {
      context.handle(
          _activityTypeMeta,
          activityType.isAcceptableOrUnknown(
              data['activity_type']!, _activityTypeMeta));
    } else if (isInserting) {
      context.missing(_activityTypeMeta);
    }
    if (data.containsKey('duration_minutes')) {
      context.handle(
          _durationMinutesMeta,
          durationMinutes.isAcceptableOrUnknown(
              data['duration_minutes']!, _durationMinutesMeta));
    } else if (isInserting) {
      context.missing(_durationMinutesMeta);
    }
    if (data.containsKey('intensity')) {
      context.handle(_intensityMeta,
          intensity.isAcceptableOrUnknown(data['intensity']!, _intensityMeta));
    }
    if (data.containsKey('estimated_calories')) {
      context.handle(
          _estimatedCaloriesMeta,
          estimatedCalories.isAcceptableOrUnknown(
              data['estimated_calories']!, _estimatedCaloriesMeta));
    }
    if (data.containsKey('note')) {
      context.handle(
          _noteMeta, note.isAcceptableOrUnknown(data['note']!, _noteMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  ActivityLog map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ActivityLog(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}id'])!,
      entryId: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}entry_id'])!,
      activityType: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}activity_type'])!,
      durationMinutes: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}duration_minutes'])!,
      intensity: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}intensity']),
      estimatedCalories: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}estimated_calories']),
      note: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}note']),
    );
  }

  @override
  $ActivityLogsTable createAlias(String alias) {
    return $ActivityLogsTable(attachedDatabase, alias);
  }
}

class ActivityLog extends DataClass implements Insertable<ActivityLog> {
  final int id;
  final int entryId;
  final String activityType;
  final int durationMinutes;
  final int? intensity;
  final int? estimatedCalories;
  final String? note;
  const ActivityLog(
      {required this.id,
      required this.entryId,
      required this.activityType,
      required this.durationMinutes,
      this.intensity,
      this.estimatedCalories,
      this.note});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['entry_id'] = Variable<int>(entryId);
    map['activity_type'] = Variable<String>(activityType);
    map['duration_minutes'] = Variable<int>(durationMinutes);
    if (!nullToAbsent || intensity != null) {
      map['intensity'] = Variable<int>(intensity);
    }
    if (!nullToAbsent || estimatedCalories != null) {
      map['estimated_calories'] = Variable<int>(estimatedCalories);
    }
    if (!nullToAbsent || note != null) {
      map['note'] = Variable<String>(note);
    }
    return map;
  }

  ActivityLogsCompanion toCompanion(bool nullToAbsent) {
    return ActivityLogsCompanion(
      id: Value(id),
      entryId: Value(entryId),
      activityType: Value(activityType),
      durationMinutes: Value(durationMinutes),
      intensity: intensity == null && nullToAbsent
          ? const Value.absent()
          : Value(intensity),
      estimatedCalories: estimatedCalories == null && nullToAbsent
          ? const Value.absent()
          : Value(estimatedCalories),
      note: note == null && nullToAbsent ? const Value.absent() : Value(note),
    );
  }

  factory ActivityLog.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ActivityLog(
      id: serializer.fromJson<int>(json['id']),
      entryId: serializer.fromJson<int>(json['entryId']),
      activityType: serializer.fromJson<String>(json['activityType']),
      durationMinutes: serializer.fromJson<int>(json['durationMinutes']),
      intensity: serializer.fromJson<int?>(json['intensity']),
      estimatedCalories: serializer.fromJson<int?>(json['estimatedCalories']),
      note: serializer.fromJson<String?>(json['note']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'entryId': serializer.toJson<int>(entryId),
      'activityType': serializer.toJson<String>(activityType),
      'durationMinutes': serializer.toJson<int>(durationMinutes),
      'intensity': serializer.toJson<int?>(intensity),
      'estimatedCalories': serializer.toJson<int?>(estimatedCalories),
      'note': serializer.toJson<String?>(note),
    };
  }

  ActivityLog copyWith(
          {int? id,
          int? entryId,
          String? activityType,
          int? durationMinutes,
          Value<int?> intensity = const Value.absent(),
          Value<int?> estimatedCalories = const Value.absent(),
          Value<String?> note = const Value.absent()}) =>
      ActivityLog(
        id: id ?? this.id,
        entryId: entryId ?? this.entryId,
        activityType: activityType ?? this.activityType,
        durationMinutes: durationMinutes ?? this.durationMinutes,
        intensity: intensity.present ? intensity.value : this.intensity,
        estimatedCalories: estimatedCalories.present
            ? estimatedCalories.value
            : this.estimatedCalories,
        note: note.present ? note.value : this.note,
      );
  ActivityLog copyWithCompanion(ActivityLogsCompanion data) {
    return ActivityLog(
      id: data.id.present ? data.id.value : this.id,
      entryId: data.entryId.present ? data.entryId.value : this.entryId,
      activityType: data.activityType.present
          ? data.activityType.value
          : this.activityType,
      durationMinutes: data.durationMinutes.present
          ? data.durationMinutes.value
          : this.durationMinutes,
      intensity: data.intensity.present ? data.intensity.value : this.intensity,
      estimatedCalories: data.estimatedCalories.present
          ? data.estimatedCalories.value
          : this.estimatedCalories,
      note: data.note.present ? data.note.value : this.note,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ActivityLog(')
          ..write('id: $id, ')
          ..write('entryId: $entryId, ')
          ..write('activityType: $activityType, ')
          ..write('durationMinutes: $durationMinutes, ')
          ..write('intensity: $intensity, ')
          ..write('estimatedCalories: $estimatedCalories, ')
          ..write('note: $note')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, entryId, activityType, durationMinutes,
      intensity, estimatedCalories, note);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ActivityLog &&
          other.id == this.id &&
          other.entryId == this.entryId &&
          other.activityType == this.activityType &&
          other.durationMinutes == this.durationMinutes &&
          other.intensity == this.intensity &&
          other.estimatedCalories == this.estimatedCalories &&
          other.note == this.note);
}

class ActivityLogsCompanion extends UpdateCompanion<ActivityLog> {
  final Value<int> id;
  final Value<int> entryId;
  final Value<String> activityType;
  final Value<int> durationMinutes;
  final Value<int?> intensity;
  final Value<int?> estimatedCalories;
  final Value<String?> note;
  const ActivityLogsCompanion({
    this.id = const Value.absent(),
    this.entryId = const Value.absent(),
    this.activityType = const Value.absent(),
    this.durationMinutes = const Value.absent(),
    this.intensity = const Value.absent(),
    this.estimatedCalories = const Value.absent(),
    this.note = const Value.absent(),
  });
  ActivityLogsCompanion.insert({
    this.id = const Value.absent(),
    required int entryId,
    required String activityType,
    required int durationMinutes,
    this.intensity = const Value.absent(),
    this.estimatedCalories = const Value.absent(),
    this.note = const Value.absent(),
  })  : entryId = Value(entryId),
        activityType = Value(activityType),
        durationMinutes = Value(durationMinutes);
  static Insertable<ActivityLog> custom({
    Expression<int>? id,
    Expression<int>? entryId,
    Expression<String>? activityType,
    Expression<int>? durationMinutes,
    Expression<int>? intensity,
    Expression<int>? estimatedCalories,
    Expression<String>? note,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (entryId != null) 'entry_id': entryId,
      if (activityType != null) 'activity_type': activityType,
      if (durationMinutes != null) 'duration_minutes': durationMinutes,
      if (intensity != null) 'intensity': intensity,
      if (estimatedCalories != null) 'estimated_calories': estimatedCalories,
      if (note != null) 'note': note,
    });
  }

  ActivityLogsCompanion copyWith(
      {Value<int>? id,
      Value<int>? entryId,
      Value<String>? activityType,
      Value<int>? durationMinutes,
      Value<int?>? intensity,
      Value<int?>? estimatedCalories,
      Value<String?>? note}) {
    return ActivityLogsCompanion(
      id: id ?? this.id,
      entryId: entryId ?? this.entryId,
      activityType: activityType ?? this.activityType,
      durationMinutes: durationMinutes ?? this.durationMinutes,
      intensity: intensity ?? this.intensity,
      estimatedCalories: estimatedCalories ?? this.estimatedCalories,
      note: note ?? this.note,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (entryId.present) {
      map['entry_id'] = Variable<int>(entryId.value);
    }
    if (activityType.present) {
      map['activity_type'] = Variable<String>(activityType.value);
    }
    if (durationMinutes.present) {
      map['duration_minutes'] = Variable<int>(durationMinutes.value);
    }
    if (intensity.present) {
      map['intensity'] = Variable<int>(intensity.value);
    }
    if (estimatedCalories.present) {
      map['estimated_calories'] = Variable<int>(estimatedCalories.value);
    }
    if (note.present) {
      map['note'] = Variable<String>(note.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ActivityLogsCompanion(')
          ..write('id: $id, ')
          ..write('entryId: $entryId, ')
          ..write('activityType: $activityType, ')
          ..write('durationMinutes: $durationMinutes, ')
          ..write('intensity: $intensity, ')
          ..write('estimatedCalories: $estimatedCalories, ')
          ..write('note: $note')
          ..write(')'))
        .toString();
  }
}

class $HabitsTable extends Habits with TableInfo<$HabitsTable, Habit> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $HabitsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
      'id', aliasedName, false,
      hasAutoIncrement: true,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('PRIMARY KEY AUTOINCREMENT'));
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
      'name', aliasedName, false,
      additionalChecks:
          GeneratedColumn.checkTextLength(minTextLength: 1, maxTextLength: 64),
      type: DriftSqlType.string,
      requiredDuringInsert: true);
  static const VerificationMeta _iconKeyMeta =
      const VerificationMeta('iconKey');
  @override
  late final GeneratedColumn<String> iconKey = GeneratedColumn<String>(
      'icon_key', aliasedName, false,
      additionalChecks:
          GeneratedColumn.checkTextLength(minTextLength: 1, maxTextLength: 32),
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant('check'));
  static const VerificationMeta _sortOrderMeta =
      const VerificationMeta('sortOrder');
  @override
  late final GeneratedColumn<int> sortOrder = GeneratedColumn<int>(
      'sort_order', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(0));
  static const VerificationMeta _isArchivedMeta =
      const VerificationMeta('isArchived');
  @override
  late final GeneratedColumn<bool> isArchived = GeneratedColumn<bool>(
      'is_archived', aliasedName, false,
      type: DriftSqlType.bool,
      requiredDuringInsert: false,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('CHECK ("is_archived" IN (0, 1))'),
      defaultValue: const Constant(false));
  static const VerificationMeta _createdAtMeta =
      const VerificationMeta('createdAt');
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
      'created_at', aliasedName, false,
      type: DriftSqlType.dateTime,
      requiredDuringInsert: false,
      defaultValue: currentDateAndTime);
  @override
  List<GeneratedColumn> get $columns =>
      [id, name, iconKey, sortOrder, isArchived, createdAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'habits';
  @override
  VerificationContext validateIntegrity(Insertable<Habit> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('name')) {
      context.handle(
          _nameMeta, name.isAcceptableOrUnknown(data['name']!, _nameMeta));
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('icon_key')) {
      context.handle(_iconKeyMeta,
          iconKey.isAcceptableOrUnknown(data['icon_key']!, _iconKeyMeta));
    }
    if (data.containsKey('sort_order')) {
      context.handle(_sortOrderMeta,
          sortOrder.isAcceptableOrUnknown(data['sort_order']!, _sortOrderMeta));
    }
    if (data.containsKey('is_archived')) {
      context.handle(
          _isArchivedMeta,
          isArchived.isAcceptableOrUnknown(
              data['is_archived']!, _isArchivedMeta));
    }
    if (data.containsKey('created_at')) {
      context.handle(_createdAtMeta,
          createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Habit map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Habit(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}id'])!,
      name: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}name'])!,
      iconKey: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}icon_key'])!,
      sortOrder: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}sort_order'])!,
      isArchived: attachedDatabase.typeMapping
          .read(DriftSqlType.bool, data['${effectivePrefix}is_archived'])!,
      createdAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}created_at'])!,
    );
  }

  @override
  $HabitsTable createAlias(String alias) {
    return $HabitsTable(attachedDatabase, alias);
  }
}

class Habit extends DataClass implements Insertable<Habit> {
  final int id;
  final String name;
  final String iconKey;
  final int sortOrder;
  final bool isArchived;
  final DateTime createdAt;
  const Habit(
      {required this.id,
      required this.name,
      required this.iconKey,
      required this.sortOrder,
      required this.isArchived,
      required this.createdAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['name'] = Variable<String>(name);
    map['icon_key'] = Variable<String>(iconKey);
    map['sort_order'] = Variable<int>(sortOrder);
    map['is_archived'] = Variable<bool>(isArchived);
    map['created_at'] = Variable<DateTime>(createdAt);
    return map;
  }

  HabitsCompanion toCompanion(bool nullToAbsent) {
    return HabitsCompanion(
      id: Value(id),
      name: Value(name),
      iconKey: Value(iconKey),
      sortOrder: Value(sortOrder),
      isArchived: Value(isArchived),
      createdAt: Value(createdAt),
    );
  }

  factory Habit.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Habit(
      id: serializer.fromJson<int>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      iconKey: serializer.fromJson<String>(json['iconKey']),
      sortOrder: serializer.fromJson<int>(json['sortOrder']),
      isArchived: serializer.fromJson<bool>(json['isArchived']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'name': serializer.toJson<String>(name),
      'iconKey': serializer.toJson<String>(iconKey),
      'sortOrder': serializer.toJson<int>(sortOrder),
      'isArchived': serializer.toJson<bool>(isArchived),
      'createdAt': serializer.toJson<DateTime>(createdAt),
    };
  }

  Habit copyWith(
          {int? id,
          String? name,
          String? iconKey,
          int? sortOrder,
          bool? isArchived,
          DateTime? createdAt}) =>
      Habit(
        id: id ?? this.id,
        name: name ?? this.name,
        iconKey: iconKey ?? this.iconKey,
        sortOrder: sortOrder ?? this.sortOrder,
        isArchived: isArchived ?? this.isArchived,
        createdAt: createdAt ?? this.createdAt,
      );
  Habit copyWithCompanion(HabitsCompanion data) {
    return Habit(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      iconKey: data.iconKey.present ? data.iconKey.value : this.iconKey,
      sortOrder: data.sortOrder.present ? data.sortOrder.value : this.sortOrder,
      isArchived:
          data.isArchived.present ? data.isArchived.value : this.isArchived,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Habit(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('iconKey: $iconKey, ')
          ..write('sortOrder: $sortOrder, ')
          ..write('isArchived: $isArchived, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, name, iconKey, sortOrder, isArchived, createdAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Habit &&
          other.id == this.id &&
          other.name == this.name &&
          other.iconKey == this.iconKey &&
          other.sortOrder == this.sortOrder &&
          other.isArchived == this.isArchived &&
          other.createdAt == this.createdAt);
}

class HabitsCompanion extends UpdateCompanion<Habit> {
  final Value<int> id;
  final Value<String> name;
  final Value<String> iconKey;
  final Value<int> sortOrder;
  final Value<bool> isArchived;
  final Value<DateTime> createdAt;
  const HabitsCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.iconKey = const Value.absent(),
    this.sortOrder = const Value.absent(),
    this.isArchived = const Value.absent(),
    this.createdAt = const Value.absent(),
  });
  HabitsCompanion.insert({
    this.id = const Value.absent(),
    required String name,
    this.iconKey = const Value.absent(),
    this.sortOrder = const Value.absent(),
    this.isArchived = const Value.absent(),
    this.createdAt = const Value.absent(),
  }) : name = Value(name);
  static Insertable<Habit> custom({
    Expression<int>? id,
    Expression<String>? name,
    Expression<String>? iconKey,
    Expression<int>? sortOrder,
    Expression<bool>? isArchived,
    Expression<DateTime>? createdAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (iconKey != null) 'icon_key': iconKey,
      if (sortOrder != null) 'sort_order': sortOrder,
      if (isArchived != null) 'is_archived': isArchived,
      if (createdAt != null) 'created_at': createdAt,
    });
  }

  HabitsCompanion copyWith(
      {Value<int>? id,
      Value<String>? name,
      Value<String>? iconKey,
      Value<int>? sortOrder,
      Value<bool>? isArchived,
      Value<DateTime>? createdAt}) {
    return HabitsCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      iconKey: iconKey ?? this.iconKey,
      sortOrder: sortOrder ?? this.sortOrder,
      isArchived: isArchived ?? this.isArchived,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (iconKey.present) {
      map['icon_key'] = Variable<String>(iconKey.value);
    }
    if (sortOrder.present) {
      map['sort_order'] = Variable<int>(sortOrder.value);
    }
    if (isArchived.present) {
      map['is_archived'] = Variable<bool>(isArchived.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('HabitsCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('iconKey: $iconKey, ')
          ..write('sortOrder: $sortOrder, ')
          ..write('isArchived: $isArchived, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }
}

class $HabitLogsTable extends HabitLogs
    with TableInfo<$HabitLogsTable, HabitLog> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $HabitLogsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
      'id', aliasedName, false,
      hasAutoIncrement: true,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('PRIMARY KEY AUTOINCREMENT'));
  static const VerificationMeta _entryIdMeta =
      const VerificationMeta('entryId');
  @override
  late final GeneratedColumn<int> entryId = GeneratedColumn<int>(
      'entry_id', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: true,
      defaultConstraints: GeneratedColumn.constraintIsAlways(
          'REFERENCES daily_entries (id) ON DELETE CASCADE'));
  static const VerificationMeta _habitIdMeta =
      const VerificationMeta('habitId');
  @override
  late final GeneratedColumn<int> habitId = GeneratedColumn<int>(
      'habit_id', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: true,
      defaultConstraints: GeneratedColumn.constraintIsAlways(
          'REFERENCES habits (id) ON DELETE CASCADE'));
  static const VerificationMeta _completedMeta =
      const VerificationMeta('completed');
  @override
  late final GeneratedColumn<bool> completed = GeneratedColumn<bool>(
      'completed', aliasedName, false,
      type: DriftSqlType.bool,
      requiredDuringInsert: false,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('CHECK ("completed" IN (0, 1))'),
      defaultValue: const Constant(true));
  @override
  List<GeneratedColumn> get $columns => [id, entryId, habitId, completed];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'habit_logs';
  @override
  VerificationContext validateIntegrity(Insertable<HabitLog> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('entry_id')) {
      context.handle(_entryIdMeta,
          entryId.isAcceptableOrUnknown(data['entry_id']!, _entryIdMeta));
    } else if (isInserting) {
      context.missing(_entryIdMeta);
    }
    if (data.containsKey('habit_id')) {
      context.handle(_habitIdMeta,
          habitId.isAcceptableOrUnknown(data['habit_id']!, _habitIdMeta));
    } else if (isInserting) {
      context.missing(_habitIdMeta);
    }
    if (data.containsKey('completed')) {
      context.handle(_completedMeta,
          completed.isAcceptableOrUnknown(data['completed']!, _completedMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  List<Set<GeneratedColumn>> get uniqueKeys => [
        {entryId, habitId},
      ];
  @override
  HabitLog map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return HabitLog(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}id'])!,
      entryId: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}entry_id'])!,
      habitId: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}habit_id'])!,
      completed: attachedDatabase.typeMapping
          .read(DriftSqlType.bool, data['${effectivePrefix}completed'])!,
    );
  }

  @override
  $HabitLogsTable createAlias(String alias) {
    return $HabitLogsTable(attachedDatabase, alias);
  }
}

class HabitLog extends DataClass implements Insertable<HabitLog> {
  final int id;
  final int entryId;
  final int habitId;
  final bool completed;
  const HabitLog(
      {required this.id,
      required this.entryId,
      required this.habitId,
      required this.completed});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['entry_id'] = Variable<int>(entryId);
    map['habit_id'] = Variable<int>(habitId);
    map['completed'] = Variable<bool>(completed);
    return map;
  }

  HabitLogsCompanion toCompanion(bool nullToAbsent) {
    return HabitLogsCompanion(
      id: Value(id),
      entryId: Value(entryId),
      habitId: Value(habitId),
      completed: Value(completed),
    );
  }

  factory HabitLog.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return HabitLog(
      id: serializer.fromJson<int>(json['id']),
      entryId: serializer.fromJson<int>(json['entryId']),
      habitId: serializer.fromJson<int>(json['habitId']),
      completed: serializer.fromJson<bool>(json['completed']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'entryId': serializer.toJson<int>(entryId),
      'habitId': serializer.toJson<int>(habitId),
      'completed': serializer.toJson<bool>(completed),
    };
  }

  HabitLog copyWith({int? id, int? entryId, int? habitId, bool? completed}) =>
      HabitLog(
        id: id ?? this.id,
        entryId: entryId ?? this.entryId,
        habitId: habitId ?? this.habitId,
        completed: completed ?? this.completed,
      );
  HabitLog copyWithCompanion(HabitLogsCompanion data) {
    return HabitLog(
      id: data.id.present ? data.id.value : this.id,
      entryId: data.entryId.present ? data.entryId.value : this.entryId,
      habitId: data.habitId.present ? data.habitId.value : this.habitId,
      completed: data.completed.present ? data.completed.value : this.completed,
    );
  }

  @override
  String toString() {
    return (StringBuffer('HabitLog(')
          ..write('id: $id, ')
          ..write('entryId: $entryId, ')
          ..write('habitId: $habitId, ')
          ..write('completed: $completed')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, entryId, habitId, completed);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is HabitLog &&
          other.id == this.id &&
          other.entryId == this.entryId &&
          other.habitId == this.habitId &&
          other.completed == this.completed);
}

class HabitLogsCompanion extends UpdateCompanion<HabitLog> {
  final Value<int> id;
  final Value<int> entryId;
  final Value<int> habitId;
  final Value<bool> completed;
  const HabitLogsCompanion({
    this.id = const Value.absent(),
    this.entryId = const Value.absent(),
    this.habitId = const Value.absent(),
    this.completed = const Value.absent(),
  });
  HabitLogsCompanion.insert({
    this.id = const Value.absent(),
    required int entryId,
    required int habitId,
    this.completed = const Value.absent(),
  })  : entryId = Value(entryId),
        habitId = Value(habitId);
  static Insertable<HabitLog> custom({
    Expression<int>? id,
    Expression<int>? entryId,
    Expression<int>? habitId,
    Expression<bool>? completed,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (entryId != null) 'entry_id': entryId,
      if (habitId != null) 'habit_id': habitId,
      if (completed != null) 'completed': completed,
    });
  }

  HabitLogsCompanion copyWith(
      {Value<int>? id,
      Value<int>? entryId,
      Value<int>? habitId,
      Value<bool>? completed}) {
    return HabitLogsCompanion(
      id: id ?? this.id,
      entryId: entryId ?? this.entryId,
      habitId: habitId ?? this.habitId,
      completed: completed ?? this.completed,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (entryId.present) {
      map['entry_id'] = Variable<int>(entryId.value);
    }
    if (habitId.present) {
      map['habit_id'] = Variable<int>(habitId.value);
    }
    if (completed.present) {
      map['completed'] = Variable<bool>(completed.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('HabitLogsCompanion(')
          ..write('id: $id, ')
          ..write('entryId: $entryId, ')
          ..write('habitId: $habitId, ')
          ..write('completed: $completed')
          ..write(')'))
        .toString();
  }
}

class $FoodItemsTable extends FoodItems
    with TableInfo<$FoodItemsTable, FoodItem> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $FoodItemsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
      'id', aliasedName, false,
      hasAutoIncrement: true,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('PRIMARY KEY AUTOINCREMENT'));
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
      'name', aliasedName, false,
      additionalChecks:
          GeneratedColumn.checkTextLength(minTextLength: 1, maxTextLength: 80),
      type: DriftSqlType.string,
      requiredDuringInsert: true);
  static const VerificationMeta _categoryMeta =
      const VerificationMeta('category');
  @override
  late final GeneratedColumn<String> category = GeneratedColumn<String>(
      'category', aliasedName, false,
      additionalChecks:
          GeneratedColumn.checkTextLength(minTextLength: 1, maxTextLength: 24),
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant('snack'));
  static const VerificationMeta _servingLabelMeta =
      const VerificationMeta('servingLabel');
  @override
  late final GeneratedColumn<String> servingLabel = GeneratedColumn<String>(
      'serving_label', aliasedName, false,
      additionalChecks:
          GeneratedColumn.checkTextLength(minTextLength: 1, maxTextLength: 48),
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant('1 serving'));
  static const VerificationMeta _caloriesPerServingMeta =
      const VerificationMeta('caloriesPerServing');
  @override
  late final GeneratedColumn<int> caloriesPerServing = GeneratedColumn<int>(
      'calories_per_serving', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  static const VerificationMeta _isCustomMeta =
      const VerificationMeta('isCustom');
  @override
  late final GeneratedColumn<bool> isCustom = GeneratedColumn<bool>(
      'is_custom', aliasedName, false,
      type: DriftSqlType.bool,
      requiredDuringInsert: false,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('CHECK ("is_custom" IN (0, 1))'),
      defaultValue: const Constant(true));
  static const VerificationMeta _isArchivedMeta =
      const VerificationMeta('isArchived');
  @override
  late final GeneratedColumn<bool> isArchived = GeneratedColumn<bool>(
      'is_archived', aliasedName, false,
      type: DriftSqlType.bool,
      requiredDuringInsert: false,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('CHECK ("is_archived" IN (0, 1))'),
      defaultValue: const Constant(false));
  static const VerificationMeta _createdAtMeta =
      const VerificationMeta('createdAt');
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
      'created_at', aliasedName, false,
      type: DriftSqlType.dateTime,
      requiredDuringInsert: false,
      defaultValue: currentDateAndTime);
  @override
  List<GeneratedColumn> get $columns => [
        id,
        name,
        category,
        servingLabel,
        caloriesPerServing,
        isCustom,
        isArchived,
        createdAt
      ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'food_items';
  @override
  VerificationContext validateIntegrity(Insertable<FoodItem> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('name')) {
      context.handle(
          _nameMeta, name.isAcceptableOrUnknown(data['name']!, _nameMeta));
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('category')) {
      context.handle(_categoryMeta,
          category.isAcceptableOrUnknown(data['category']!, _categoryMeta));
    }
    if (data.containsKey('serving_label')) {
      context.handle(
          _servingLabelMeta,
          servingLabel.isAcceptableOrUnknown(
              data['serving_label']!, _servingLabelMeta));
    }
    if (data.containsKey('calories_per_serving')) {
      context.handle(
          _caloriesPerServingMeta,
          caloriesPerServing.isAcceptableOrUnknown(
              data['calories_per_serving']!, _caloriesPerServingMeta));
    } else if (isInserting) {
      context.missing(_caloriesPerServingMeta);
    }
    if (data.containsKey('is_custom')) {
      context.handle(_isCustomMeta,
          isCustom.isAcceptableOrUnknown(data['is_custom']!, _isCustomMeta));
    }
    if (data.containsKey('is_archived')) {
      context.handle(
          _isArchivedMeta,
          isArchived.isAcceptableOrUnknown(
              data['is_archived']!, _isArchivedMeta));
    }
    if (data.containsKey('created_at')) {
      context.handle(_createdAtMeta,
          createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  FoodItem map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return FoodItem(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}id'])!,
      name: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}name'])!,
      category: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}category'])!,
      servingLabel: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}serving_label'])!,
      caloriesPerServing: attachedDatabase.typeMapping.read(
          DriftSqlType.int, data['${effectivePrefix}calories_per_serving'])!,
      isCustom: attachedDatabase.typeMapping
          .read(DriftSqlType.bool, data['${effectivePrefix}is_custom'])!,
      isArchived: attachedDatabase.typeMapping
          .read(DriftSqlType.bool, data['${effectivePrefix}is_archived'])!,
      createdAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}created_at'])!,
    );
  }

  @override
  $FoodItemsTable createAlias(String alias) {
    return $FoodItemsTable(attachedDatabase, alias);
  }
}

class FoodItem extends DataClass implements Insertable<FoodItem> {
  final int id;
  final String name;
  final String category;
  final String servingLabel;
  final int caloriesPerServing;
  final bool isCustom;
  final bool isArchived;
  final DateTime createdAt;
  const FoodItem(
      {required this.id,
      required this.name,
      required this.category,
      required this.servingLabel,
      required this.caloriesPerServing,
      required this.isCustom,
      required this.isArchived,
      required this.createdAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['name'] = Variable<String>(name);
    map['category'] = Variable<String>(category);
    map['serving_label'] = Variable<String>(servingLabel);
    map['calories_per_serving'] = Variable<int>(caloriesPerServing);
    map['is_custom'] = Variable<bool>(isCustom);
    map['is_archived'] = Variable<bool>(isArchived);
    map['created_at'] = Variable<DateTime>(createdAt);
    return map;
  }

  FoodItemsCompanion toCompanion(bool nullToAbsent) {
    return FoodItemsCompanion(
      id: Value(id),
      name: Value(name),
      category: Value(category),
      servingLabel: Value(servingLabel),
      caloriesPerServing: Value(caloriesPerServing),
      isCustom: Value(isCustom),
      isArchived: Value(isArchived),
      createdAt: Value(createdAt),
    );
  }

  factory FoodItem.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return FoodItem(
      id: serializer.fromJson<int>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      category: serializer.fromJson<String>(json['category']),
      servingLabel: serializer.fromJson<String>(json['servingLabel']),
      caloriesPerServing: serializer.fromJson<int>(json['caloriesPerServing']),
      isCustom: serializer.fromJson<bool>(json['isCustom']),
      isArchived: serializer.fromJson<bool>(json['isArchived']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'name': serializer.toJson<String>(name),
      'category': serializer.toJson<String>(category),
      'servingLabel': serializer.toJson<String>(servingLabel),
      'caloriesPerServing': serializer.toJson<int>(caloriesPerServing),
      'isCustom': serializer.toJson<bool>(isCustom),
      'isArchived': serializer.toJson<bool>(isArchived),
      'createdAt': serializer.toJson<DateTime>(createdAt),
    };
  }

  FoodItem copyWith(
          {int? id,
          String? name,
          String? category,
          String? servingLabel,
          int? caloriesPerServing,
          bool? isCustom,
          bool? isArchived,
          DateTime? createdAt}) =>
      FoodItem(
        id: id ?? this.id,
        name: name ?? this.name,
        category: category ?? this.category,
        servingLabel: servingLabel ?? this.servingLabel,
        caloriesPerServing: caloriesPerServing ?? this.caloriesPerServing,
        isCustom: isCustom ?? this.isCustom,
        isArchived: isArchived ?? this.isArchived,
        createdAt: createdAt ?? this.createdAt,
      );
  FoodItem copyWithCompanion(FoodItemsCompanion data) {
    return FoodItem(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      category: data.category.present ? data.category.value : this.category,
      servingLabel: data.servingLabel.present
          ? data.servingLabel.value
          : this.servingLabel,
      caloriesPerServing: data.caloriesPerServing.present
          ? data.caloriesPerServing.value
          : this.caloriesPerServing,
      isCustom: data.isCustom.present ? data.isCustom.value : this.isCustom,
      isArchived:
          data.isArchived.present ? data.isArchived.value : this.isArchived,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('FoodItem(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('category: $category, ')
          ..write('servingLabel: $servingLabel, ')
          ..write('caloriesPerServing: $caloriesPerServing, ')
          ..write('isCustom: $isCustom, ')
          ..write('isArchived: $isArchived, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, name, category, servingLabel,
      caloriesPerServing, isCustom, isArchived, createdAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is FoodItem &&
          other.id == this.id &&
          other.name == this.name &&
          other.category == this.category &&
          other.servingLabel == this.servingLabel &&
          other.caloriesPerServing == this.caloriesPerServing &&
          other.isCustom == this.isCustom &&
          other.isArchived == this.isArchived &&
          other.createdAt == this.createdAt);
}

class FoodItemsCompanion extends UpdateCompanion<FoodItem> {
  final Value<int> id;
  final Value<String> name;
  final Value<String> category;
  final Value<String> servingLabel;
  final Value<int> caloriesPerServing;
  final Value<bool> isCustom;
  final Value<bool> isArchived;
  final Value<DateTime> createdAt;
  const FoodItemsCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.category = const Value.absent(),
    this.servingLabel = const Value.absent(),
    this.caloriesPerServing = const Value.absent(),
    this.isCustom = const Value.absent(),
    this.isArchived = const Value.absent(),
    this.createdAt = const Value.absent(),
  });
  FoodItemsCompanion.insert({
    this.id = const Value.absent(),
    required String name,
    this.category = const Value.absent(),
    this.servingLabel = const Value.absent(),
    required int caloriesPerServing,
    this.isCustom = const Value.absent(),
    this.isArchived = const Value.absent(),
    this.createdAt = const Value.absent(),
  })  : name = Value(name),
        caloriesPerServing = Value(caloriesPerServing);
  static Insertable<FoodItem> custom({
    Expression<int>? id,
    Expression<String>? name,
    Expression<String>? category,
    Expression<String>? servingLabel,
    Expression<int>? caloriesPerServing,
    Expression<bool>? isCustom,
    Expression<bool>? isArchived,
    Expression<DateTime>? createdAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (category != null) 'category': category,
      if (servingLabel != null) 'serving_label': servingLabel,
      if (caloriesPerServing != null)
        'calories_per_serving': caloriesPerServing,
      if (isCustom != null) 'is_custom': isCustom,
      if (isArchived != null) 'is_archived': isArchived,
      if (createdAt != null) 'created_at': createdAt,
    });
  }

  FoodItemsCompanion copyWith(
      {Value<int>? id,
      Value<String>? name,
      Value<String>? category,
      Value<String>? servingLabel,
      Value<int>? caloriesPerServing,
      Value<bool>? isCustom,
      Value<bool>? isArchived,
      Value<DateTime>? createdAt}) {
    return FoodItemsCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      category: category ?? this.category,
      servingLabel: servingLabel ?? this.servingLabel,
      caloriesPerServing: caloriesPerServing ?? this.caloriesPerServing,
      isCustom: isCustom ?? this.isCustom,
      isArchived: isArchived ?? this.isArchived,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (category.present) {
      map['category'] = Variable<String>(category.value);
    }
    if (servingLabel.present) {
      map['serving_label'] = Variable<String>(servingLabel.value);
    }
    if (caloriesPerServing.present) {
      map['calories_per_serving'] = Variable<int>(caloriesPerServing.value);
    }
    if (isCustom.present) {
      map['is_custom'] = Variable<bool>(isCustom.value);
    }
    if (isArchived.present) {
      map['is_archived'] = Variable<bool>(isArchived.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('FoodItemsCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('category: $category, ')
          ..write('servingLabel: $servingLabel, ')
          ..write('caloriesPerServing: $caloriesPerServing, ')
          ..write('isCustom: $isCustom, ')
          ..write('isArchived: $isArchived, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }
}

class $FoodLogsTable extends FoodLogs with TableInfo<$FoodLogsTable, FoodLog> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $FoodLogsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
      'id', aliasedName, false,
      hasAutoIncrement: true,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('PRIMARY KEY AUTOINCREMENT'));
  static const VerificationMeta _entryIdMeta =
      const VerificationMeta('entryId');
  @override
  late final GeneratedColumn<int> entryId = GeneratedColumn<int>(
      'entry_id', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: true,
      defaultConstraints: GeneratedColumn.constraintIsAlways(
          'REFERENCES daily_entries (id) ON DELETE CASCADE'));
  static const VerificationMeta _foodItemIdMeta =
      const VerificationMeta('foodItemId');
  @override
  late final GeneratedColumn<int> foodItemId = GeneratedColumn<int>(
      'food_item_id', aliasedName, true,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultConstraints: GeneratedColumn.constraintIsAlways(
          'REFERENCES food_items (id) ON DELETE SET NULL'));
  static const VerificationMeta _foodNameMeta =
      const VerificationMeta('foodName');
  @override
  late final GeneratedColumn<String> foodName = GeneratedColumn<String>(
      'food_name', aliasedName, false,
      additionalChecks:
          GeneratedColumn.checkTextLength(minTextLength: 1, maxTextLength: 80),
      type: DriftSqlType.string,
      requiredDuringInsert: true);
  static const VerificationMeta _servingLabelMeta =
      const VerificationMeta('servingLabel');
  @override
  late final GeneratedColumn<String> servingLabel = GeneratedColumn<String>(
      'serving_label', aliasedName, false,
      additionalChecks:
          GeneratedColumn.checkTextLength(minTextLength: 1, maxTextLength: 48),
      type: DriftSqlType.string,
      requiredDuringInsert: true);
  static const VerificationMeta _servingsMeta =
      const VerificationMeta('servings');
  @override
  late final GeneratedColumn<double> servings = GeneratedColumn<double>(
      'servings', aliasedName, false,
      type: DriftSqlType.double,
      requiredDuringInsert: false,
      defaultValue: const Constant(1.0));
  static const VerificationMeta _caloriesPerServingMeta =
      const VerificationMeta('caloriesPerServing');
  @override
  late final GeneratedColumn<int> caloriesPerServing = GeneratedColumn<int>(
      'calories_per_serving', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  static const VerificationMeta _totalCaloriesMeta =
      const VerificationMeta('totalCalories');
  @override
  late final GeneratedColumn<int> totalCalories = GeneratedColumn<int>(
      'total_calories', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  static const VerificationMeta _noteMeta = const VerificationMeta('note');
  @override
  late final GeneratedColumn<String> note = GeneratedColumn<String>(
      'note', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  @override
  List<GeneratedColumn> get $columns => [
        id,
        entryId,
        foodItemId,
        foodName,
        servingLabel,
        servings,
        caloriesPerServing,
        totalCalories,
        note
      ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'food_logs';
  @override
  VerificationContext validateIntegrity(Insertable<FoodLog> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('entry_id')) {
      context.handle(_entryIdMeta,
          entryId.isAcceptableOrUnknown(data['entry_id']!, _entryIdMeta));
    } else if (isInserting) {
      context.missing(_entryIdMeta);
    }
    if (data.containsKey('food_item_id')) {
      context.handle(
          _foodItemIdMeta,
          foodItemId.isAcceptableOrUnknown(
              data['food_item_id']!, _foodItemIdMeta));
    }
    if (data.containsKey('food_name')) {
      context.handle(_foodNameMeta,
          foodName.isAcceptableOrUnknown(data['food_name']!, _foodNameMeta));
    } else if (isInserting) {
      context.missing(_foodNameMeta);
    }
    if (data.containsKey('serving_label')) {
      context.handle(
          _servingLabelMeta,
          servingLabel.isAcceptableOrUnknown(
              data['serving_label']!, _servingLabelMeta));
    } else if (isInserting) {
      context.missing(_servingLabelMeta);
    }
    if (data.containsKey('servings')) {
      context.handle(_servingsMeta,
          servings.isAcceptableOrUnknown(data['servings']!, _servingsMeta));
    }
    if (data.containsKey('calories_per_serving')) {
      context.handle(
          _caloriesPerServingMeta,
          caloriesPerServing.isAcceptableOrUnknown(
              data['calories_per_serving']!, _caloriesPerServingMeta));
    } else if (isInserting) {
      context.missing(_caloriesPerServingMeta);
    }
    if (data.containsKey('total_calories')) {
      context.handle(
          _totalCaloriesMeta,
          totalCalories.isAcceptableOrUnknown(
              data['total_calories']!, _totalCaloriesMeta));
    } else if (isInserting) {
      context.missing(_totalCaloriesMeta);
    }
    if (data.containsKey('note')) {
      context.handle(
          _noteMeta, note.isAcceptableOrUnknown(data['note']!, _noteMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  FoodLog map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return FoodLog(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}id'])!,
      entryId: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}entry_id'])!,
      foodItemId: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}food_item_id']),
      foodName: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}food_name'])!,
      servingLabel: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}serving_label'])!,
      servings: attachedDatabase.typeMapping
          .read(DriftSqlType.double, data['${effectivePrefix}servings'])!,
      caloriesPerServing: attachedDatabase.typeMapping.read(
          DriftSqlType.int, data['${effectivePrefix}calories_per_serving'])!,
      totalCalories: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}total_calories'])!,
      note: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}note']),
    );
  }

  @override
  $FoodLogsTable createAlias(String alias) {
    return $FoodLogsTable(attachedDatabase, alias);
  }
}

class FoodLog extends DataClass implements Insertable<FoodLog> {
  final int id;
  final int entryId;
  final int? foodItemId;
  final String foodName;
  final String servingLabel;
  final double servings;
  final int caloriesPerServing;
  final int totalCalories;
  final String? note;
  const FoodLog(
      {required this.id,
      required this.entryId,
      this.foodItemId,
      required this.foodName,
      required this.servingLabel,
      required this.servings,
      required this.caloriesPerServing,
      required this.totalCalories,
      this.note});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['entry_id'] = Variable<int>(entryId);
    if (!nullToAbsent || foodItemId != null) {
      map['food_item_id'] = Variable<int>(foodItemId);
    }
    map['food_name'] = Variable<String>(foodName);
    map['serving_label'] = Variable<String>(servingLabel);
    map['servings'] = Variable<double>(servings);
    map['calories_per_serving'] = Variable<int>(caloriesPerServing);
    map['total_calories'] = Variable<int>(totalCalories);
    if (!nullToAbsent || note != null) {
      map['note'] = Variable<String>(note);
    }
    return map;
  }

  FoodLogsCompanion toCompanion(bool nullToAbsent) {
    return FoodLogsCompanion(
      id: Value(id),
      entryId: Value(entryId),
      foodItemId: foodItemId == null && nullToAbsent
          ? const Value.absent()
          : Value(foodItemId),
      foodName: Value(foodName),
      servingLabel: Value(servingLabel),
      servings: Value(servings),
      caloriesPerServing: Value(caloriesPerServing),
      totalCalories: Value(totalCalories),
      note: note == null && nullToAbsent ? const Value.absent() : Value(note),
    );
  }

  factory FoodLog.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return FoodLog(
      id: serializer.fromJson<int>(json['id']),
      entryId: serializer.fromJson<int>(json['entryId']),
      foodItemId: serializer.fromJson<int?>(json['foodItemId']),
      foodName: serializer.fromJson<String>(json['foodName']),
      servingLabel: serializer.fromJson<String>(json['servingLabel']),
      servings: serializer.fromJson<double>(json['servings']),
      caloriesPerServing: serializer.fromJson<int>(json['caloriesPerServing']),
      totalCalories: serializer.fromJson<int>(json['totalCalories']),
      note: serializer.fromJson<String?>(json['note']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'entryId': serializer.toJson<int>(entryId),
      'foodItemId': serializer.toJson<int?>(foodItemId),
      'foodName': serializer.toJson<String>(foodName),
      'servingLabel': serializer.toJson<String>(servingLabel),
      'servings': serializer.toJson<double>(servings),
      'caloriesPerServing': serializer.toJson<int>(caloriesPerServing),
      'totalCalories': serializer.toJson<int>(totalCalories),
      'note': serializer.toJson<String?>(note),
    };
  }

  FoodLog copyWith(
          {int? id,
          int? entryId,
          Value<int?> foodItemId = const Value.absent(),
          String? foodName,
          String? servingLabel,
          double? servings,
          int? caloriesPerServing,
          int? totalCalories,
          Value<String?> note = const Value.absent()}) =>
      FoodLog(
        id: id ?? this.id,
        entryId: entryId ?? this.entryId,
        foodItemId: foodItemId.present ? foodItemId.value : this.foodItemId,
        foodName: foodName ?? this.foodName,
        servingLabel: servingLabel ?? this.servingLabel,
        servings: servings ?? this.servings,
        caloriesPerServing: caloriesPerServing ?? this.caloriesPerServing,
        totalCalories: totalCalories ?? this.totalCalories,
        note: note.present ? note.value : this.note,
      );
  FoodLog copyWithCompanion(FoodLogsCompanion data) {
    return FoodLog(
      id: data.id.present ? data.id.value : this.id,
      entryId: data.entryId.present ? data.entryId.value : this.entryId,
      foodItemId:
          data.foodItemId.present ? data.foodItemId.value : this.foodItemId,
      foodName: data.foodName.present ? data.foodName.value : this.foodName,
      servingLabel: data.servingLabel.present
          ? data.servingLabel.value
          : this.servingLabel,
      servings: data.servings.present ? data.servings.value : this.servings,
      caloriesPerServing: data.caloriesPerServing.present
          ? data.caloriesPerServing.value
          : this.caloriesPerServing,
      totalCalories: data.totalCalories.present
          ? data.totalCalories.value
          : this.totalCalories,
      note: data.note.present ? data.note.value : this.note,
    );
  }

  @override
  String toString() {
    return (StringBuffer('FoodLog(')
          ..write('id: $id, ')
          ..write('entryId: $entryId, ')
          ..write('foodItemId: $foodItemId, ')
          ..write('foodName: $foodName, ')
          ..write('servingLabel: $servingLabel, ')
          ..write('servings: $servings, ')
          ..write('caloriesPerServing: $caloriesPerServing, ')
          ..write('totalCalories: $totalCalories, ')
          ..write('note: $note')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, entryId, foodItemId, foodName,
      servingLabel, servings, caloriesPerServing, totalCalories, note);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is FoodLog &&
          other.id == this.id &&
          other.entryId == this.entryId &&
          other.foodItemId == this.foodItemId &&
          other.foodName == this.foodName &&
          other.servingLabel == this.servingLabel &&
          other.servings == this.servings &&
          other.caloriesPerServing == this.caloriesPerServing &&
          other.totalCalories == this.totalCalories &&
          other.note == this.note);
}

class FoodLogsCompanion extends UpdateCompanion<FoodLog> {
  final Value<int> id;
  final Value<int> entryId;
  final Value<int?> foodItemId;
  final Value<String> foodName;
  final Value<String> servingLabel;
  final Value<double> servings;
  final Value<int> caloriesPerServing;
  final Value<int> totalCalories;
  final Value<String?> note;
  const FoodLogsCompanion({
    this.id = const Value.absent(),
    this.entryId = const Value.absent(),
    this.foodItemId = const Value.absent(),
    this.foodName = const Value.absent(),
    this.servingLabel = const Value.absent(),
    this.servings = const Value.absent(),
    this.caloriesPerServing = const Value.absent(),
    this.totalCalories = const Value.absent(),
    this.note = const Value.absent(),
  });
  FoodLogsCompanion.insert({
    this.id = const Value.absent(),
    required int entryId,
    this.foodItemId = const Value.absent(),
    required String foodName,
    required String servingLabel,
    this.servings = const Value.absent(),
    required int caloriesPerServing,
    required int totalCalories,
    this.note = const Value.absent(),
  })  : entryId = Value(entryId),
        foodName = Value(foodName),
        servingLabel = Value(servingLabel),
        caloriesPerServing = Value(caloriesPerServing),
        totalCalories = Value(totalCalories);
  static Insertable<FoodLog> custom({
    Expression<int>? id,
    Expression<int>? entryId,
    Expression<int>? foodItemId,
    Expression<String>? foodName,
    Expression<String>? servingLabel,
    Expression<double>? servings,
    Expression<int>? caloriesPerServing,
    Expression<int>? totalCalories,
    Expression<String>? note,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (entryId != null) 'entry_id': entryId,
      if (foodItemId != null) 'food_item_id': foodItemId,
      if (foodName != null) 'food_name': foodName,
      if (servingLabel != null) 'serving_label': servingLabel,
      if (servings != null) 'servings': servings,
      if (caloriesPerServing != null)
        'calories_per_serving': caloriesPerServing,
      if (totalCalories != null) 'total_calories': totalCalories,
      if (note != null) 'note': note,
    });
  }

  FoodLogsCompanion copyWith(
      {Value<int>? id,
      Value<int>? entryId,
      Value<int?>? foodItemId,
      Value<String>? foodName,
      Value<String>? servingLabel,
      Value<double>? servings,
      Value<int>? caloriesPerServing,
      Value<int>? totalCalories,
      Value<String?>? note}) {
    return FoodLogsCompanion(
      id: id ?? this.id,
      entryId: entryId ?? this.entryId,
      foodItemId: foodItemId ?? this.foodItemId,
      foodName: foodName ?? this.foodName,
      servingLabel: servingLabel ?? this.servingLabel,
      servings: servings ?? this.servings,
      caloriesPerServing: caloriesPerServing ?? this.caloriesPerServing,
      totalCalories: totalCalories ?? this.totalCalories,
      note: note ?? this.note,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (entryId.present) {
      map['entry_id'] = Variable<int>(entryId.value);
    }
    if (foodItemId.present) {
      map['food_item_id'] = Variable<int>(foodItemId.value);
    }
    if (foodName.present) {
      map['food_name'] = Variable<String>(foodName.value);
    }
    if (servingLabel.present) {
      map['serving_label'] = Variable<String>(servingLabel.value);
    }
    if (servings.present) {
      map['servings'] = Variable<double>(servings.value);
    }
    if (caloriesPerServing.present) {
      map['calories_per_serving'] = Variable<int>(caloriesPerServing.value);
    }
    if (totalCalories.present) {
      map['total_calories'] = Variable<int>(totalCalories.value);
    }
    if (note.present) {
      map['note'] = Variable<String>(note.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('FoodLogsCompanion(')
          ..write('id: $id, ')
          ..write('entryId: $entryId, ')
          ..write('foodItemId: $foodItemId, ')
          ..write('foodName: $foodName, ')
          ..write('servingLabel: $servingLabel, ')
          ..write('servings: $servings, ')
          ..write('caloriesPerServing: $caloriesPerServing, ')
          ..write('totalCalories: $totalCalories, ')
          ..write('note: $note')
          ..write(')'))
        .toString();
  }
}

class $BooksTable extends Books with TableInfo<$BooksTable, Book> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $BooksTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
      'id', aliasedName, false,
      hasAutoIncrement: true,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('PRIMARY KEY AUTOINCREMENT'));
  static const VerificationMeta _titleMeta = const VerificationMeta('title');
  @override
  late final GeneratedColumn<String> title = GeneratedColumn<String>(
      'title', aliasedName, false,
      additionalChecks:
          GeneratedColumn.checkTextLength(minTextLength: 1, maxTextLength: 100),
      type: DriftSqlType.string,
      requiredDuringInsert: true);
  static const VerificationMeta _totalPagesMeta =
      const VerificationMeta('totalPages');
  @override
  late final GeneratedColumn<int> totalPages = GeneratedColumn<int>(
      'total_pages', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  static const VerificationMeta _isArchivedMeta =
      const VerificationMeta('isArchived');
  @override
  late final GeneratedColumn<bool> isArchived = GeneratedColumn<bool>(
      'is_archived', aliasedName, false,
      type: DriftSqlType.bool,
      requiredDuringInsert: false,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('CHECK ("is_archived" IN (0, 1))'),
      defaultValue: const Constant(false));
  static const VerificationMeta _createdAtMeta =
      const VerificationMeta('createdAt');
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
      'created_at', aliasedName, false,
      type: DriftSqlType.dateTime,
      requiredDuringInsert: false,
      defaultValue: currentDateAndTime);
  @override
  List<GeneratedColumn> get $columns =>
      [id, title, totalPages, isArchived, createdAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'books';
  @override
  VerificationContext validateIntegrity(Insertable<Book> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('title')) {
      context.handle(
          _titleMeta, title.isAcceptableOrUnknown(data['title']!, _titleMeta));
    } else if (isInserting) {
      context.missing(_titleMeta);
    }
    if (data.containsKey('total_pages')) {
      context.handle(
          _totalPagesMeta,
          totalPages.isAcceptableOrUnknown(
              data['total_pages']!, _totalPagesMeta));
    } else if (isInserting) {
      context.missing(_totalPagesMeta);
    }
    if (data.containsKey('is_archived')) {
      context.handle(
          _isArchivedMeta,
          isArchived.isAcceptableOrUnknown(
              data['is_archived']!, _isArchivedMeta));
    }
    if (data.containsKey('created_at')) {
      context.handle(_createdAtMeta,
          createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Book map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Book(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}id'])!,
      title: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}title'])!,
      totalPages: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}total_pages'])!,
      isArchived: attachedDatabase.typeMapping
          .read(DriftSqlType.bool, data['${effectivePrefix}is_archived'])!,
      createdAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}created_at'])!,
    );
  }

  @override
  $BooksTable createAlias(String alias) {
    return $BooksTable(attachedDatabase, alias);
  }
}

class Book extends DataClass implements Insertable<Book> {
  final int id;
  final String title;
  final int totalPages;
  final bool isArchived;
  final DateTime createdAt;
  const Book(
      {required this.id,
      required this.title,
      required this.totalPages,
      required this.isArchived,
      required this.createdAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['title'] = Variable<String>(title);
    map['total_pages'] = Variable<int>(totalPages);
    map['is_archived'] = Variable<bool>(isArchived);
    map['created_at'] = Variable<DateTime>(createdAt);
    return map;
  }

  BooksCompanion toCompanion(bool nullToAbsent) {
    return BooksCompanion(
      id: Value(id),
      title: Value(title),
      totalPages: Value(totalPages),
      isArchived: Value(isArchived),
      createdAt: Value(createdAt),
    );
  }

  factory Book.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Book(
      id: serializer.fromJson<int>(json['id']),
      title: serializer.fromJson<String>(json['title']),
      totalPages: serializer.fromJson<int>(json['totalPages']),
      isArchived: serializer.fromJson<bool>(json['isArchived']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'title': serializer.toJson<String>(title),
      'totalPages': serializer.toJson<int>(totalPages),
      'isArchived': serializer.toJson<bool>(isArchived),
      'createdAt': serializer.toJson<DateTime>(createdAt),
    };
  }

  Book copyWith(
          {int? id,
          String? title,
          int? totalPages,
          bool? isArchived,
          DateTime? createdAt}) =>
      Book(
        id: id ?? this.id,
        title: title ?? this.title,
        totalPages: totalPages ?? this.totalPages,
        isArchived: isArchived ?? this.isArchived,
        createdAt: createdAt ?? this.createdAt,
      );
  Book copyWithCompanion(BooksCompanion data) {
    return Book(
      id: data.id.present ? data.id.value : this.id,
      title: data.title.present ? data.title.value : this.title,
      totalPages:
          data.totalPages.present ? data.totalPages.value : this.totalPages,
      isArchived:
          data.isArchived.present ? data.isArchived.value : this.isArchived,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Book(')
          ..write('id: $id, ')
          ..write('title: $title, ')
          ..write('totalPages: $totalPages, ')
          ..write('isArchived: $isArchived, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, title, totalPages, isArchived, createdAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Book &&
          other.id == this.id &&
          other.title == this.title &&
          other.totalPages == this.totalPages &&
          other.isArchived == this.isArchived &&
          other.createdAt == this.createdAt);
}

class BooksCompanion extends UpdateCompanion<Book> {
  final Value<int> id;
  final Value<String> title;
  final Value<int> totalPages;
  final Value<bool> isArchived;
  final Value<DateTime> createdAt;
  const BooksCompanion({
    this.id = const Value.absent(),
    this.title = const Value.absent(),
    this.totalPages = const Value.absent(),
    this.isArchived = const Value.absent(),
    this.createdAt = const Value.absent(),
  });
  BooksCompanion.insert({
    this.id = const Value.absent(),
    required String title,
    required int totalPages,
    this.isArchived = const Value.absent(),
    this.createdAt = const Value.absent(),
  })  : title = Value(title),
        totalPages = Value(totalPages);
  static Insertable<Book> custom({
    Expression<int>? id,
    Expression<String>? title,
    Expression<int>? totalPages,
    Expression<bool>? isArchived,
    Expression<DateTime>? createdAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (title != null) 'title': title,
      if (totalPages != null) 'total_pages': totalPages,
      if (isArchived != null) 'is_archived': isArchived,
      if (createdAt != null) 'created_at': createdAt,
    });
  }

  BooksCompanion copyWith(
      {Value<int>? id,
      Value<String>? title,
      Value<int>? totalPages,
      Value<bool>? isArchived,
      Value<DateTime>? createdAt}) {
    return BooksCompanion(
      id: id ?? this.id,
      title: title ?? this.title,
      totalPages: totalPages ?? this.totalPages,
      isArchived: isArchived ?? this.isArchived,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (totalPages.present) {
      map['total_pages'] = Variable<int>(totalPages.value);
    }
    if (isArchived.present) {
      map['is_archived'] = Variable<bool>(isArchived.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('BooksCompanion(')
          ..write('id: $id, ')
          ..write('title: $title, ')
          ..write('totalPages: $totalPages, ')
          ..write('isArchived: $isArchived, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }
}

class $BookReadingLogsTable extends BookReadingLogs
    with TableInfo<$BookReadingLogsTable, BookReadingLog> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $BookReadingLogsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
      'id', aliasedName, false,
      hasAutoIncrement: true,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('PRIMARY KEY AUTOINCREMENT'));
  static const VerificationMeta _entryIdMeta =
      const VerificationMeta('entryId');
  @override
  late final GeneratedColumn<int> entryId = GeneratedColumn<int>(
      'entry_id', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: true,
      defaultConstraints: GeneratedColumn.constraintIsAlways(
          'REFERENCES daily_entries (id) ON DELETE CASCADE'));
  static const VerificationMeta _bookIdMeta = const VerificationMeta('bookId');
  @override
  late final GeneratedColumn<int> bookId = GeneratedColumn<int>(
      'book_id', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: true,
      defaultConstraints: GeneratedColumn.constraintIsAlways(
          'REFERENCES books (id) ON DELETE CASCADE'));
  static const VerificationMeta _pageNumberMeta =
      const VerificationMeta('pageNumber');
  @override
  late final GeneratedColumn<int> pageNumber = GeneratedColumn<int>(
      'page_number', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  static const VerificationMeta _updatedAtMeta =
      const VerificationMeta('updatedAt');
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
      'updated_at', aliasedName, false,
      type: DriftSqlType.dateTime,
      requiredDuringInsert: false,
      defaultValue: currentDateAndTime);
  @override
  List<GeneratedColumn> get $columns =>
      [id, entryId, bookId, pageNumber, updatedAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'book_reading_logs';
  @override
  VerificationContext validateIntegrity(Insertable<BookReadingLog> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('entry_id')) {
      context.handle(_entryIdMeta,
          entryId.isAcceptableOrUnknown(data['entry_id']!, _entryIdMeta));
    } else if (isInserting) {
      context.missing(_entryIdMeta);
    }
    if (data.containsKey('book_id')) {
      context.handle(_bookIdMeta,
          bookId.isAcceptableOrUnknown(data['book_id']!, _bookIdMeta));
    } else if (isInserting) {
      context.missing(_bookIdMeta);
    }
    if (data.containsKey('page_number')) {
      context.handle(
          _pageNumberMeta,
          pageNumber.isAcceptableOrUnknown(
              data['page_number']!, _pageNumberMeta));
    } else if (isInserting) {
      context.missing(_pageNumberMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(_updatedAtMeta,
          updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  List<Set<GeneratedColumn>> get uniqueKeys => [
        {entryId, bookId},
      ];
  @override
  BookReadingLog map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return BookReadingLog(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}id'])!,
      entryId: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}entry_id'])!,
      bookId: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}book_id'])!,
      pageNumber: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}page_number'])!,
      updatedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}updated_at'])!,
    );
  }

  @override
  $BookReadingLogsTable createAlias(String alias) {
    return $BookReadingLogsTable(attachedDatabase, alias);
  }
}

class BookReadingLog extends DataClass implements Insertable<BookReadingLog> {
  final int id;
  final int entryId;
  final int bookId;
  final int pageNumber;
  final DateTime updatedAt;
  const BookReadingLog(
      {required this.id,
      required this.entryId,
      required this.bookId,
      required this.pageNumber,
      required this.updatedAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['entry_id'] = Variable<int>(entryId);
    map['book_id'] = Variable<int>(bookId);
    map['page_number'] = Variable<int>(pageNumber);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  BookReadingLogsCompanion toCompanion(bool nullToAbsent) {
    return BookReadingLogsCompanion(
      id: Value(id),
      entryId: Value(entryId),
      bookId: Value(bookId),
      pageNumber: Value(pageNumber),
      updatedAt: Value(updatedAt),
    );
  }

  factory BookReadingLog.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return BookReadingLog(
      id: serializer.fromJson<int>(json['id']),
      entryId: serializer.fromJson<int>(json['entryId']),
      bookId: serializer.fromJson<int>(json['bookId']),
      pageNumber: serializer.fromJson<int>(json['pageNumber']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'entryId': serializer.toJson<int>(entryId),
      'bookId': serializer.toJson<int>(bookId),
      'pageNumber': serializer.toJson<int>(pageNumber),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  BookReadingLog copyWith(
          {int? id,
          int? entryId,
          int? bookId,
          int? pageNumber,
          DateTime? updatedAt}) =>
      BookReadingLog(
        id: id ?? this.id,
        entryId: entryId ?? this.entryId,
        bookId: bookId ?? this.bookId,
        pageNumber: pageNumber ?? this.pageNumber,
        updatedAt: updatedAt ?? this.updatedAt,
      );
  BookReadingLog copyWithCompanion(BookReadingLogsCompanion data) {
    return BookReadingLog(
      id: data.id.present ? data.id.value : this.id,
      entryId: data.entryId.present ? data.entryId.value : this.entryId,
      bookId: data.bookId.present ? data.bookId.value : this.bookId,
      pageNumber:
          data.pageNumber.present ? data.pageNumber.value : this.pageNumber,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('BookReadingLog(')
          ..write('id: $id, ')
          ..write('entryId: $entryId, ')
          ..write('bookId: $bookId, ')
          ..write('pageNumber: $pageNumber, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, entryId, bookId, pageNumber, updatedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is BookReadingLog &&
          other.id == this.id &&
          other.entryId == this.entryId &&
          other.bookId == this.bookId &&
          other.pageNumber == this.pageNumber &&
          other.updatedAt == this.updatedAt);
}

class BookReadingLogsCompanion extends UpdateCompanion<BookReadingLog> {
  final Value<int> id;
  final Value<int> entryId;
  final Value<int> bookId;
  final Value<int> pageNumber;
  final Value<DateTime> updatedAt;
  const BookReadingLogsCompanion({
    this.id = const Value.absent(),
    this.entryId = const Value.absent(),
    this.bookId = const Value.absent(),
    this.pageNumber = const Value.absent(),
    this.updatedAt = const Value.absent(),
  });
  BookReadingLogsCompanion.insert({
    this.id = const Value.absent(),
    required int entryId,
    required int bookId,
    required int pageNumber,
    this.updatedAt = const Value.absent(),
  })  : entryId = Value(entryId),
        bookId = Value(bookId),
        pageNumber = Value(pageNumber);
  static Insertable<BookReadingLog> custom({
    Expression<int>? id,
    Expression<int>? entryId,
    Expression<int>? bookId,
    Expression<int>? pageNumber,
    Expression<DateTime>? updatedAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (entryId != null) 'entry_id': entryId,
      if (bookId != null) 'book_id': bookId,
      if (pageNumber != null) 'page_number': pageNumber,
      if (updatedAt != null) 'updated_at': updatedAt,
    });
  }

  BookReadingLogsCompanion copyWith(
      {Value<int>? id,
      Value<int>? entryId,
      Value<int>? bookId,
      Value<int>? pageNumber,
      Value<DateTime>? updatedAt}) {
    return BookReadingLogsCompanion(
      id: id ?? this.id,
      entryId: entryId ?? this.entryId,
      bookId: bookId ?? this.bookId,
      pageNumber: pageNumber ?? this.pageNumber,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (entryId.present) {
      map['entry_id'] = Variable<int>(entryId.value);
    }
    if (bookId.present) {
      map['book_id'] = Variable<int>(bookId.value);
    }
    if (pageNumber.present) {
      map['page_number'] = Variable<int>(pageNumber.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('BookReadingLogsCompanion(')
          ..write('id: $id, ')
          ..write('entryId: $entryId, ')
          ..write('bookId: $bookId, ')
          ..write('pageNumber: $pageNumber, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }
}

class $MedicationItemsTable extends MedicationItems
    with TableInfo<$MedicationItemsTable, MedicationItem> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $MedicationItemsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
      'id', aliasedName, false,
      hasAutoIncrement: true,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('PRIMARY KEY AUTOINCREMENT'));
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
      'name', aliasedName, false,
      additionalChecks:
          GeneratedColumn.checkTextLength(minTextLength: 1, maxTextLength: 80),
      type: DriftSqlType.string,
      requiredDuringInsert: true);
  static const VerificationMeta _dosageMeta = const VerificationMeta('dosage');
  @override
  late final GeneratedColumn<String> dosage = GeneratedColumn<String>(
      'dosage', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _scheduleTimesCsvMeta =
      const VerificationMeta('scheduleTimesCsv');
  @override
  late final GeneratedColumn<String> scheduleTimesCsv = GeneratedColumn<String>(
      'schedule_times_csv', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant('08:00'));
  static const VerificationMeta _daysOfWeekCsvMeta =
      const VerificationMeta('daysOfWeekCsv');
  @override
  late final GeneratedColumn<String> daysOfWeekCsv = GeneratedColumn<String>(
      'days_of_week_csv', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant('1,2,3,4,5,6,7'));
  static const VerificationMeta _reminderEnabledMeta =
      const VerificationMeta('reminderEnabled');
  @override
  late final GeneratedColumn<bool> reminderEnabled = GeneratedColumn<bool>(
      'reminder_enabled', aliasedName, false,
      type: DriftSqlType.bool,
      requiredDuringInsert: false,
      defaultConstraints: GeneratedColumn.constraintIsAlways(
          'CHECK ("reminder_enabled" IN (0, 1))'),
      defaultValue: const Constant(true));
  static const VerificationMeta _reminderMinutesBeforeMeta =
      const VerificationMeta('reminderMinutesBefore');
  @override
  late final GeneratedColumn<int> reminderMinutesBefore = GeneratedColumn<int>(
      'reminder_minutes_before', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(20));
  static const VerificationMeta _isTemporaryMeta =
      const VerificationMeta('isTemporary');
  @override
  late final GeneratedColumn<bool> isTemporary = GeneratedColumn<bool>(
      'is_temporary', aliasedName, false,
      type: DriftSqlType.bool,
      requiredDuringInsert: false,
      defaultConstraints: GeneratedColumn.constraintIsAlways(
          'CHECK ("is_temporary" IN (0, 1))'),
      defaultValue: const Constant(false));
  static const VerificationMeta _startDateKeyMeta =
      const VerificationMeta('startDateKey');
  @override
  late final GeneratedColumn<String> startDateKey = GeneratedColumn<String>(
      'start_date_key', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _endDateKeyMeta =
      const VerificationMeta('endDateKey');
  @override
  late final GeneratedColumn<String> endDateKey = GeneratedColumn<String>(
      'end_date_key', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _notesMeta = const VerificationMeta('notes');
  @override
  late final GeneratedColumn<String> notes = GeneratedColumn<String>(
      'notes', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _isArchivedMeta =
      const VerificationMeta('isArchived');
  @override
  late final GeneratedColumn<bool> isArchived = GeneratedColumn<bool>(
      'is_archived', aliasedName, false,
      type: DriftSqlType.bool,
      requiredDuringInsert: false,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('CHECK ("is_archived" IN (0, 1))'),
      defaultValue: const Constant(false));
  static const VerificationMeta _createdAtMeta =
      const VerificationMeta('createdAt');
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
      'created_at', aliasedName, false,
      type: DriftSqlType.dateTime,
      requiredDuringInsert: false,
      defaultValue: currentDateAndTime);
  @override
  List<GeneratedColumn> get $columns => [
        id,
        name,
        dosage,
        scheduleTimesCsv,
        daysOfWeekCsv,
        reminderEnabled,
        reminderMinutesBefore,
        isTemporary,
        startDateKey,
        endDateKey,
        notes,
        isArchived,
        createdAt
      ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'medication_items';
  @override
  VerificationContext validateIntegrity(Insertable<MedicationItem> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('name')) {
      context.handle(
          _nameMeta, name.isAcceptableOrUnknown(data['name']!, _nameMeta));
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('dosage')) {
      context.handle(_dosageMeta,
          dosage.isAcceptableOrUnknown(data['dosage']!, _dosageMeta));
    }
    if (data.containsKey('schedule_times_csv')) {
      context.handle(
          _scheduleTimesCsvMeta,
          scheduleTimesCsv.isAcceptableOrUnknown(
              data['schedule_times_csv']!, _scheduleTimesCsvMeta));
    }
    if (data.containsKey('days_of_week_csv')) {
      context.handle(
          _daysOfWeekCsvMeta,
          daysOfWeekCsv.isAcceptableOrUnknown(
              data['days_of_week_csv']!, _daysOfWeekCsvMeta));
    }
    if (data.containsKey('reminder_enabled')) {
      context.handle(
          _reminderEnabledMeta,
          reminderEnabled.isAcceptableOrUnknown(
              data['reminder_enabled']!, _reminderEnabledMeta));
    }
    if (data.containsKey('reminder_minutes_before')) {
      context.handle(
          _reminderMinutesBeforeMeta,
          reminderMinutesBefore.isAcceptableOrUnknown(
              data['reminder_minutes_before']!, _reminderMinutesBeforeMeta));
    }
    if (data.containsKey('is_temporary')) {
      context.handle(
          _isTemporaryMeta,
          isTemporary.isAcceptableOrUnknown(
              data['is_temporary']!, _isTemporaryMeta));
    }
    if (data.containsKey('start_date_key')) {
      context.handle(
          _startDateKeyMeta,
          startDateKey.isAcceptableOrUnknown(
              data['start_date_key']!, _startDateKeyMeta));
    }
    if (data.containsKey('end_date_key')) {
      context.handle(
          _endDateKeyMeta,
          endDateKey.isAcceptableOrUnknown(
              data['end_date_key']!, _endDateKeyMeta));
    }
    if (data.containsKey('notes')) {
      context.handle(
          _notesMeta, notes.isAcceptableOrUnknown(data['notes']!, _notesMeta));
    }
    if (data.containsKey('is_archived')) {
      context.handle(
          _isArchivedMeta,
          isArchived.isAcceptableOrUnknown(
              data['is_archived']!, _isArchivedMeta));
    }
    if (data.containsKey('created_at')) {
      context.handle(_createdAtMeta,
          createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  MedicationItem map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return MedicationItem(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}id'])!,
      name: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}name'])!,
      dosage: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}dosage']),
      scheduleTimesCsv: attachedDatabase.typeMapping.read(
          DriftSqlType.string, data['${effectivePrefix}schedule_times_csv'])!,
      daysOfWeekCsv: attachedDatabase.typeMapping.read(
          DriftSqlType.string, data['${effectivePrefix}days_of_week_csv'])!,
      reminderEnabled: attachedDatabase.typeMapping
          .read(DriftSqlType.bool, data['${effectivePrefix}reminder_enabled'])!,
      reminderMinutesBefore: attachedDatabase.typeMapping.read(
          DriftSqlType.int, data['${effectivePrefix}reminder_minutes_before'])!,
      isTemporary: attachedDatabase.typeMapping
          .read(DriftSqlType.bool, data['${effectivePrefix}is_temporary'])!,
      startDateKey: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}start_date_key']),
      endDateKey: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}end_date_key']),
      notes: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}notes']),
      isArchived: attachedDatabase.typeMapping
          .read(DriftSqlType.bool, data['${effectivePrefix}is_archived'])!,
      createdAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}created_at'])!,
    );
  }

  @override
  $MedicationItemsTable createAlias(String alias) {
    return $MedicationItemsTable(attachedDatabase, alias);
  }
}

class MedicationItem extends DataClass implements Insertable<MedicationItem> {
  final int id;
  final String name;
  final String? dosage;
  final String scheduleTimesCsv;
  final String daysOfWeekCsv;
  final bool reminderEnabled;
  final int reminderMinutesBefore;
  final bool isTemporary;
  final String? startDateKey;
  final String? endDateKey;
  final String? notes;
  final bool isArchived;
  final DateTime createdAt;
  const MedicationItem(
      {required this.id,
      required this.name,
      this.dosage,
      required this.scheduleTimesCsv,
      required this.daysOfWeekCsv,
      required this.reminderEnabled,
      required this.reminderMinutesBefore,
      required this.isTemporary,
      this.startDateKey,
      this.endDateKey,
      this.notes,
      required this.isArchived,
      required this.createdAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['name'] = Variable<String>(name);
    if (!nullToAbsent || dosage != null) {
      map['dosage'] = Variable<String>(dosage);
    }
    map['schedule_times_csv'] = Variable<String>(scheduleTimesCsv);
    map['days_of_week_csv'] = Variable<String>(daysOfWeekCsv);
    map['reminder_enabled'] = Variable<bool>(reminderEnabled);
    map['reminder_minutes_before'] = Variable<int>(reminderMinutesBefore);
    map['is_temporary'] = Variable<bool>(isTemporary);
    if (!nullToAbsent || startDateKey != null) {
      map['start_date_key'] = Variable<String>(startDateKey);
    }
    if (!nullToAbsent || endDateKey != null) {
      map['end_date_key'] = Variable<String>(endDateKey);
    }
    if (!nullToAbsent || notes != null) {
      map['notes'] = Variable<String>(notes);
    }
    map['is_archived'] = Variable<bool>(isArchived);
    map['created_at'] = Variable<DateTime>(createdAt);
    return map;
  }

  MedicationItemsCompanion toCompanion(bool nullToAbsent) {
    return MedicationItemsCompanion(
      id: Value(id),
      name: Value(name),
      dosage:
          dosage == null && nullToAbsent ? const Value.absent() : Value(dosage),
      scheduleTimesCsv: Value(scheduleTimesCsv),
      daysOfWeekCsv: Value(daysOfWeekCsv),
      reminderEnabled: Value(reminderEnabled),
      reminderMinutesBefore: Value(reminderMinutesBefore),
      isTemporary: Value(isTemporary),
      startDateKey: startDateKey == null && nullToAbsent
          ? const Value.absent()
          : Value(startDateKey),
      endDateKey: endDateKey == null && nullToAbsent
          ? const Value.absent()
          : Value(endDateKey),
      notes:
          notes == null && nullToAbsent ? const Value.absent() : Value(notes),
      isArchived: Value(isArchived),
      createdAt: Value(createdAt),
    );
  }

  factory MedicationItem.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return MedicationItem(
      id: serializer.fromJson<int>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      dosage: serializer.fromJson<String?>(json['dosage']),
      scheduleTimesCsv: serializer.fromJson<String>(json['scheduleTimesCsv']),
      daysOfWeekCsv: serializer.fromJson<String>(json['daysOfWeekCsv']),
      reminderEnabled: serializer.fromJson<bool>(json['reminderEnabled']),
      reminderMinutesBefore:
          serializer.fromJson<int>(json['reminderMinutesBefore']),
      isTemporary: serializer.fromJson<bool>(json['isTemporary']),
      startDateKey: serializer.fromJson<String?>(json['startDateKey']),
      endDateKey: serializer.fromJson<String?>(json['endDateKey']),
      notes: serializer.fromJson<String?>(json['notes']),
      isArchived: serializer.fromJson<bool>(json['isArchived']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'name': serializer.toJson<String>(name),
      'dosage': serializer.toJson<String?>(dosage),
      'scheduleTimesCsv': serializer.toJson<String>(scheduleTimesCsv),
      'daysOfWeekCsv': serializer.toJson<String>(daysOfWeekCsv),
      'reminderEnabled': serializer.toJson<bool>(reminderEnabled),
      'reminderMinutesBefore': serializer.toJson<int>(reminderMinutesBefore),
      'isTemporary': serializer.toJson<bool>(isTemporary),
      'startDateKey': serializer.toJson<String?>(startDateKey),
      'endDateKey': serializer.toJson<String?>(endDateKey),
      'notes': serializer.toJson<String?>(notes),
      'isArchived': serializer.toJson<bool>(isArchived),
      'createdAt': serializer.toJson<DateTime>(createdAt),
    };
  }

  MedicationItem copyWith(
          {int? id,
          String? name,
          Value<String?> dosage = const Value.absent(),
          String? scheduleTimesCsv,
          String? daysOfWeekCsv,
          bool? reminderEnabled,
          int? reminderMinutesBefore,
          bool? isTemporary,
          Value<String?> startDateKey = const Value.absent(),
          Value<String?> endDateKey = const Value.absent(),
          Value<String?> notes = const Value.absent(),
          bool? isArchived,
          DateTime? createdAt}) =>
      MedicationItem(
        id: id ?? this.id,
        name: name ?? this.name,
        dosage: dosage.present ? dosage.value : this.dosage,
        scheduleTimesCsv: scheduleTimesCsv ?? this.scheduleTimesCsv,
        daysOfWeekCsv: daysOfWeekCsv ?? this.daysOfWeekCsv,
        reminderEnabled: reminderEnabled ?? this.reminderEnabled,
        reminderMinutesBefore:
            reminderMinutesBefore ?? this.reminderMinutesBefore,
        isTemporary: isTemporary ?? this.isTemporary,
        startDateKey:
            startDateKey.present ? startDateKey.value : this.startDateKey,
        endDateKey: endDateKey.present ? endDateKey.value : this.endDateKey,
        notes: notes.present ? notes.value : this.notes,
        isArchived: isArchived ?? this.isArchived,
        createdAt: createdAt ?? this.createdAt,
      );
  MedicationItem copyWithCompanion(MedicationItemsCompanion data) {
    return MedicationItem(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      dosage: data.dosage.present ? data.dosage.value : this.dosage,
      scheduleTimesCsv: data.scheduleTimesCsv.present
          ? data.scheduleTimesCsv.value
          : this.scheduleTimesCsv,
      daysOfWeekCsv: data.daysOfWeekCsv.present
          ? data.daysOfWeekCsv.value
          : this.daysOfWeekCsv,
      reminderEnabled: data.reminderEnabled.present
          ? data.reminderEnabled.value
          : this.reminderEnabled,
      reminderMinutesBefore: data.reminderMinutesBefore.present
          ? data.reminderMinutesBefore.value
          : this.reminderMinutesBefore,
      isTemporary:
          data.isTemporary.present ? data.isTemporary.value : this.isTemporary,
      startDateKey: data.startDateKey.present
          ? data.startDateKey.value
          : this.startDateKey,
      endDateKey:
          data.endDateKey.present ? data.endDateKey.value : this.endDateKey,
      notes: data.notes.present ? data.notes.value : this.notes,
      isArchived:
          data.isArchived.present ? data.isArchived.value : this.isArchived,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('MedicationItem(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('dosage: $dosage, ')
          ..write('scheduleTimesCsv: $scheduleTimesCsv, ')
          ..write('daysOfWeekCsv: $daysOfWeekCsv, ')
          ..write('reminderEnabled: $reminderEnabled, ')
          ..write('reminderMinutesBefore: $reminderMinutesBefore, ')
          ..write('isTemporary: $isTemporary, ')
          ..write('startDateKey: $startDateKey, ')
          ..write('endDateKey: $endDateKey, ')
          ..write('notes: $notes, ')
          ..write('isArchived: $isArchived, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
      id,
      name,
      dosage,
      scheduleTimesCsv,
      daysOfWeekCsv,
      reminderEnabled,
      reminderMinutesBefore,
      isTemporary,
      startDateKey,
      endDateKey,
      notes,
      isArchived,
      createdAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is MedicationItem &&
          other.id == this.id &&
          other.name == this.name &&
          other.dosage == this.dosage &&
          other.scheduleTimesCsv == this.scheduleTimesCsv &&
          other.daysOfWeekCsv == this.daysOfWeekCsv &&
          other.reminderEnabled == this.reminderEnabled &&
          other.reminderMinutesBefore == this.reminderMinutesBefore &&
          other.isTemporary == this.isTemporary &&
          other.startDateKey == this.startDateKey &&
          other.endDateKey == this.endDateKey &&
          other.notes == this.notes &&
          other.isArchived == this.isArchived &&
          other.createdAt == this.createdAt);
}

class MedicationItemsCompanion extends UpdateCompanion<MedicationItem> {
  final Value<int> id;
  final Value<String> name;
  final Value<String?> dosage;
  final Value<String> scheduleTimesCsv;
  final Value<String> daysOfWeekCsv;
  final Value<bool> reminderEnabled;
  final Value<int> reminderMinutesBefore;
  final Value<bool> isTemporary;
  final Value<String?> startDateKey;
  final Value<String?> endDateKey;
  final Value<String?> notes;
  final Value<bool> isArchived;
  final Value<DateTime> createdAt;
  const MedicationItemsCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.dosage = const Value.absent(),
    this.scheduleTimesCsv = const Value.absent(),
    this.daysOfWeekCsv = const Value.absent(),
    this.reminderEnabled = const Value.absent(),
    this.reminderMinutesBefore = const Value.absent(),
    this.isTemporary = const Value.absent(),
    this.startDateKey = const Value.absent(),
    this.endDateKey = const Value.absent(),
    this.notes = const Value.absent(),
    this.isArchived = const Value.absent(),
    this.createdAt = const Value.absent(),
  });
  MedicationItemsCompanion.insert({
    this.id = const Value.absent(),
    required String name,
    this.dosage = const Value.absent(),
    this.scheduleTimesCsv = const Value.absent(),
    this.daysOfWeekCsv = const Value.absent(),
    this.reminderEnabled = const Value.absent(),
    this.reminderMinutesBefore = const Value.absent(),
    this.isTemporary = const Value.absent(),
    this.startDateKey = const Value.absent(),
    this.endDateKey = const Value.absent(),
    this.notes = const Value.absent(),
    this.isArchived = const Value.absent(),
    this.createdAt = const Value.absent(),
  }) : name = Value(name);
  static Insertable<MedicationItem> custom({
    Expression<int>? id,
    Expression<String>? name,
    Expression<String>? dosage,
    Expression<String>? scheduleTimesCsv,
    Expression<String>? daysOfWeekCsv,
    Expression<bool>? reminderEnabled,
    Expression<int>? reminderMinutesBefore,
    Expression<bool>? isTemporary,
    Expression<String>? startDateKey,
    Expression<String>? endDateKey,
    Expression<String>? notes,
    Expression<bool>? isArchived,
    Expression<DateTime>? createdAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (dosage != null) 'dosage': dosage,
      if (scheduleTimesCsv != null) 'schedule_times_csv': scheduleTimesCsv,
      if (daysOfWeekCsv != null) 'days_of_week_csv': daysOfWeekCsv,
      if (reminderEnabled != null) 'reminder_enabled': reminderEnabled,
      if (reminderMinutesBefore != null)
        'reminder_minutes_before': reminderMinutesBefore,
      if (isTemporary != null) 'is_temporary': isTemporary,
      if (startDateKey != null) 'start_date_key': startDateKey,
      if (endDateKey != null) 'end_date_key': endDateKey,
      if (notes != null) 'notes': notes,
      if (isArchived != null) 'is_archived': isArchived,
      if (createdAt != null) 'created_at': createdAt,
    });
  }

  MedicationItemsCompanion copyWith(
      {Value<int>? id,
      Value<String>? name,
      Value<String?>? dosage,
      Value<String>? scheduleTimesCsv,
      Value<String>? daysOfWeekCsv,
      Value<bool>? reminderEnabled,
      Value<int>? reminderMinutesBefore,
      Value<bool>? isTemporary,
      Value<String?>? startDateKey,
      Value<String?>? endDateKey,
      Value<String?>? notes,
      Value<bool>? isArchived,
      Value<DateTime>? createdAt}) {
    return MedicationItemsCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      dosage: dosage ?? this.dosage,
      scheduleTimesCsv: scheduleTimesCsv ?? this.scheduleTimesCsv,
      daysOfWeekCsv: daysOfWeekCsv ?? this.daysOfWeekCsv,
      reminderEnabled: reminderEnabled ?? this.reminderEnabled,
      reminderMinutesBefore:
          reminderMinutesBefore ?? this.reminderMinutesBefore,
      isTemporary: isTemporary ?? this.isTemporary,
      startDateKey: startDateKey ?? this.startDateKey,
      endDateKey: endDateKey ?? this.endDateKey,
      notes: notes ?? this.notes,
      isArchived: isArchived ?? this.isArchived,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (dosage.present) {
      map['dosage'] = Variable<String>(dosage.value);
    }
    if (scheduleTimesCsv.present) {
      map['schedule_times_csv'] = Variable<String>(scheduleTimesCsv.value);
    }
    if (daysOfWeekCsv.present) {
      map['days_of_week_csv'] = Variable<String>(daysOfWeekCsv.value);
    }
    if (reminderEnabled.present) {
      map['reminder_enabled'] = Variable<bool>(reminderEnabled.value);
    }
    if (reminderMinutesBefore.present) {
      map['reminder_minutes_before'] =
          Variable<int>(reminderMinutesBefore.value);
    }
    if (isTemporary.present) {
      map['is_temporary'] = Variable<bool>(isTemporary.value);
    }
    if (startDateKey.present) {
      map['start_date_key'] = Variable<String>(startDateKey.value);
    }
    if (endDateKey.present) {
      map['end_date_key'] = Variable<String>(endDateKey.value);
    }
    if (notes.present) {
      map['notes'] = Variable<String>(notes.value);
    }
    if (isArchived.present) {
      map['is_archived'] = Variable<bool>(isArchived.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('MedicationItemsCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('dosage: $dosage, ')
          ..write('scheduleTimesCsv: $scheduleTimesCsv, ')
          ..write('daysOfWeekCsv: $daysOfWeekCsv, ')
          ..write('reminderEnabled: $reminderEnabled, ')
          ..write('reminderMinutesBefore: $reminderMinutesBefore, ')
          ..write('isTemporary: $isTemporary, ')
          ..write('startDateKey: $startDateKey, ')
          ..write('endDateKey: $endDateKey, ')
          ..write('notes: $notes, ')
          ..write('isArchived: $isArchived, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }
}

class $MedicationLogsTable extends MedicationLogs
    with TableInfo<$MedicationLogsTable, MedicationLog> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $MedicationLogsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
      'id', aliasedName, false,
      hasAutoIncrement: true,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('PRIMARY KEY AUTOINCREMENT'));
  static const VerificationMeta _entryIdMeta =
      const VerificationMeta('entryId');
  @override
  late final GeneratedColumn<int> entryId = GeneratedColumn<int>(
      'entry_id', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: true,
      defaultConstraints: GeneratedColumn.constraintIsAlways(
          'REFERENCES daily_entries (id) ON DELETE CASCADE'));
  static const VerificationMeta _medicationIdMeta =
      const VerificationMeta('medicationId');
  @override
  late final GeneratedColumn<int> medicationId = GeneratedColumn<int>(
      'medication_id', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: true,
      defaultConstraints: GeneratedColumn.constraintIsAlways(
          'REFERENCES medication_items (id) ON DELETE CASCADE'));
  static const VerificationMeta _scheduledTimeMeta =
      const VerificationMeta('scheduledTime');
  @override
  late final GeneratedColumn<String> scheduledTime = GeneratedColumn<String>(
      'scheduled_time', aliasedName, false,
      additionalChecks:
          GeneratedColumn.checkTextLength(minTextLength: 5, maxTextLength: 5),
      type: DriftSqlType.string,
      requiredDuringInsert: true);
  static const VerificationMeta _takenAtMeta =
      const VerificationMeta('takenAt');
  @override
  late final GeneratedColumn<DateTime> takenAt = GeneratedColumn<DateTime>(
      'taken_at', aliasedName, false,
      type: DriftSqlType.dateTime,
      requiredDuringInsert: false,
      defaultValue: currentDateAndTime);
  @override
  List<GeneratedColumn> get $columns =>
      [id, entryId, medicationId, scheduledTime, takenAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'medication_logs';
  @override
  VerificationContext validateIntegrity(Insertable<MedicationLog> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('entry_id')) {
      context.handle(_entryIdMeta,
          entryId.isAcceptableOrUnknown(data['entry_id']!, _entryIdMeta));
    } else if (isInserting) {
      context.missing(_entryIdMeta);
    }
    if (data.containsKey('medication_id')) {
      context.handle(
          _medicationIdMeta,
          medicationId.isAcceptableOrUnknown(
              data['medication_id']!, _medicationIdMeta));
    } else if (isInserting) {
      context.missing(_medicationIdMeta);
    }
    if (data.containsKey('scheduled_time')) {
      context.handle(
          _scheduledTimeMeta,
          scheduledTime.isAcceptableOrUnknown(
              data['scheduled_time']!, _scheduledTimeMeta));
    } else if (isInserting) {
      context.missing(_scheduledTimeMeta);
    }
    if (data.containsKey('taken_at')) {
      context.handle(_takenAtMeta,
          takenAt.isAcceptableOrUnknown(data['taken_at']!, _takenAtMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  List<Set<GeneratedColumn>> get uniqueKeys => [
        {entryId, medicationId, scheduledTime},
      ];
  @override
  MedicationLog map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return MedicationLog(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}id'])!,
      entryId: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}entry_id'])!,
      medicationId: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}medication_id'])!,
      scheduledTime: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}scheduled_time'])!,
      takenAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}taken_at'])!,
    );
  }

  @override
  $MedicationLogsTable createAlias(String alias) {
    return $MedicationLogsTable(attachedDatabase, alias);
  }
}

class MedicationLog extends DataClass implements Insertable<MedicationLog> {
  final int id;
  final int entryId;
  final int medicationId;
  final String scheduledTime;
  final DateTime takenAt;
  const MedicationLog(
      {required this.id,
      required this.entryId,
      required this.medicationId,
      required this.scheduledTime,
      required this.takenAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['entry_id'] = Variable<int>(entryId);
    map['medication_id'] = Variable<int>(medicationId);
    map['scheduled_time'] = Variable<String>(scheduledTime);
    map['taken_at'] = Variable<DateTime>(takenAt);
    return map;
  }

  MedicationLogsCompanion toCompanion(bool nullToAbsent) {
    return MedicationLogsCompanion(
      id: Value(id),
      entryId: Value(entryId),
      medicationId: Value(medicationId),
      scheduledTime: Value(scheduledTime),
      takenAt: Value(takenAt),
    );
  }

  factory MedicationLog.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return MedicationLog(
      id: serializer.fromJson<int>(json['id']),
      entryId: serializer.fromJson<int>(json['entryId']),
      medicationId: serializer.fromJson<int>(json['medicationId']),
      scheduledTime: serializer.fromJson<String>(json['scheduledTime']),
      takenAt: serializer.fromJson<DateTime>(json['takenAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'entryId': serializer.toJson<int>(entryId),
      'medicationId': serializer.toJson<int>(medicationId),
      'scheduledTime': serializer.toJson<String>(scheduledTime),
      'takenAt': serializer.toJson<DateTime>(takenAt),
    };
  }

  MedicationLog copyWith(
          {int? id,
          int? entryId,
          int? medicationId,
          String? scheduledTime,
          DateTime? takenAt}) =>
      MedicationLog(
        id: id ?? this.id,
        entryId: entryId ?? this.entryId,
        medicationId: medicationId ?? this.medicationId,
        scheduledTime: scheduledTime ?? this.scheduledTime,
        takenAt: takenAt ?? this.takenAt,
      );
  MedicationLog copyWithCompanion(MedicationLogsCompanion data) {
    return MedicationLog(
      id: data.id.present ? data.id.value : this.id,
      entryId: data.entryId.present ? data.entryId.value : this.entryId,
      medicationId: data.medicationId.present
          ? data.medicationId.value
          : this.medicationId,
      scheduledTime: data.scheduledTime.present
          ? data.scheduledTime.value
          : this.scheduledTime,
      takenAt: data.takenAt.present ? data.takenAt.value : this.takenAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('MedicationLog(')
          ..write('id: $id, ')
          ..write('entryId: $entryId, ')
          ..write('medicationId: $medicationId, ')
          ..write('scheduledTime: $scheduledTime, ')
          ..write('takenAt: $takenAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, entryId, medicationId, scheduledTime, takenAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is MedicationLog &&
          other.id == this.id &&
          other.entryId == this.entryId &&
          other.medicationId == this.medicationId &&
          other.scheduledTime == this.scheduledTime &&
          other.takenAt == this.takenAt);
}

class MedicationLogsCompanion extends UpdateCompanion<MedicationLog> {
  final Value<int> id;
  final Value<int> entryId;
  final Value<int> medicationId;
  final Value<String> scheduledTime;
  final Value<DateTime> takenAt;
  const MedicationLogsCompanion({
    this.id = const Value.absent(),
    this.entryId = const Value.absent(),
    this.medicationId = const Value.absent(),
    this.scheduledTime = const Value.absent(),
    this.takenAt = const Value.absent(),
  });
  MedicationLogsCompanion.insert({
    this.id = const Value.absent(),
    required int entryId,
    required int medicationId,
    required String scheduledTime,
    this.takenAt = const Value.absent(),
  })  : entryId = Value(entryId),
        medicationId = Value(medicationId),
        scheduledTime = Value(scheduledTime);
  static Insertable<MedicationLog> custom({
    Expression<int>? id,
    Expression<int>? entryId,
    Expression<int>? medicationId,
    Expression<String>? scheduledTime,
    Expression<DateTime>? takenAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (entryId != null) 'entry_id': entryId,
      if (medicationId != null) 'medication_id': medicationId,
      if (scheduledTime != null) 'scheduled_time': scheduledTime,
      if (takenAt != null) 'taken_at': takenAt,
    });
  }

  MedicationLogsCompanion copyWith(
      {Value<int>? id,
      Value<int>? entryId,
      Value<int>? medicationId,
      Value<String>? scheduledTime,
      Value<DateTime>? takenAt}) {
    return MedicationLogsCompanion(
      id: id ?? this.id,
      entryId: entryId ?? this.entryId,
      medicationId: medicationId ?? this.medicationId,
      scheduledTime: scheduledTime ?? this.scheduledTime,
      takenAt: takenAt ?? this.takenAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (entryId.present) {
      map['entry_id'] = Variable<int>(entryId.value);
    }
    if (medicationId.present) {
      map['medication_id'] = Variable<int>(medicationId.value);
    }
    if (scheduledTime.present) {
      map['scheduled_time'] = Variable<String>(scheduledTime.value);
    }
    if (takenAt.present) {
      map['taken_at'] = Variable<DateTime>(takenAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('MedicationLogsCompanion(')
          ..write('id: $id, ')
          ..write('entryId: $entryId, ')
          ..write('medicationId: $medicationId, ')
          ..write('scheduledTime: $scheduledTime, ')
          ..write('takenAt: $takenAt')
          ..write(')'))
        .toString();
  }
}

class $CaffeineLogsTable extends CaffeineLogs
    with TableInfo<$CaffeineLogsTable, CaffeineLog> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CaffeineLogsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
      'id', aliasedName, false,
      hasAutoIncrement: true,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('PRIMARY KEY AUTOINCREMENT'));
  static const VerificationMeta _entryIdMeta =
      const VerificationMeta('entryId');
  @override
  late final GeneratedColumn<int> entryId = GeneratedColumn<int>(
      'entry_id', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: true,
      defaultConstraints: GeneratedColumn.constraintIsAlways(
          'REFERENCES daily_entries (id) ON DELETE CASCADE'));
  static const VerificationMeta _drinkTypeMeta =
      const VerificationMeta('drinkType');
  @override
  late final GeneratedColumn<String> drinkType = GeneratedColumn<String>(
      'drink_type', aliasedName, false,
      additionalChecks:
          GeneratedColumn.checkTextLength(minTextLength: 1, maxTextLength: 24),
      type: DriftSqlType.string,
      requiredDuringInsert: true);
  static const VerificationMeta _caffeineMgMeta =
      const VerificationMeta('caffeineMg');
  @override
  late final GeneratedColumn<int> caffeineMg = GeneratedColumn<int>(
      'caffeine_mg', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  static const VerificationMeta _timeOfDayMeta =
      const VerificationMeta('timeOfDay');
  @override
  late final GeneratedColumn<String> timeOfDay = GeneratedColumn<String>(
      'time_of_day', aliasedName, false,
      additionalChecks:
          GeneratedColumn.checkTextLength(minTextLength: 5, maxTextLength: 5),
      type: DriftSqlType.string,
      requiredDuringInsert: true);
  static const VerificationMeta _noteMeta = const VerificationMeta('note');
  @override
  late final GeneratedColumn<String> note = GeneratedColumn<String>(
      'note', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  @override
  List<GeneratedColumn> get $columns =>
      [id, entryId, drinkType, caffeineMg, timeOfDay, note];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'caffeine_logs';
  @override
  VerificationContext validateIntegrity(Insertable<CaffeineLog> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('entry_id')) {
      context.handle(_entryIdMeta,
          entryId.isAcceptableOrUnknown(data['entry_id']!, _entryIdMeta));
    } else if (isInserting) {
      context.missing(_entryIdMeta);
    }
    if (data.containsKey('drink_type')) {
      context.handle(_drinkTypeMeta,
          drinkType.isAcceptableOrUnknown(data['drink_type']!, _drinkTypeMeta));
    } else if (isInserting) {
      context.missing(_drinkTypeMeta);
    }
    if (data.containsKey('caffeine_mg')) {
      context.handle(
          _caffeineMgMeta,
          caffeineMg.isAcceptableOrUnknown(
              data['caffeine_mg']!, _caffeineMgMeta));
    } else if (isInserting) {
      context.missing(_caffeineMgMeta);
    }
    if (data.containsKey('time_of_day')) {
      context.handle(
          _timeOfDayMeta,
          timeOfDay.isAcceptableOrUnknown(
              data['time_of_day']!, _timeOfDayMeta));
    } else if (isInserting) {
      context.missing(_timeOfDayMeta);
    }
    if (data.containsKey('note')) {
      context.handle(
          _noteMeta, note.isAcceptableOrUnknown(data['note']!, _noteMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  CaffeineLog map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CaffeineLog(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}id'])!,
      entryId: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}entry_id'])!,
      drinkType: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}drink_type'])!,
      caffeineMg: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}caffeine_mg'])!,
      timeOfDay: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}time_of_day'])!,
      note: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}note']),
    );
  }

  @override
  $CaffeineLogsTable createAlias(String alias) {
    return $CaffeineLogsTable(attachedDatabase, alias);
  }
}

class CaffeineLog extends DataClass implements Insertable<CaffeineLog> {
  final int id;
  final int entryId;
  final String drinkType;
  final int caffeineMg;
  final String timeOfDay;
  final String? note;
  const CaffeineLog(
      {required this.id,
      required this.entryId,
      required this.drinkType,
      required this.caffeineMg,
      required this.timeOfDay,
      this.note});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['entry_id'] = Variable<int>(entryId);
    map['drink_type'] = Variable<String>(drinkType);
    map['caffeine_mg'] = Variable<int>(caffeineMg);
    map['time_of_day'] = Variable<String>(timeOfDay);
    if (!nullToAbsent || note != null) {
      map['note'] = Variable<String>(note);
    }
    return map;
  }

  CaffeineLogsCompanion toCompanion(bool nullToAbsent) {
    return CaffeineLogsCompanion(
      id: Value(id),
      entryId: Value(entryId),
      drinkType: Value(drinkType),
      caffeineMg: Value(caffeineMg),
      timeOfDay: Value(timeOfDay),
      note: note == null && nullToAbsent ? const Value.absent() : Value(note),
    );
  }

  factory CaffeineLog.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CaffeineLog(
      id: serializer.fromJson<int>(json['id']),
      entryId: serializer.fromJson<int>(json['entryId']),
      drinkType: serializer.fromJson<String>(json['drinkType']),
      caffeineMg: serializer.fromJson<int>(json['caffeineMg']),
      timeOfDay: serializer.fromJson<String>(json['timeOfDay']),
      note: serializer.fromJson<String?>(json['note']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'entryId': serializer.toJson<int>(entryId),
      'drinkType': serializer.toJson<String>(drinkType),
      'caffeineMg': serializer.toJson<int>(caffeineMg),
      'timeOfDay': serializer.toJson<String>(timeOfDay),
      'note': serializer.toJson<String?>(note),
    };
  }

  CaffeineLog copyWith(
          {int? id,
          int? entryId,
          String? drinkType,
          int? caffeineMg,
          String? timeOfDay,
          Value<String?> note = const Value.absent()}) =>
      CaffeineLog(
        id: id ?? this.id,
        entryId: entryId ?? this.entryId,
        drinkType: drinkType ?? this.drinkType,
        caffeineMg: caffeineMg ?? this.caffeineMg,
        timeOfDay: timeOfDay ?? this.timeOfDay,
        note: note.present ? note.value : this.note,
      );
  CaffeineLog copyWithCompanion(CaffeineLogsCompanion data) {
    return CaffeineLog(
      id: data.id.present ? data.id.value : this.id,
      entryId: data.entryId.present ? data.entryId.value : this.entryId,
      drinkType: data.drinkType.present ? data.drinkType.value : this.drinkType,
      caffeineMg:
          data.caffeineMg.present ? data.caffeineMg.value : this.caffeineMg,
      timeOfDay: data.timeOfDay.present ? data.timeOfDay.value : this.timeOfDay,
      note: data.note.present ? data.note.value : this.note,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CaffeineLog(')
          ..write('id: $id, ')
          ..write('entryId: $entryId, ')
          ..write('drinkType: $drinkType, ')
          ..write('caffeineMg: $caffeineMg, ')
          ..write('timeOfDay: $timeOfDay, ')
          ..write('note: $note')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, entryId, drinkType, caffeineMg, timeOfDay, note);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CaffeineLog &&
          other.id == this.id &&
          other.entryId == this.entryId &&
          other.drinkType == this.drinkType &&
          other.caffeineMg == this.caffeineMg &&
          other.timeOfDay == this.timeOfDay &&
          other.note == this.note);
}

class CaffeineLogsCompanion extends UpdateCompanion<CaffeineLog> {
  final Value<int> id;
  final Value<int> entryId;
  final Value<String> drinkType;
  final Value<int> caffeineMg;
  final Value<String> timeOfDay;
  final Value<String?> note;
  const CaffeineLogsCompanion({
    this.id = const Value.absent(),
    this.entryId = const Value.absent(),
    this.drinkType = const Value.absent(),
    this.caffeineMg = const Value.absent(),
    this.timeOfDay = const Value.absent(),
    this.note = const Value.absent(),
  });
  CaffeineLogsCompanion.insert({
    this.id = const Value.absent(),
    required int entryId,
    required String drinkType,
    required int caffeineMg,
    required String timeOfDay,
    this.note = const Value.absent(),
  })  : entryId = Value(entryId),
        drinkType = Value(drinkType),
        caffeineMg = Value(caffeineMg),
        timeOfDay = Value(timeOfDay);
  static Insertable<CaffeineLog> custom({
    Expression<int>? id,
    Expression<int>? entryId,
    Expression<String>? drinkType,
    Expression<int>? caffeineMg,
    Expression<String>? timeOfDay,
    Expression<String>? note,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (entryId != null) 'entry_id': entryId,
      if (drinkType != null) 'drink_type': drinkType,
      if (caffeineMg != null) 'caffeine_mg': caffeineMg,
      if (timeOfDay != null) 'time_of_day': timeOfDay,
      if (note != null) 'note': note,
    });
  }

  CaffeineLogsCompanion copyWith(
      {Value<int>? id,
      Value<int>? entryId,
      Value<String>? drinkType,
      Value<int>? caffeineMg,
      Value<String>? timeOfDay,
      Value<String?>? note}) {
    return CaffeineLogsCompanion(
      id: id ?? this.id,
      entryId: entryId ?? this.entryId,
      drinkType: drinkType ?? this.drinkType,
      caffeineMg: caffeineMg ?? this.caffeineMg,
      timeOfDay: timeOfDay ?? this.timeOfDay,
      note: note ?? this.note,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (entryId.present) {
      map['entry_id'] = Variable<int>(entryId.value);
    }
    if (drinkType.present) {
      map['drink_type'] = Variable<String>(drinkType.value);
    }
    if (caffeineMg.present) {
      map['caffeine_mg'] = Variable<int>(caffeineMg.value);
    }
    if (timeOfDay.present) {
      map['time_of_day'] = Variable<String>(timeOfDay.value);
    }
    if (note.present) {
      map['note'] = Variable<String>(note.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CaffeineLogsCompanion(')
          ..write('id: $id, ')
          ..write('entryId: $entryId, ')
          ..write('drinkType: $drinkType, ')
          ..write('caffeineMg: $caffeineMg, ')
          ..write('timeOfDay: $timeOfDay, ')
          ..write('note: $note')
          ..write(')'))
        .toString();
  }
}

class $InstalledModulesTable extends InstalledModules
    with TableInfo<$InstalledModulesTable, InstalledModule> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $InstalledModulesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
      'id', aliasedName, false,
      hasAutoIncrement: true,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('PRIMARY KEY AUTOINCREMENT'));
  static const VerificationMeta _moduleIdMeta =
      const VerificationMeta('moduleId');
  @override
  late final GeneratedColumn<String> moduleId = GeneratedColumn<String>(
      'module_id', aliasedName, false,
      additionalChecks:
          GeneratedColumn.checkTextLength(minTextLength: 2, maxTextLength: 64),
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      defaultConstraints: GeneratedColumn.constraintIsAlways('UNIQUE'));
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
      'name', aliasedName, false,
      additionalChecks:
          GeneratedColumn.checkTextLength(minTextLength: 1, maxTextLength: 80),
      type: DriftSqlType.string,
      requiredDuringInsert: true);
  static const VerificationMeta _versionMeta =
      const VerificationMeta('version');
  @override
  late final GeneratedColumn<String> version = GeneratedColumn<String>(
      'version', aliasedName, false,
      additionalChecks:
          GeneratedColumn.checkTextLength(minTextLength: 1, maxTextLength: 32),
      type: DriftSqlType.string,
      requiredDuringInsert: true);
  static const VerificationMeta _authorMeta = const VerificationMeta('author');
  @override
  late final GeneratedColumn<String> author = GeneratedColumn<String>(
      'author', aliasedName, false,
      additionalChecks:
          GeneratedColumn.checkTextLength(minTextLength: 1, maxTextLength: 80),
      type: DriftSqlType.string,
      requiredDuringInsert: true);
  static const VerificationMeta _descriptionMeta =
      const VerificationMeta('description');
  @override
  late final GeneratedColumn<String> description = GeneratedColumn<String>(
      'description', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _isEnabledMeta =
      const VerificationMeta('isEnabled');
  @override
  late final GeneratedColumn<bool> isEnabled = GeneratedColumn<bool>(
      'is_enabled', aliasedName, false,
      type: DriftSqlType.bool,
      requiredDuringInsert: false,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('CHECK ("is_enabled" IN (0, 1))'),
      defaultValue: const Constant(true));
  static const VerificationMeta _payloadJsonMeta =
      const VerificationMeta('payloadJson');
  @override
  late final GeneratedColumn<String> payloadJson = GeneratedColumn<String>(
      'payload_json', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _installedAtMeta =
      const VerificationMeta('installedAt');
  @override
  late final GeneratedColumn<DateTime> installedAt = GeneratedColumn<DateTime>(
      'installed_at', aliasedName, false,
      type: DriftSqlType.dateTime,
      requiredDuringInsert: false,
      defaultValue: currentDateAndTime);
  static const VerificationMeta _updatedAtMeta =
      const VerificationMeta('updatedAt');
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
      'updated_at', aliasedName, false,
      type: DriftSqlType.dateTime,
      requiredDuringInsert: false,
      defaultValue: currentDateAndTime);
  @override
  List<GeneratedColumn> get $columns => [
        id,
        moduleId,
        name,
        version,
        author,
        description,
        isEnabled,
        payloadJson,
        installedAt,
        updatedAt
      ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'installed_modules';
  @override
  VerificationContext validateIntegrity(Insertable<InstalledModule> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('module_id')) {
      context.handle(_moduleIdMeta,
          moduleId.isAcceptableOrUnknown(data['module_id']!, _moduleIdMeta));
    } else if (isInserting) {
      context.missing(_moduleIdMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
          _nameMeta, name.isAcceptableOrUnknown(data['name']!, _nameMeta));
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('version')) {
      context.handle(_versionMeta,
          version.isAcceptableOrUnknown(data['version']!, _versionMeta));
    } else if (isInserting) {
      context.missing(_versionMeta);
    }
    if (data.containsKey('author')) {
      context.handle(_authorMeta,
          author.isAcceptableOrUnknown(data['author']!, _authorMeta));
    } else if (isInserting) {
      context.missing(_authorMeta);
    }
    if (data.containsKey('description')) {
      context.handle(
          _descriptionMeta,
          description.isAcceptableOrUnknown(
              data['description']!, _descriptionMeta));
    }
    if (data.containsKey('is_enabled')) {
      context.handle(_isEnabledMeta,
          isEnabled.isAcceptableOrUnknown(data['is_enabled']!, _isEnabledMeta));
    }
    if (data.containsKey('payload_json')) {
      context.handle(
          _payloadJsonMeta,
          payloadJson.isAcceptableOrUnknown(
              data['payload_json']!, _payloadJsonMeta));
    } else if (isInserting) {
      context.missing(_payloadJsonMeta);
    }
    if (data.containsKey('installed_at')) {
      context.handle(
          _installedAtMeta,
          installedAt.isAcceptableOrUnknown(
              data['installed_at']!, _installedAtMeta));
    }
    if (data.containsKey('updated_at')) {
      context.handle(_updatedAtMeta,
          updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  InstalledModule map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return InstalledModule(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}id'])!,
      moduleId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}module_id'])!,
      name: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}name'])!,
      version: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}version'])!,
      author: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}author'])!,
      description: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}description']),
      isEnabled: attachedDatabase.typeMapping
          .read(DriftSqlType.bool, data['${effectivePrefix}is_enabled'])!,
      payloadJson: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}payload_json'])!,
      installedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}installed_at'])!,
      updatedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}updated_at'])!,
    );
  }

  @override
  $InstalledModulesTable createAlias(String alias) {
    return $InstalledModulesTable(attachedDatabase, alias);
  }
}

class InstalledModule extends DataClass implements Insertable<InstalledModule> {
  final int id;
  final String moduleId;
  final String name;
  final String version;
  final String author;
  final String? description;
  final bool isEnabled;
  final String payloadJson;
  final DateTime installedAt;
  final DateTime updatedAt;
  const InstalledModule(
      {required this.id,
      required this.moduleId,
      required this.name,
      required this.version,
      required this.author,
      this.description,
      required this.isEnabled,
      required this.payloadJson,
      required this.installedAt,
      required this.updatedAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['module_id'] = Variable<String>(moduleId);
    map['name'] = Variable<String>(name);
    map['version'] = Variable<String>(version);
    map['author'] = Variable<String>(author);
    if (!nullToAbsent || description != null) {
      map['description'] = Variable<String>(description);
    }
    map['is_enabled'] = Variable<bool>(isEnabled);
    map['payload_json'] = Variable<String>(payloadJson);
    map['installed_at'] = Variable<DateTime>(installedAt);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  InstalledModulesCompanion toCompanion(bool nullToAbsent) {
    return InstalledModulesCompanion(
      id: Value(id),
      moduleId: Value(moduleId),
      name: Value(name),
      version: Value(version),
      author: Value(author),
      description: description == null && nullToAbsent
          ? const Value.absent()
          : Value(description),
      isEnabled: Value(isEnabled),
      payloadJson: Value(payloadJson),
      installedAt: Value(installedAt),
      updatedAt: Value(updatedAt),
    );
  }

  factory InstalledModule.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return InstalledModule(
      id: serializer.fromJson<int>(json['id']),
      moduleId: serializer.fromJson<String>(json['moduleId']),
      name: serializer.fromJson<String>(json['name']),
      version: serializer.fromJson<String>(json['version']),
      author: serializer.fromJson<String>(json['author']),
      description: serializer.fromJson<String?>(json['description']),
      isEnabled: serializer.fromJson<bool>(json['isEnabled']),
      payloadJson: serializer.fromJson<String>(json['payloadJson']),
      installedAt: serializer.fromJson<DateTime>(json['installedAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'moduleId': serializer.toJson<String>(moduleId),
      'name': serializer.toJson<String>(name),
      'version': serializer.toJson<String>(version),
      'author': serializer.toJson<String>(author),
      'description': serializer.toJson<String?>(description),
      'isEnabled': serializer.toJson<bool>(isEnabled),
      'payloadJson': serializer.toJson<String>(payloadJson),
      'installedAt': serializer.toJson<DateTime>(installedAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  InstalledModule copyWith(
          {int? id,
          String? moduleId,
          String? name,
          String? version,
          String? author,
          Value<String?> description = const Value.absent(),
          bool? isEnabled,
          String? payloadJson,
          DateTime? installedAt,
          DateTime? updatedAt}) =>
      InstalledModule(
        id: id ?? this.id,
        moduleId: moduleId ?? this.moduleId,
        name: name ?? this.name,
        version: version ?? this.version,
        author: author ?? this.author,
        description: description.present ? description.value : this.description,
        isEnabled: isEnabled ?? this.isEnabled,
        payloadJson: payloadJson ?? this.payloadJson,
        installedAt: installedAt ?? this.installedAt,
        updatedAt: updatedAt ?? this.updatedAt,
      );
  InstalledModule copyWithCompanion(InstalledModulesCompanion data) {
    return InstalledModule(
      id: data.id.present ? data.id.value : this.id,
      moduleId: data.moduleId.present ? data.moduleId.value : this.moduleId,
      name: data.name.present ? data.name.value : this.name,
      version: data.version.present ? data.version.value : this.version,
      author: data.author.present ? data.author.value : this.author,
      description:
          data.description.present ? data.description.value : this.description,
      isEnabled: data.isEnabled.present ? data.isEnabled.value : this.isEnabled,
      payloadJson:
          data.payloadJson.present ? data.payloadJson.value : this.payloadJson,
      installedAt:
          data.installedAt.present ? data.installedAt.value : this.installedAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('InstalledModule(')
          ..write('id: $id, ')
          ..write('moduleId: $moduleId, ')
          ..write('name: $name, ')
          ..write('version: $version, ')
          ..write('author: $author, ')
          ..write('description: $description, ')
          ..write('isEnabled: $isEnabled, ')
          ..write('payloadJson: $payloadJson, ')
          ..write('installedAt: $installedAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, moduleId, name, version, author,
      description, isEnabled, payloadJson, installedAt, updatedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is InstalledModule &&
          other.id == this.id &&
          other.moduleId == this.moduleId &&
          other.name == this.name &&
          other.version == this.version &&
          other.author == this.author &&
          other.description == this.description &&
          other.isEnabled == this.isEnabled &&
          other.payloadJson == this.payloadJson &&
          other.installedAt == this.installedAt &&
          other.updatedAt == this.updatedAt);
}

class InstalledModulesCompanion extends UpdateCompanion<InstalledModule> {
  final Value<int> id;
  final Value<String> moduleId;
  final Value<String> name;
  final Value<String> version;
  final Value<String> author;
  final Value<String?> description;
  final Value<bool> isEnabled;
  final Value<String> payloadJson;
  final Value<DateTime> installedAt;
  final Value<DateTime> updatedAt;
  const InstalledModulesCompanion({
    this.id = const Value.absent(),
    this.moduleId = const Value.absent(),
    this.name = const Value.absent(),
    this.version = const Value.absent(),
    this.author = const Value.absent(),
    this.description = const Value.absent(),
    this.isEnabled = const Value.absent(),
    this.payloadJson = const Value.absent(),
    this.installedAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
  });
  InstalledModulesCompanion.insert({
    this.id = const Value.absent(),
    required String moduleId,
    required String name,
    required String version,
    required String author,
    this.description = const Value.absent(),
    this.isEnabled = const Value.absent(),
    required String payloadJson,
    this.installedAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
  })  : moduleId = Value(moduleId),
        name = Value(name),
        version = Value(version),
        author = Value(author),
        payloadJson = Value(payloadJson);
  static Insertable<InstalledModule> custom({
    Expression<int>? id,
    Expression<String>? moduleId,
    Expression<String>? name,
    Expression<String>? version,
    Expression<String>? author,
    Expression<String>? description,
    Expression<bool>? isEnabled,
    Expression<String>? payloadJson,
    Expression<DateTime>? installedAt,
    Expression<DateTime>? updatedAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (moduleId != null) 'module_id': moduleId,
      if (name != null) 'name': name,
      if (version != null) 'version': version,
      if (author != null) 'author': author,
      if (description != null) 'description': description,
      if (isEnabled != null) 'is_enabled': isEnabled,
      if (payloadJson != null) 'payload_json': payloadJson,
      if (installedAt != null) 'installed_at': installedAt,
      if (updatedAt != null) 'updated_at': updatedAt,
    });
  }

  InstalledModulesCompanion copyWith(
      {Value<int>? id,
      Value<String>? moduleId,
      Value<String>? name,
      Value<String>? version,
      Value<String>? author,
      Value<String?>? description,
      Value<bool>? isEnabled,
      Value<String>? payloadJson,
      Value<DateTime>? installedAt,
      Value<DateTime>? updatedAt}) {
    return InstalledModulesCompanion(
      id: id ?? this.id,
      moduleId: moduleId ?? this.moduleId,
      name: name ?? this.name,
      version: version ?? this.version,
      author: author ?? this.author,
      description: description ?? this.description,
      isEnabled: isEnabled ?? this.isEnabled,
      payloadJson: payloadJson ?? this.payloadJson,
      installedAt: installedAt ?? this.installedAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (moduleId.present) {
      map['module_id'] = Variable<String>(moduleId.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (version.present) {
      map['version'] = Variable<String>(version.value);
    }
    if (author.present) {
      map['author'] = Variable<String>(author.value);
    }
    if (description.present) {
      map['description'] = Variable<String>(description.value);
    }
    if (isEnabled.present) {
      map['is_enabled'] = Variable<bool>(isEnabled.value);
    }
    if (payloadJson.present) {
      map['payload_json'] = Variable<String>(payloadJson.value);
    }
    if (installedAt.present) {
      map['installed_at'] = Variable<DateTime>(installedAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('InstalledModulesCompanion(')
          ..write('id: $id, ')
          ..write('moduleId: $moduleId, ')
          ..write('name: $name, ')
          ..write('version: $version, ')
          ..write('author: $author, ')
          ..write('description: $description, ')
          ..write('isEnabled: $isEnabled, ')
          ..write('payloadJson: $payloadJson, ')
          ..write('installedAt: $installedAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $DailyEntriesTable dailyEntries = $DailyEntriesTable(this);
  late final $ActivityLogsTable activityLogs = $ActivityLogsTable(this);
  late final $HabitsTable habits = $HabitsTable(this);
  late final $HabitLogsTable habitLogs = $HabitLogsTable(this);
  late final $FoodItemsTable foodItems = $FoodItemsTable(this);
  late final $FoodLogsTable foodLogs = $FoodLogsTable(this);
  late final $BooksTable books = $BooksTable(this);
  late final $BookReadingLogsTable bookReadingLogs =
      $BookReadingLogsTable(this);
  late final $MedicationItemsTable medicationItems =
      $MedicationItemsTable(this);
  late final $MedicationLogsTable medicationLogs = $MedicationLogsTable(this);
  late final $CaffeineLogsTable caffeineLogs = $CaffeineLogsTable(this);
  late final $InstalledModulesTable installedModules =
      $InstalledModulesTable(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
        dailyEntries,
        activityLogs,
        habits,
        habitLogs,
        foodItems,
        foodLogs,
        books,
        bookReadingLogs,
        medicationItems,
        medicationLogs,
        caffeineLogs,
        installedModules
      ];
  @override
  StreamQueryUpdateRules get streamUpdateRules => const StreamQueryUpdateRules(
        [
          WritePropagation(
            on: TableUpdateQuery.onTableName('daily_entries',
                limitUpdateKind: UpdateKind.delete),
            result: [
              TableUpdate('activity_logs', kind: UpdateKind.delete),
            ],
          ),
          WritePropagation(
            on: TableUpdateQuery.onTableName('daily_entries',
                limitUpdateKind: UpdateKind.delete),
            result: [
              TableUpdate('habit_logs', kind: UpdateKind.delete),
            ],
          ),
          WritePropagation(
            on: TableUpdateQuery.onTableName('habits',
                limitUpdateKind: UpdateKind.delete),
            result: [
              TableUpdate('habit_logs', kind: UpdateKind.delete),
            ],
          ),
          WritePropagation(
            on: TableUpdateQuery.onTableName('daily_entries',
                limitUpdateKind: UpdateKind.delete),
            result: [
              TableUpdate('food_logs', kind: UpdateKind.delete),
            ],
          ),
          WritePropagation(
            on: TableUpdateQuery.onTableName('food_items',
                limitUpdateKind: UpdateKind.delete),
            result: [
              TableUpdate('food_logs', kind: UpdateKind.update),
            ],
          ),
          WritePropagation(
            on: TableUpdateQuery.onTableName('daily_entries',
                limitUpdateKind: UpdateKind.delete),
            result: [
              TableUpdate('book_reading_logs', kind: UpdateKind.delete),
            ],
          ),
          WritePropagation(
            on: TableUpdateQuery.onTableName('books',
                limitUpdateKind: UpdateKind.delete),
            result: [
              TableUpdate('book_reading_logs', kind: UpdateKind.delete),
            ],
          ),
          WritePropagation(
            on: TableUpdateQuery.onTableName('daily_entries',
                limitUpdateKind: UpdateKind.delete),
            result: [
              TableUpdate('medication_logs', kind: UpdateKind.delete),
            ],
          ),
          WritePropagation(
            on: TableUpdateQuery.onTableName('medication_items',
                limitUpdateKind: UpdateKind.delete),
            result: [
              TableUpdate('medication_logs', kind: UpdateKind.delete),
            ],
          ),
          WritePropagation(
            on: TableUpdateQuery.onTableName('daily_entries',
                limitUpdateKind: UpdateKind.delete),
            result: [
              TableUpdate('caffeine_logs', kind: UpdateKind.delete),
            ],
          ),
        ],
      );
}

typedef $$DailyEntriesTableCreateCompanionBuilder = DailyEntriesCompanion
    Function({
  Value<int> id,
  required String dateKey,
  Value<double?> weightKg,
  Value<double?> heightCm,
  Value<int?> sleepMinutes,
  Value<int?> sleepQuality,
  Value<int?> hydrationMl,
  Value<int?> steps,
  Value<int?> screenTimeMinutes,
  Value<int?> pulseBpm,
  Value<int?> moodScore,
  Value<String?> notes,
  Value<String?> dayTagsCsv,
  Value<DateTime> createdAt,
  Value<DateTime> updatedAt,
});
typedef $$DailyEntriesTableUpdateCompanionBuilder = DailyEntriesCompanion
    Function({
  Value<int> id,
  Value<String> dateKey,
  Value<double?> weightKg,
  Value<double?> heightCm,
  Value<int?> sleepMinutes,
  Value<int?> sleepQuality,
  Value<int?> hydrationMl,
  Value<int?> steps,
  Value<int?> screenTimeMinutes,
  Value<int?> pulseBpm,
  Value<int?> moodScore,
  Value<String?> notes,
  Value<String?> dayTagsCsv,
  Value<DateTime> createdAt,
  Value<DateTime> updatedAt,
});

final class $$DailyEntriesTableReferences
    extends BaseReferences<_$AppDatabase, $DailyEntriesTable, DailyEntry> {
  $$DailyEntriesTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<$ActivityLogsTable, List<ActivityLog>>
      _activityLogsRefsTable(_$AppDatabase db) =>
          MultiTypedResultKey.fromTable(db.activityLogs,
              aliasName: 'daily_entries__id__activity_logs__entry_id');

  $$ActivityLogsTableProcessedTableManager get activityLogsRefs {
    final manager = $$ActivityLogsTableTableManager($_db, $_db.activityLogs)
        .filter((f) => f.entryId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_activityLogsRefsTable($_db));
    return ProcessedTableManager(
        manager.$state.copyWith(prefetchedData: cache));
  }

  static MultiTypedResultKey<$HabitLogsTable, List<HabitLog>>
      _habitLogsRefsTable(_$AppDatabase db) =>
          MultiTypedResultKey.fromTable(db.habitLogs,
              aliasName: 'daily_entries__id__habit_logs__entry_id');

  $$HabitLogsTableProcessedTableManager get habitLogsRefs {
    final manager = $$HabitLogsTableTableManager($_db, $_db.habitLogs)
        .filter((f) => f.entryId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_habitLogsRefsTable($_db));
    return ProcessedTableManager(
        manager.$state.copyWith(prefetchedData: cache));
  }

  static MultiTypedResultKey<$FoodLogsTable, List<FoodLog>> _foodLogsRefsTable(
          _$AppDatabase db) =>
      MultiTypedResultKey.fromTable(db.foodLogs,
          aliasName: 'daily_entries__id__food_logs__entry_id');

  $$FoodLogsTableProcessedTableManager get foodLogsRefs {
    final manager = $$FoodLogsTableTableManager($_db, $_db.foodLogs)
        .filter((f) => f.entryId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_foodLogsRefsTable($_db));
    return ProcessedTableManager(
        manager.$state.copyWith(prefetchedData: cache));
  }

  static MultiTypedResultKey<$BookReadingLogsTable, List<BookReadingLog>>
      _bookReadingLogsRefsTable(_$AppDatabase db) =>
          MultiTypedResultKey.fromTable(db.bookReadingLogs,
              aliasName: 'daily_entries__id__book_reading_logs__entry_id');

  $$BookReadingLogsTableProcessedTableManager get bookReadingLogsRefs {
    final manager =
        $$BookReadingLogsTableTableManager($_db, $_db.bookReadingLogs)
            .filter((f) => f.entryId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache =
        $_typedResult.readTableOrNull(_bookReadingLogsRefsTable($_db));
    return ProcessedTableManager(
        manager.$state.copyWith(prefetchedData: cache));
  }

  static MultiTypedResultKey<$MedicationLogsTable, List<MedicationLog>>
      _medicationLogsRefsTable(_$AppDatabase db) =>
          MultiTypedResultKey.fromTable(db.medicationLogs,
              aliasName: 'daily_entries__id__medication_logs__entry_id');

  $$MedicationLogsTableProcessedTableManager get medicationLogsRefs {
    final manager = $$MedicationLogsTableTableManager($_db, $_db.medicationLogs)
        .filter((f) => f.entryId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_medicationLogsRefsTable($_db));
    return ProcessedTableManager(
        manager.$state.copyWith(prefetchedData: cache));
  }

  static MultiTypedResultKey<$CaffeineLogsTable, List<CaffeineLog>>
      _caffeineLogsRefsTable(_$AppDatabase db) =>
          MultiTypedResultKey.fromTable(db.caffeineLogs,
              aliasName: 'daily_entries__id__caffeine_logs__entry_id');

  $$CaffeineLogsTableProcessedTableManager get caffeineLogsRefs {
    final manager = $$CaffeineLogsTableTableManager($_db, $_db.caffeineLogs)
        .filter((f) => f.entryId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_caffeineLogsRefsTable($_db));
    return ProcessedTableManager(
        manager.$state.copyWith(prefetchedData: cache));
  }
}

class $$DailyEntriesTableFilterComposer
    extends Composer<_$AppDatabase, $DailyEntriesTable> {
  $$DailyEntriesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get dateKey => $composableBuilder(
      column: $table.dateKey, builder: (column) => ColumnFilters(column));

  ColumnFilters<double> get weightKg => $composableBuilder(
      column: $table.weightKg, builder: (column) => ColumnFilters(column));

  ColumnFilters<double> get heightCm => $composableBuilder(
      column: $table.heightCm, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get sleepMinutes => $composableBuilder(
      column: $table.sleepMinutes, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get sleepQuality => $composableBuilder(
      column: $table.sleepQuality, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get hydrationMl => $composableBuilder(
      column: $table.hydrationMl, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get steps => $composableBuilder(
      column: $table.steps, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get screenTimeMinutes => $composableBuilder(
      column: $table.screenTimeMinutes,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get pulseBpm => $composableBuilder(
      column: $table.pulseBpm, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get moodScore => $composableBuilder(
      column: $table.moodScore, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get notes => $composableBuilder(
      column: $table.notes, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get dayTagsCsv => $composableBuilder(
      column: $table.dayTagsCsv, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
      column: $table.updatedAt, builder: (column) => ColumnFilters(column));

  Expression<bool> activityLogsRefs(
      Expression<bool> Function($$ActivityLogsTableFilterComposer f) f) {
    final $$ActivityLogsTableFilterComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.id,
        referencedTable: $db.activityLogs,
        getReferencedColumn: (t) => t.entryId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$ActivityLogsTableFilterComposer(
              $db: $db,
              $table: $db.activityLogs,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return f(composer);
  }

  Expression<bool> habitLogsRefs(
      Expression<bool> Function($$HabitLogsTableFilterComposer f) f) {
    final $$HabitLogsTableFilterComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.id,
        referencedTable: $db.habitLogs,
        getReferencedColumn: (t) => t.entryId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$HabitLogsTableFilterComposer(
              $db: $db,
              $table: $db.habitLogs,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return f(composer);
  }

  Expression<bool> foodLogsRefs(
      Expression<bool> Function($$FoodLogsTableFilterComposer f) f) {
    final $$FoodLogsTableFilterComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.id,
        referencedTable: $db.foodLogs,
        getReferencedColumn: (t) => t.entryId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$FoodLogsTableFilterComposer(
              $db: $db,
              $table: $db.foodLogs,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return f(composer);
  }

  Expression<bool> bookReadingLogsRefs(
      Expression<bool> Function($$BookReadingLogsTableFilterComposer f) f) {
    final $$BookReadingLogsTableFilterComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.id,
        referencedTable: $db.bookReadingLogs,
        getReferencedColumn: (t) => t.entryId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$BookReadingLogsTableFilterComposer(
              $db: $db,
              $table: $db.bookReadingLogs,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return f(composer);
  }

  Expression<bool> medicationLogsRefs(
      Expression<bool> Function($$MedicationLogsTableFilterComposer f) f) {
    final $$MedicationLogsTableFilterComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.id,
        referencedTable: $db.medicationLogs,
        getReferencedColumn: (t) => t.entryId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$MedicationLogsTableFilterComposer(
              $db: $db,
              $table: $db.medicationLogs,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return f(composer);
  }

  Expression<bool> caffeineLogsRefs(
      Expression<bool> Function($$CaffeineLogsTableFilterComposer f) f) {
    final $$CaffeineLogsTableFilterComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.id,
        referencedTable: $db.caffeineLogs,
        getReferencedColumn: (t) => t.entryId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$CaffeineLogsTableFilterComposer(
              $db: $db,
              $table: $db.caffeineLogs,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return f(composer);
  }
}

class $$DailyEntriesTableOrderingComposer
    extends Composer<_$AppDatabase, $DailyEntriesTable> {
  $$DailyEntriesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get dateKey => $composableBuilder(
      column: $table.dateKey, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<double> get weightKg => $composableBuilder(
      column: $table.weightKg, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<double> get heightCm => $composableBuilder(
      column: $table.heightCm, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get sleepMinutes => $composableBuilder(
      column: $table.sleepMinutes,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get sleepQuality => $composableBuilder(
      column: $table.sleepQuality,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get hydrationMl => $composableBuilder(
      column: $table.hydrationMl, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get steps => $composableBuilder(
      column: $table.steps, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get screenTimeMinutes => $composableBuilder(
      column: $table.screenTimeMinutes,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get pulseBpm => $composableBuilder(
      column: $table.pulseBpm, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get moodScore => $composableBuilder(
      column: $table.moodScore, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get notes => $composableBuilder(
      column: $table.notes, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get dayTagsCsv => $composableBuilder(
      column: $table.dayTagsCsv, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
      column: $table.updatedAt, builder: (column) => ColumnOrderings(column));
}

class $$DailyEntriesTableAnnotationComposer
    extends Composer<_$AppDatabase, $DailyEntriesTable> {
  $$DailyEntriesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get dateKey =>
      $composableBuilder(column: $table.dateKey, builder: (column) => column);

  GeneratedColumn<double> get weightKg =>
      $composableBuilder(column: $table.weightKg, builder: (column) => column);

  GeneratedColumn<double> get heightCm =>
      $composableBuilder(column: $table.heightCm, builder: (column) => column);

  GeneratedColumn<int> get sleepMinutes => $composableBuilder(
      column: $table.sleepMinutes, builder: (column) => column);

  GeneratedColumn<int> get sleepQuality => $composableBuilder(
      column: $table.sleepQuality, builder: (column) => column);

  GeneratedColumn<int> get hydrationMl => $composableBuilder(
      column: $table.hydrationMl, builder: (column) => column);

  GeneratedColumn<int> get steps =>
      $composableBuilder(column: $table.steps, builder: (column) => column);

  GeneratedColumn<int> get screenTimeMinutes => $composableBuilder(
      column: $table.screenTimeMinutes, builder: (column) => column);

  GeneratedColumn<int> get pulseBpm =>
      $composableBuilder(column: $table.pulseBpm, builder: (column) => column);

  GeneratedColumn<int> get moodScore =>
      $composableBuilder(column: $table.moodScore, builder: (column) => column);

  GeneratedColumn<String> get notes =>
      $composableBuilder(column: $table.notes, builder: (column) => column);

  GeneratedColumn<String> get dayTagsCsv => $composableBuilder(
      column: $table.dayTagsCsv, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  Expression<T> activityLogsRefs<T extends Object>(
      Expression<T> Function($$ActivityLogsTableAnnotationComposer a) f) {
    final $$ActivityLogsTableAnnotationComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.id,
        referencedTable: $db.activityLogs,
        getReferencedColumn: (t) => t.entryId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$ActivityLogsTableAnnotationComposer(
              $db: $db,
              $table: $db.activityLogs,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return f(composer);
  }

  Expression<T> habitLogsRefs<T extends Object>(
      Expression<T> Function($$HabitLogsTableAnnotationComposer a) f) {
    final $$HabitLogsTableAnnotationComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.id,
        referencedTable: $db.habitLogs,
        getReferencedColumn: (t) => t.entryId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$HabitLogsTableAnnotationComposer(
              $db: $db,
              $table: $db.habitLogs,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return f(composer);
  }

  Expression<T> foodLogsRefs<T extends Object>(
      Expression<T> Function($$FoodLogsTableAnnotationComposer a) f) {
    final $$FoodLogsTableAnnotationComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.id,
        referencedTable: $db.foodLogs,
        getReferencedColumn: (t) => t.entryId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$FoodLogsTableAnnotationComposer(
              $db: $db,
              $table: $db.foodLogs,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return f(composer);
  }

  Expression<T> bookReadingLogsRefs<T extends Object>(
      Expression<T> Function($$BookReadingLogsTableAnnotationComposer a) f) {
    final $$BookReadingLogsTableAnnotationComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.id,
        referencedTable: $db.bookReadingLogs,
        getReferencedColumn: (t) => t.entryId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$BookReadingLogsTableAnnotationComposer(
              $db: $db,
              $table: $db.bookReadingLogs,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return f(composer);
  }

  Expression<T> medicationLogsRefs<T extends Object>(
      Expression<T> Function($$MedicationLogsTableAnnotationComposer a) f) {
    final $$MedicationLogsTableAnnotationComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.id,
        referencedTable: $db.medicationLogs,
        getReferencedColumn: (t) => t.entryId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$MedicationLogsTableAnnotationComposer(
              $db: $db,
              $table: $db.medicationLogs,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return f(composer);
  }

  Expression<T> caffeineLogsRefs<T extends Object>(
      Expression<T> Function($$CaffeineLogsTableAnnotationComposer a) f) {
    final $$CaffeineLogsTableAnnotationComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.id,
        referencedTable: $db.caffeineLogs,
        getReferencedColumn: (t) => t.entryId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$CaffeineLogsTableAnnotationComposer(
              $db: $db,
              $table: $db.caffeineLogs,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return f(composer);
  }
}

class $$DailyEntriesTableTableManager extends RootTableManager<
    _$AppDatabase,
    $DailyEntriesTable,
    DailyEntry,
    $$DailyEntriesTableFilterComposer,
    $$DailyEntriesTableOrderingComposer,
    $$DailyEntriesTableAnnotationComposer,
    $$DailyEntriesTableCreateCompanionBuilder,
    $$DailyEntriesTableUpdateCompanionBuilder,
    (DailyEntry, $$DailyEntriesTableReferences),
    DailyEntry,
    PrefetchHooks Function(
        {bool activityLogsRefs,
        bool habitLogsRefs,
        bool foodLogsRefs,
        bool bookReadingLogsRefs,
        bool medicationLogsRefs,
        bool caffeineLogsRefs})> {
  $$DailyEntriesTableTableManager(_$AppDatabase db, $DailyEntriesTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$DailyEntriesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$DailyEntriesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$DailyEntriesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<int> id = const Value.absent(),
            Value<String> dateKey = const Value.absent(),
            Value<double?> weightKg = const Value.absent(),
            Value<double?> heightCm = const Value.absent(),
            Value<int?> sleepMinutes = const Value.absent(),
            Value<int?> sleepQuality = const Value.absent(),
            Value<int?> hydrationMl = const Value.absent(),
            Value<int?> steps = const Value.absent(),
            Value<int?> screenTimeMinutes = const Value.absent(),
            Value<int?> pulseBpm = const Value.absent(),
            Value<int?> moodScore = const Value.absent(),
            Value<String?> notes = const Value.absent(),
            Value<String?> dayTagsCsv = const Value.absent(),
            Value<DateTime> createdAt = const Value.absent(),
            Value<DateTime> updatedAt = const Value.absent(),
          }) =>
              DailyEntriesCompanion(
            id: id,
            dateKey: dateKey,
            weightKg: weightKg,
            heightCm: heightCm,
            sleepMinutes: sleepMinutes,
            sleepQuality: sleepQuality,
            hydrationMl: hydrationMl,
            steps: steps,
            screenTimeMinutes: screenTimeMinutes,
            pulseBpm: pulseBpm,
            moodScore: moodScore,
            notes: notes,
            dayTagsCsv: dayTagsCsv,
            createdAt: createdAt,
            updatedAt: updatedAt,
          ),
          createCompanionCallback: ({
            Value<int> id = const Value.absent(),
            required String dateKey,
            Value<double?> weightKg = const Value.absent(),
            Value<double?> heightCm = const Value.absent(),
            Value<int?> sleepMinutes = const Value.absent(),
            Value<int?> sleepQuality = const Value.absent(),
            Value<int?> hydrationMl = const Value.absent(),
            Value<int?> steps = const Value.absent(),
            Value<int?> screenTimeMinutes = const Value.absent(),
            Value<int?> pulseBpm = const Value.absent(),
            Value<int?> moodScore = const Value.absent(),
            Value<String?> notes = const Value.absent(),
            Value<String?> dayTagsCsv = const Value.absent(),
            Value<DateTime> createdAt = const Value.absent(),
            Value<DateTime> updatedAt = const Value.absent(),
          }) =>
              DailyEntriesCompanion.insert(
            id: id,
            dateKey: dateKey,
            weightKg: weightKg,
            heightCm: heightCm,
            sleepMinutes: sleepMinutes,
            sleepQuality: sleepQuality,
            hydrationMl: hydrationMl,
            steps: steps,
            screenTimeMinutes: screenTimeMinutes,
            pulseBpm: pulseBpm,
            moodScore: moodScore,
            notes: notes,
            dayTagsCsv: dayTagsCsv,
            createdAt: createdAt,
            updatedAt: updatedAt,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (
                    e.readTable<$DailyEntriesTable, DailyEntry>(table),
                    $$DailyEntriesTableReferences(db, table, e)
                  ))
              .toList(),
          prefetchHooksCallback: (
              {activityLogsRefs = false,
              habitLogsRefs = false,
              foodLogsRefs = false,
              bookReadingLogsRefs = false,
              medicationLogsRefs = false,
              caffeineLogsRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [
                if (activityLogsRefs) db.activityLogs,
                if (habitLogsRefs) db.habitLogs,
                if (foodLogsRefs) db.foodLogs,
                if (bookReadingLogsRefs) db.bookReadingLogs,
                if (medicationLogsRefs) db.medicationLogs,
                if (caffeineLogsRefs) db.caffeineLogs
              ],
              addJoins: null,
              getPrefetchedDataCallback: (items) async {
                return [
                  if (activityLogsRefs)
                    await $_getPrefetchedDataByColumns<
                            DailyEntry,
                            $DailyEntriesTable,
                            ActivityLog,
                            $ActivityLogsTable>(
                        currentTable: table,
                        referencedTable: $$DailyEntriesTableReferences
                            ._activityLogsRefsTable(db),
                        managerFromTypedResult: (p0) =>
                            $$DailyEntriesTableReferences(db, table, p0)
                                .activityLogsRefs,
                        currentColumn: 'id',
                        referencedColumn: 'entry_id',
                        typedResults: items),
                  if (habitLogsRefs)
                    await $_getPrefetchedDataByColumns<DailyEntry,
                            $DailyEntriesTable, HabitLog, $HabitLogsTable>(
                        currentTable: table,
                        referencedTable: $$DailyEntriesTableReferences
                            ._habitLogsRefsTable(db),
                        managerFromTypedResult: (p0) =>
                            $$DailyEntriesTableReferences(db, table, p0)
                                .habitLogsRefs,
                        currentColumn: 'id',
                        referencedColumn: 'entry_id',
                        typedResults: items),
                  if (foodLogsRefs)
                    await $_getPrefetchedDataByColumns<DailyEntry,
                            $DailyEntriesTable, FoodLog, $FoodLogsTable>(
                        currentTable: table,
                        referencedTable: $$DailyEntriesTableReferences
                            ._foodLogsRefsTable(db),
                        managerFromTypedResult: (p0) =>
                            $$DailyEntriesTableReferences(db, table, p0)
                                .foodLogsRefs,
                        currentColumn: 'id',
                        referencedColumn: 'entry_id',
                        typedResults: items),
                  if (bookReadingLogsRefs)
                    await $_getPrefetchedDataByColumns<
                            DailyEntry,
                            $DailyEntriesTable,
                            BookReadingLog,
                            $BookReadingLogsTable>(
                        currentTable: table,
                        referencedTable: $$DailyEntriesTableReferences
                            ._bookReadingLogsRefsTable(db),
                        managerFromTypedResult: (p0) =>
                            $$DailyEntriesTableReferences(db, table, p0)
                                .bookReadingLogsRefs,
                        currentColumn: 'id',
                        referencedColumn: 'entry_id',
                        typedResults: items),
                  if (medicationLogsRefs)
                    await $_getPrefetchedDataByColumns<
                            DailyEntry,
                            $DailyEntriesTable,
                            MedicationLog,
                            $MedicationLogsTable>(
                        currentTable: table,
                        referencedTable: $$DailyEntriesTableReferences
                            ._medicationLogsRefsTable(db),
                        managerFromTypedResult: (p0) =>
                            $$DailyEntriesTableReferences(db, table, p0)
                                .medicationLogsRefs,
                        currentColumn: 'id',
                        referencedColumn: 'entry_id',
                        typedResults: items),
                  if (caffeineLogsRefs)
                    await $_getPrefetchedDataByColumns<
                            DailyEntry,
                            $DailyEntriesTable,
                            CaffeineLog,
                            $CaffeineLogsTable>(
                        currentTable: table,
                        referencedTable: $$DailyEntriesTableReferences
                            ._caffeineLogsRefsTable(db),
                        managerFromTypedResult: (p0) =>
                            $$DailyEntriesTableReferences(db, table, p0)
                                .caffeineLogsRefs,
                        currentColumn: 'id',
                        referencedColumn: 'entry_id',
                        typedResults: items)
                ];
              },
            );
          },
        ));
}

typedef $$DailyEntriesTableProcessedTableManager = ProcessedTableManager<
    _$AppDatabase,
    $DailyEntriesTable,
    DailyEntry,
    $$DailyEntriesTableFilterComposer,
    $$DailyEntriesTableOrderingComposer,
    $$DailyEntriesTableAnnotationComposer,
    $$DailyEntriesTableCreateCompanionBuilder,
    $$DailyEntriesTableUpdateCompanionBuilder,
    (DailyEntry, $$DailyEntriesTableReferences),
    DailyEntry,
    PrefetchHooks Function(
        {bool activityLogsRefs,
        bool habitLogsRefs,
        bool foodLogsRefs,
        bool bookReadingLogsRefs,
        bool medicationLogsRefs,
        bool caffeineLogsRefs})>;
typedef $$ActivityLogsTableCreateCompanionBuilder = ActivityLogsCompanion
    Function({
  Value<int> id,
  required int entryId,
  required String activityType,
  required int durationMinutes,
  Value<int?> intensity,
  Value<int?> estimatedCalories,
  Value<String?> note,
});
typedef $$ActivityLogsTableUpdateCompanionBuilder = ActivityLogsCompanion
    Function({
  Value<int> id,
  Value<int> entryId,
  Value<String> activityType,
  Value<int> durationMinutes,
  Value<int?> intensity,
  Value<int?> estimatedCalories,
  Value<String?> note,
});

final class $$ActivityLogsTableReferences
    extends BaseReferences<_$AppDatabase, $ActivityLogsTable, ActivityLog> {
  $$ActivityLogsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $DailyEntriesTable _entryIdTable(_$AppDatabase db) =>
      db.dailyEntries.createAlias('activity_logs__entry_id__daily_entries__id');

  $$DailyEntriesTableProcessedTableManager get entryId {
    final $_column = $_itemColumn<int>('entry_id')!;

    final manager = $$DailyEntriesTableTableManager($_db, $_db.dailyEntries)
        .filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_entryIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
        manager.$state.copyWith(prefetchedData: [item]));
  }
}

class $$ActivityLogsTableFilterComposer
    extends Composer<_$AppDatabase, $ActivityLogsTable> {
  $$ActivityLogsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get activityType => $composableBuilder(
      column: $table.activityType, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get durationMinutes => $composableBuilder(
      column: $table.durationMinutes,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get intensity => $composableBuilder(
      column: $table.intensity, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get estimatedCalories => $composableBuilder(
      column: $table.estimatedCalories,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get note => $composableBuilder(
      column: $table.note, builder: (column) => ColumnFilters(column));

  $$DailyEntriesTableFilterComposer get entryId {
    final $$DailyEntriesTableFilterComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.entryId,
        referencedTable: $db.dailyEntries,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$DailyEntriesTableFilterComposer(
              $db: $db,
              $table: $db.dailyEntries,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }
}

class $$ActivityLogsTableOrderingComposer
    extends Composer<_$AppDatabase, $ActivityLogsTable> {
  $$ActivityLogsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get activityType => $composableBuilder(
      column: $table.activityType,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get durationMinutes => $composableBuilder(
      column: $table.durationMinutes,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get intensity => $composableBuilder(
      column: $table.intensity, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get estimatedCalories => $composableBuilder(
      column: $table.estimatedCalories,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get note => $composableBuilder(
      column: $table.note, builder: (column) => ColumnOrderings(column));

  $$DailyEntriesTableOrderingComposer get entryId {
    final $$DailyEntriesTableOrderingComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.entryId,
        referencedTable: $db.dailyEntries,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$DailyEntriesTableOrderingComposer(
              $db: $db,
              $table: $db.dailyEntries,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }
}

class $$ActivityLogsTableAnnotationComposer
    extends Composer<_$AppDatabase, $ActivityLogsTable> {
  $$ActivityLogsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get activityType => $composableBuilder(
      column: $table.activityType, builder: (column) => column);

  GeneratedColumn<int> get durationMinutes => $composableBuilder(
      column: $table.durationMinutes, builder: (column) => column);

  GeneratedColumn<int> get intensity =>
      $composableBuilder(column: $table.intensity, builder: (column) => column);

  GeneratedColumn<int> get estimatedCalories => $composableBuilder(
      column: $table.estimatedCalories, builder: (column) => column);

  GeneratedColumn<String> get note =>
      $composableBuilder(column: $table.note, builder: (column) => column);

  $$DailyEntriesTableAnnotationComposer get entryId {
    final $$DailyEntriesTableAnnotationComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.entryId,
        referencedTable: $db.dailyEntries,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$DailyEntriesTableAnnotationComposer(
              $db: $db,
              $table: $db.dailyEntries,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }
}

class $$ActivityLogsTableTableManager extends RootTableManager<
    _$AppDatabase,
    $ActivityLogsTable,
    ActivityLog,
    $$ActivityLogsTableFilterComposer,
    $$ActivityLogsTableOrderingComposer,
    $$ActivityLogsTableAnnotationComposer,
    $$ActivityLogsTableCreateCompanionBuilder,
    $$ActivityLogsTableUpdateCompanionBuilder,
    (ActivityLog, $$ActivityLogsTableReferences),
    ActivityLog,
    PrefetchHooks Function({bool entryId})> {
  $$ActivityLogsTableTableManager(_$AppDatabase db, $ActivityLogsTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ActivityLogsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ActivityLogsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ActivityLogsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<int> id = const Value.absent(),
            Value<int> entryId = const Value.absent(),
            Value<String> activityType = const Value.absent(),
            Value<int> durationMinutes = const Value.absent(),
            Value<int?> intensity = const Value.absent(),
            Value<int?> estimatedCalories = const Value.absent(),
            Value<String?> note = const Value.absent(),
          }) =>
              ActivityLogsCompanion(
            id: id,
            entryId: entryId,
            activityType: activityType,
            durationMinutes: durationMinutes,
            intensity: intensity,
            estimatedCalories: estimatedCalories,
            note: note,
          ),
          createCompanionCallback: ({
            Value<int> id = const Value.absent(),
            required int entryId,
            required String activityType,
            required int durationMinutes,
            Value<int?> intensity = const Value.absent(),
            Value<int?> estimatedCalories = const Value.absent(),
            Value<String?> note = const Value.absent(),
          }) =>
              ActivityLogsCompanion.insert(
            id: id,
            entryId: entryId,
            activityType: activityType,
            durationMinutes: durationMinutes,
            intensity: intensity,
            estimatedCalories: estimatedCalories,
            note: note,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (
                    e.readTable<$ActivityLogsTable, ActivityLog>(table),
                    $$ActivityLogsTableReferences(db, table, e)
                  ))
              .toList(),
          prefetchHooksCallback: ({entryId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins: <
                  T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic>>(state) {
                if (entryId) {
                  state = state.withJoin(
                    currentTable: table,
                    currentColumn: table.entryId,
                    referencedTable:
                        $$ActivityLogsTableReferences._entryIdTable(db),
                    referencedColumn:
                        $$ActivityLogsTableReferences._entryIdTable(db).id,
                  ) as T;
                }

                return state;
              },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ));
}

typedef $$ActivityLogsTableProcessedTableManager = ProcessedTableManager<
    _$AppDatabase,
    $ActivityLogsTable,
    ActivityLog,
    $$ActivityLogsTableFilterComposer,
    $$ActivityLogsTableOrderingComposer,
    $$ActivityLogsTableAnnotationComposer,
    $$ActivityLogsTableCreateCompanionBuilder,
    $$ActivityLogsTableUpdateCompanionBuilder,
    (ActivityLog, $$ActivityLogsTableReferences),
    ActivityLog,
    PrefetchHooks Function({bool entryId})>;
typedef $$HabitsTableCreateCompanionBuilder = HabitsCompanion Function({
  Value<int> id,
  required String name,
  Value<String> iconKey,
  Value<int> sortOrder,
  Value<bool> isArchived,
  Value<DateTime> createdAt,
});
typedef $$HabitsTableUpdateCompanionBuilder = HabitsCompanion Function({
  Value<int> id,
  Value<String> name,
  Value<String> iconKey,
  Value<int> sortOrder,
  Value<bool> isArchived,
  Value<DateTime> createdAt,
});

final class $$HabitsTableReferences
    extends BaseReferences<_$AppDatabase, $HabitsTable, Habit> {
  $$HabitsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<$HabitLogsTable, List<HabitLog>>
      _habitLogsRefsTable(_$AppDatabase db) =>
          MultiTypedResultKey.fromTable(db.habitLogs,
              aliasName: 'habits__id__habit_logs__habit_id');

  $$HabitLogsTableProcessedTableManager get habitLogsRefs {
    final manager = $$HabitLogsTableTableManager($_db, $_db.habitLogs)
        .filter((f) => f.habitId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_habitLogsRefsTable($_db));
    return ProcessedTableManager(
        manager.$state.copyWith(prefetchedData: cache));
  }
}

class $$HabitsTableFilterComposer
    extends Composer<_$AppDatabase, $HabitsTable> {
  $$HabitsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get name => $composableBuilder(
      column: $table.name, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get iconKey => $composableBuilder(
      column: $table.iconKey, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get sortOrder => $composableBuilder(
      column: $table.sortOrder, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get isArchived => $composableBuilder(
      column: $table.isArchived, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnFilters(column));

  Expression<bool> habitLogsRefs(
      Expression<bool> Function($$HabitLogsTableFilterComposer f) f) {
    final $$HabitLogsTableFilterComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.id,
        referencedTable: $db.habitLogs,
        getReferencedColumn: (t) => t.habitId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$HabitLogsTableFilterComposer(
              $db: $db,
              $table: $db.habitLogs,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return f(composer);
  }
}

class $$HabitsTableOrderingComposer
    extends Composer<_$AppDatabase, $HabitsTable> {
  $$HabitsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get name => $composableBuilder(
      column: $table.name, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get iconKey => $composableBuilder(
      column: $table.iconKey, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get sortOrder => $composableBuilder(
      column: $table.sortOrder, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get isArchived => $composableBuilder(
      column: $table.isArchived, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnOrderings(column));
}

class $$HabitsTableAnnotationComposer
    extends Composer<_$AppDatabase, $HabitsTable> {
  $$HabitsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get iconKey =>
      $composableBuilder(column: $table.iconKey, builder: (column) => column);

  GeneratedColumn<int> get sortOrder =>
      $composableBuilder(column: $table.sortOrder, builder: (column) => column);

  GeneratedColumn<bool> get isArchived => $composableBuilder(
      column: $table.isArchived, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  Expression<T> habitLogsRefs<T extends Object>(
      Expression<T> Function($$HabitLogsTableAnnotationComposer a) f) {
    final $$HabitLogsTableAnnotationComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.id,
        referencedTable: $db.habitLogs,
        getReferencedColumn: (t) => t.habitId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$HabitLogsTableAnnotationComposer(
              $db: $db,
              $table: $db.habitLogs,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return f(composer);
  }
}

class $$HabitsTableTableManager extends RootTableManager<
    _$AppDatabase,
    $HabitsTable,
    Habit,
    $$HabitsTableFilterComposer,
    $$HabitsTableOrderingComposer,
    $$HabitsTableAnnotationComposer,
    $$HabitsTableCreateCompanionBuilder,
    $$HabitsTableUpdateCompanionBuilder,
    (Habit, $$HabitsTableReferences),
    Habit,
    PrefetchHooks Function({bool habitLogsRefs})> {
  $$HabitsTableTableManager(_$AppDatabase db, $HabitsTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$HabitsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$HabitsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$HabitsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<int> id = const Value.absent(),
            Value<String> name = const Value.absent(),
            Value<String> iconKey = const Value.absent(),
            Value<int> sortOrder = const Value.absent(),
            Value<bool> isArchived = const Value.absent(),
            Value<DateTime> createdAt = const Value.absent(),
          }) =>
              HabitsCompanion(
            id: id,
            name: name,
            iconKey: iconKey,
            sortOrder: sortOrder,
            isArchived: isArchived,
            createdAt: createdAt,
          ),
          createCompanionCallback: ({
            Value<int> id = const Value.absent(),
            required String name,
            Value<String> iconKey = const Value.absent(),
            Value<int> sortOrder = const Value.absent(),
            Value<bool> isArchived = const Value.absent(),
            Value<DateTime> createdAt = const Value.absent(),
          }) =>
              HabitsCompanion.insert(
            id: id,
            name: name,
            iconKey: iconKey,
            sortOrder: sortOrder,
            isArchived: isArchived,
            createdAt: createdAt,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (
                    e.readTable<$HabitsTable, Habit>(table),
                    $$HabitsTableReferences(db, table, e)
                  ))
              .toList(),
          prefetchHooksCallback: ({habitLogsRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [if (habitLogsRefs) db.habitLogs],
              addJoins: null,
              getPrefetchedDataCallback: (items) async {
                return [
                  if (habitLogsRefs)
                    await $_getPrefetchedDataByColumns<Habit, $HabitsTable,
                            HabitLog, $HabitLogsTable>(
                        currentTable: table,
                        referencedTable:
                            $$HabitsTableReferences._habitLogsRefsTable(db),
                        managerFromTypedResult: (p0) =>
                            $$HabitsTableReferences(db, table, p0)
                                .habitLogsRefs,
                        currentColumn: 'id',
                        referencedColumn: 'habit_id',
                        typedResults: items)
                ];
              },
            );
          },
        ));
}

typedef $$HabitsTableProcessedTableManager = ProcessedTableManager<
    _$AppDatabase,
    $HabitsTable,
    Habit,
    $$HabitsTableFilterComposer,
    $$HabitsTableOrderingComposer,
    $$HabitsTableAnnotationComposer,
    $$HabitsTableCreateCompanionBuilder,
    $$HabitsTableUpdateCompanionBuilder,
    (Habit, $$HabitsTableReferences),
    Habit,
    PrefetchHooks Function({bool habitLogsRefs})>;
typedef $$HabitLogsTableCreateCompanionBuilder = HabitLogsCompanion Function({
  Value<int> id,
  required int entryId,
  required int habitId,
  Value<bool> completed,
});
typedef $$HabitLogsTableUpdateCompanionBuilder = HabitLogsCompanion Function({
  Value<int> id,
  Value<int> entryId,
  Value<int> habitId,
  Value<bool> completed,
});

final class $$HabitLogsTableReferences
    extends BaseReferences<_$AppDatabase, $HabitLogsTable, HabitLog> {
  $$HabitLogsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $DailyEntriesTable _entryIdTable(_$AppDatabase db) =>
      db.dailyEntries.createAlias('habit_logs__entry_id__daily_entries__id');

  $$DailyEntriesTableProcessedTableManager get entryId {
    final $_column = $_itemColumn<int>('entry_id')!;

    final manager = $$DailyEntriesTableTableManager($_db, $_db.dailyEntries)
        .filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_entryIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
        manager.$state.copyWith(prefetchedData: [item]));
  }

  static $HabitsTable _habitIdTable(_$AppDatabase db) =>
      db.habits.createAlias('habit_logs__habit_id__habits__id');

  $$HabitsTableProcessedTableManager get habitId {
    final $_column = $_itemColumn<int>('habit_id')!;

    final manager = $$HabitsTableTableManager($_db, $_db.habits)
        .filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_habitIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
        manager.$state.copyWith(prefetchedData: [item]));
  }
}

class $$HabitLogsTableFilterComposer
    extends Composer<_$AppDatabase, $HabitLogsTable> {
  $$HabitLogsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get completed => $composableBuilder(
      column: $table.completed, builder: (column) => ColumnFilters(column));

  $$DailyEntriesTableFilterComposer get entryId {
    final $$DailyEntriesTableFilterComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.entryId,
        referencedTable: $db.dailyEntries,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$DailyEntriesTableFilterComposer(
              $db: $db,
              $table: $db.dailyEntries,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }

  $$HabitsTableFilterComposer get habitId {
    final $$HabitsTableFilterComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.habitId,
        referencedTable: $db.habits,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$HabitsTableFilterComposer(
              $db: $db,
              $table: $db.habits,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }
}

class $$HabitLogsTableOrderingComposer
    extends Composer<_$AppDatabase, $HabitLogsTable> {
  $$HabitLogsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get completed => $composableBuilder(
      column: $table.completed, builder: (column) => ColumnOrderings(column));

  $$DailyEntriesTableOrderingComposer get entryId {
    final $$DailyEntriesTableOrderingComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.entryId,
        referencedTable: $db.dailyEntries,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$DailyEntriesTableOrderingComposer(
              $db: $db,
              $table: $db.dailyEntries,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }

  $$HabitsTableOrderingComposer get habitId {
    final $$HabitsTableOrderingComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.habitId,
        referencedTable: $db.habits,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$HabitsTableOrderingComposer(
              $db: $db,
              $table: $db.habits,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }
}

class $$HabitLogsTableAnnotationComposer
    extends Composer<_$AppDatabase, $HabitLogsTable> {
  $$HabitLogsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<bool> get completed =>
      $composableBuilder(column: $table.completed, builder: (column) => column);

  $$DailyEntriesTableAnnotationComposer get entryId {
    final $$DailyEntriesTableAnnotationComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.entryId,
        referencedTable: $db.dailyEntries,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$DailyEntriesTableAnnotationComposer(
              $db: $db,
              $table: $db.dailyEntries,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }

  $$HabitsTableAnnotationComposer get habitId {
    final $$HabitsTableAnnotationComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.habitId,
        referencedTable: $db.habits,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$HabitsTableAnnotationComposer(
              $db: $db,
              $table: $db.habits,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }
}

class $$HabitLogsTableTableManager extends RootTableManager<
    _$AppDatabase,
    $HabitLogsTable,
    HabitLog,
    $$HabitLogsTableFilterComposer,
    $$HabitLogsTableOrderingComposer,
    $$HabitLogsTableAnnotationComposer,
    $$HabitLogsTableCreateCompanionBuilder,
    $$HabitLogsTableUpdateCompanionBuilder,
    (HabitLog, $$HabitLogsTableReferences),
    HabitLog,
    PrefetchHooks Function({bool entryId, bool habitId})> {
  $$HabitLogsTableTableManager(_$AppDatabase db, $HabitLogsTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$HabitLogsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$HabitLogsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$HabitLogsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<int> id = const Value.absent(),
            Value<int> entryId = const Value.absent(),
            Value<int> habitId = const Value.absent(),
            Value<bool> completed = const Value.absent(),
          }) =>
              HabitLogsCompanion(
            id: id,
            entryId: entryId,
            habitId: habitId,
            completed: completed,
          ),
          createCompanionCallback: ({
            Value<int> id = const Value.absent(),
            required int entryId,
            required int habitId,
            Value<bool> completed = const Value.absent(),
          }) =>
              HabitLogsCompanion.insert(
            id: id,
            entryId: entryId,
            habitId: habitId,
            completed: completed,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (
                    e.readTable<$HabitLogsTable, HabitLog>(table),
                    $$HabitLogsTableReferences(db, table, e)
                  ))
              .toList(),
          prefetchHooksCallback: ({entryId = false, habitId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins: <
                  T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic>>(state) {
                if (entryId) {
                  state = state.withJoin(
                    currentTable: table,
                    currentColumn: table.entryId,
                    referencedTable:
                        $$HabitLogsTableReferences._entryIdTable(db),
                    referencedColumn:
                        $$HabitLogsTableReferences._entryIdTable(db).id,
                  ) as T;
                }
                if (habitId) {
                  state = state.withJoin(
                    currentTable: table,
                    currentColumn: table.habitId,
                    referencedTable:
                        $$HabitLogsTableReferences._habitIdTable(db),
                    referencedColumn:
                        $$HabitLogsTableReferences._habitIdTable(db).id,
                  ) as T;
                }

                return state;
              },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ));
}

typedef $$HabitLogsTableProcessedTableManager = ProcessedTableManager<
    _$AppDatabase,
    $HabitLogsTable,
    HabitLog,
    $$HabitLogsTableFilterComposer,
    $$HabitLogsTableOrderingComposer,
    $$HabitLogsTableAnnotationComposer,
    $$HabitLogsTableCreateCompanionBuilder,
    $$HabitLogsTableUpdateCompanionBuilder,
    (HabitLog, $$HabitLogsTableReferences),
    HabitLog,
    PrefetchHooks Function({bool entryId, bool habitId})>;
typedef $$FoodItemsTableCreateCompanionBuilder = FoodItemsCompanion Function({
  Value<int> id,
  required String name,
  Value<String> category,
  Value<String> servingLabel,
  required int caloriesPerServing,
  Value<bool> isCustom,
  Value<bool> isArchived,
  Value<DateTime> createdAt,
});
typedef $$FoodItemsTableUpdateCompanionBuilder = FoodItemsCompanion Function({
  Value<int> id,
  Value<String> name,
  Value<String> category,
  Value<String> servingLabel,
  Value<int> caloriesPerServing,
  Value<bool> isCustom,
  Value<bool> isArchived,
  Value<DateTime> createdAt,
});

final class $$FoodItemsTableReferences
    extends BaseReferences<_$AppDatabase, $FoodItemsTable, FoodItem> {
  $$FoodItemsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<$FoodLogsTable, List<FoodLog>> _foodLogsRefsTable(
          _$AppDatabase db) =>
      MultiTypedResultKey.fromTable(db.foodLogs,
          aliasName: 'food_items__id__food_logs__food_item_id');

  $$FoodLogsTableProcessedTableManager get foodLogsRefs {
    final manager = $$FoodLogsTableTableManager($_db, $_db.foodLogs)
        .filter((f) => f.foodItemId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_foodLogsRefsTable($_db));
    return ProcessedTableManager(
        manager.$state.copyWith(prefetchedData: cache));
  }
}

class $$FoodItemsTableFilterComposer
    extends Composer<_$AppDatabase, $FoodItemsTable> {
  $$FoodItemsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get name => $composableBuilder(
      column: $table.name, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get category => $composableBuilder(
      column: $table.category, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get servingLabel => $composableBuilder(
      column: $table.servingLabel, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get caloriesPerServing => $composableBuilder(
      column: $table.caloriesPerServing,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get isCustom => $composableBuilder(
      column: $table.isCustom, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get isArchived => $composableBuilder(
      column: $table.isArchived, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnFilters(column));

  Expression<bool> foodLogsRefs(
      Expression<bool> Function($$FoodLogsTableFilterComposer f) f) {
    final $$FoodLogsTableFilterComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.id,
        referencedTable: $db.foodLogs,
        getReferencedColumn: (t) => t.foodItemId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$FoodLogsTableFilterComposer(
              $db: $db,
              $table: $db.foodLogs,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return f(composer);
  }
}

class $$FoodItemsTableOrderingComposer
    extends Composer<_$AppDatabase, $FoodItemsTable> {
  $$FoodItemsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get name => $composableBuilder(
      column: $table.name, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get category => $composableBuilder(
      column: $table.category, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get servingLabel => $composableBuilder(
      column: $table.servingLabel,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get caloriesPerServing => $composableBuilder(
      column: $table.caloriesPerServing,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get isCustom => $composableBuilder(
      column: $table.isCustom, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get isArchived => $composableBuilder(
      column: $table.isArchived, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnOrderings(column));
}

class $$FoodItemsTableAnnotationComposer
    extends Composer<_$AppDatabase, $FoodItemsTable> {
  $$FoodItemsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get category =>
      $composableBuilder(column: $table.category, builder: (column) => column);

  GeneratedColumn<String> get servingLabel => $composableBuilder(
      column: $table.servingLabel, builder: (column) => column);

  GeneratedColumn<int> get caloriesPerServing => $composableBuilder(
      column: $table.caloriesPerServing, builder: (column) => column);

  GeneratedColumn<bool> get isCustom =>
      $composableBuilder(column: $table.isCustom, builder: (column) => column);

  GeneratedColumn<bool> get isArchived => $composableBuilder(
      column: $table.isArchived, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  Expression<T> foodLogsRefs<T extends Object>(
      Expression<T> Function($$FoodLogsTableAnnotationComposer a) f) {
    final $$FoodLogsTableAnnotationComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.id,
        referencedTable: $db.foodLogs,
        getReferencedColumn: (t) => t.foodItemId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$FoodLogsTableAnnotationComposer(
              $db: $db,
              $table: $db.foodLogs,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return f(composer);
  }
}

class $$FoodItemsTableTableManager extends RootTableManager<
    _$AppDatabase,
    $FoodItemsTable,
    FoodItem,
    $$FoodItemsTableFilterComposer,
    $$FoodItemsTableOrderingComposer,
    $$FoodItemsTableAnnotationComposer,
    $$FoodItemsTableCreateCompanionBuilder,
    $$FoodItemsTableUpdateCompanionBuilder,
    (FoodItem, $$FoodItemsTableReferences),
    FoodItem,
    PrefetchHooks Function({bool foodLogsRefs})> {
  $$FoodItemsTableTableManager(_$AppDatabase db, $FoodItemsTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$FoodItemsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$FoodItemsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$FoodItemsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<int> id = const Value.absent(),
            Value<String> name = const Value.absent(),
            Value<String> category = const Value.absent(),
            Value<String> servingLabel = const Value.absent(),
            Value<int> caloriesPerServing = const Value.absent(),
            Value<bool> isCustom = const Value.absent(),
            Value<bool> isArchived = const Value.absent(),
            Value<DateTime> createdAt = const Value.absent(),
          }) =>
              FoodItemsCompanion(
            id: id,
            name: name,
            category: category,
            servingLabel: servingLabel,
            caloriesPerServing: caloriesPerServing,
            isCustom: isCustom,
            isArchived: isArchived,
            createdAt: createdAt,
          ),
          createCompanionCallback: ({
            Value<int> id = const Value.absent(),
            required String name,
            Value<String> category = const Value.absent(),
            Value<String> servingLabel = const Value.absent(),
            required int caloriesPerServing,
            Value<bool> isCustom = const Value.absent(),
            Value<bool> isArchived = const Value.absent(),
            Value<DateTime> createdAt = const Value.absent(),
          }) =>
              FoodItemsCompanion.insert(
            id: id,
            name: name,
            category: category,
            servingLabel: servingLabel,
            caloriesPerServing: caloriesPerServing,
            isCustom: isCustom,
            isArchived: isArchived,
            createdAt: createdAt,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (
                    e.readTable<$FoodItemsTable, FoodItem>(table),
                    $$FoodItemsTableReferences(db, table, e)
                  ))
              .toList(),
          prefetchHooksCallback: ({foodLogsRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [if (foodLogsRefs) db.foodLogs],
              addJoins: null,
              getPrefetchedDataCallback: (items) async {
                return [
                  if (foodLogsRefs)
                    await $_getPrefetchedDataByColumns<FoodItem,
                            $FoodItemsTable, FoodLog, $FoodLogsTable>(
                        currentTable: table,
                        referencedTable:
                            $$FoodItemsTableReferences._foodLogsRefsTable(db),
                        managerFromTypedResult: (p0) =>
                            $$FoodItemsTableReferences(db, table, p0)
                                .foodLogsRefs,
                        currentColumn: 'id',
                        referencedColumn: 'food_item_id',
                        typedResults: items)
                ];
              },
            );
          },
        ));
}

typedef $$FoodItemsTableProcessedTableManager = ProcessedTableManager<
    _$AppDatabase,
    $FoodItemsTable,
    FoodItem,
    $$FoodItemsTableFilterComposer,
    $$FoodItemsTableOrderingComposer,
    $$FoodItemsTableAnnotationComposer,
    $$FoodItemsTableCreateCompanionBuilder,
    $$FoodItemsTableUpdateCompanionBuilder,
    (FoodItem, $$FoodItemsTableReferences),
    FoodItem,
    PrefetchHooks Function({bool foodLogsRefs})>;
typedef $$FoodLogsTableCreateCompanionBuilder = FoodLogsCompanion Function({
  Value<int> id,
  required int entryId,
  Value<int?> foodItemId,
  required String foodName,
  required String servingLabel,
  Value<double> servings,
  required int caloriesPerServing,
  required int totalCalories,
  Value<String?> note,
});
typedef $$FoodLogsTableUpdateCompanionBuilder = FoodLogsCompanion Function({
  Value<int> id,
  Value<int> entryId,
  Value<int?> foodItemId,
  Value<String> foodName,
  Value<String> servingLabel,
  Value<double> servings,
  Value<int> caloriesPerServing,
  Value<int> totalCalories,
  Value<String?> note,
});

final class $$FoodLogsTableReferences
    extends BaseReferences<_$AppDatabase, $FoodLogsTable, FoodLog> {
  $$FoodLogsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $DailyEntriesTable _entryIdTable(_$AppDatabase db) =>
      db.dailyEntries.createAlias('food_logs__entry_id__daily_entries__id');

  $$DailyEntriesTableProcessedTableManager get entryId {
    final $_column = $_itemColumn<int>('entry_id')!;

    final manager = $$DailyEntriesTableTableManager($_db, $_db.dailyEntries)
        .filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_entryIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
        manager.$state.copyWith(prefetchedData: [item]));
  }

  static $FoodItemsTable _foodItemIdTable(_$AppDatabase db) =>
      db.foodItems.createAlias('food_logs__food_item_id__food_items__id');

  $$FoodItemsTableProcessedTableManager? get foodItemId {
    final $_column = $_itemColumn<int>('food_item_id');
    if ($_column == null) return null;
    final manager = $$FoodItemsTableTableManager($_db, $_db.foodItems)
        .filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_foodItemIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
        manager.$state.copyWith(prefetchedData: [item]));
  }
}

class $$FoodLogsTableFilterComposer
    extends Composer<_$AppDatabase, $FoodLogsTable> {
  $$FoodLogsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get foodName => $composableBuilder(
      column: $table.foodName, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get servingLabel => $composableBuilder(
      column: $table.servingLabel, builder: (column) => ColumnFilters(column));

  ColumnFilters<double> get servings => $composableBuilder(
      column: $table.servings, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get caloriesPerServing => $composableBuilder(
      column: $table.caloriesPerServing,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get totalCalories => $composableBuilder(
      column: $table.totalCalories, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get note => $composableBuilder(
      column: $table.note, builder: (column) => ColumnFilters(column));

  $$DailyEntriesTableFilterComposer get entryId {
    final $$DailyEntriesTableFilterComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.entryId,
        referencedTable: $db.dailyEntries,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$DailyEntriesTableFilterComposer(
              $db: $db,
              $table: $db.dailyEntries,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }

  $$FoodItemsTableFilterComposer get foodItemId {
    final $$FoodItemsTableFilterComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.foodItemId,
        referencedTable: $db.foodItems,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$FoodItemsTableFilterComposer(
              $db: $db,
              $table: $db.foodItems,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }
}

class $$FoodLogsTableOrderingComposer
    extends Composer<_$AppDatabase, $FoodLogsTable> {
  $$FoodLogsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get foodName => $composableBuilder(
      column: $table.foodName, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get servingLabel => $composableBuilder(
      column: $table.servingLabel,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<double> get servings => $composableBuilder(
      column: $table.servings, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get caloriesPerServing => $composableBuilder(
      column: $table.caloriesPerServing,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get totalCalories => $composableBuilder(
      column: $table.totalCalories,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get note => $composableBuilder(
      column: $table.note, builder: (column) => ColumnOrderings(column));

  $$DailyEntriesTableOrderingComposer get entryId {
    final $$DailyEntriesTableOrderingComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.entryId,
        referencedTable: $db.dailyEntries,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$DailyEntriesTableOrderingComposer(
              $db: $db,
              $table: $db.dailyEntries,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }

  $$FoodItemsTableOrderingComposer get foodItemId {
    final $$FoodItemsTableOrderingComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.foodItemId,
        referencedTable: $db.foodItems,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$FoodItemsTableOrderingComposer(
              $db: $db,
              $table: $db.foodItems,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }
}

class $$FoodLogsTableAnnotationComposer
    extends Composer<_$AppDatabase, $FoodLogsTable> {
  $$FoodLogsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get foodName =>
      $composableBuilder(column: $table.foodName, builder: (column) => column);

  GeneratedColumn<String> get servingLabel => $composableBuilder(
      column: $table.servingLabel, builder: (column) => column);

  GeneratedColumn<double> get servings =>
      $composableBuilder(column: $table.servings, builder: (column) => column);

  GeneratedColumn<int> get caloriesPerServing => $composableBuilder(
      column: $table.caloriesPerServing, builder: (column) => column);

  GeneratedColumn<int> get totalCalories => $composableBuilder(
      column: $table.totalCalories, builder: (column) => column);

  GeneratedColumn<String> get note =>
      $composableBuilder(column: $table.note, builder: (column) => column);

  $$DailyEntriesTableAnnotationComposer get entryId {
    final $$DailyEntriesTableAnnotationComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.entryId,
        referencedTable: $db.dailyEntries,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$DailyEntriesTableAnnotationComposer(
              $db: $db,
              $table: $db.dailyEntries,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }

  $$FoodItemsTableAnnotationComposer get foodItemId {
    final $$FoodItemsTableAnnotationComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.foodItemId,
        referencedTable: $db.foodItems,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$FoodItemsTableAnnotationComposer(
              $db: $db,
              $table: $db.foodItems,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }
}

class $$FoodLogsTableTableManager extends RootTableManager<
    _$AppDatabase,
    $FoodLogsTable,
    FoodLog,
    $$FoodLogsTableFilterComposer,
    $$FoodLogsTableOrderingComposer,
    $$FoodLogsTableAnnotationComposer,
    $$FoodLogsTableCreateCompanionBuilder,
    $$FoodLogsTableUpdateCompanionBuilder,
    (FoodLog, $$FoodLogsTableReferences),
    FoodLog,
    PrefetchHooks Function({bool entryId, bool foodItemId})> {
  $$FoodLogsTableTableManager(_$AppDatabase db, $FoodLogsTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$FoodLogsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$FoodLogsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$FoodLogsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<int> id = const Value.absent(),
            Value<int> entryId = const Value.absent(),
            Value<int?> foodItemId = const Value.absent(),
            Value<String> foodName = const Value.absent(),
            Value<String> servingLabel = const Value.absent(),
            Value<double> servings = const Value.absent(),
            Value<int> caloriesPerServing = const Value.absent(),
            Value<int> totalCalories = const Value.absent(),
            Value<String?> note = const Value.absent(),
          }) =>
              FoodLogsCompanion(
            id: id,
            entryId: entryId,
            foodItemId: foodItemId,
            foodName: foodName,
            servingLabel: servingLabel,
            servings: servings,
            caloriesPerServing: caloriesPerServing,
            totalCalories: totalCalories,
            note: note,
          ),
          createCompanionCallback: ({
            Value<int> id = const Value.absent(),
            required int entryId,
            Value<int?> foodItemId = const Value.absent(),
            required String foodName,
            required String servingLabel,
            Value<double> servings = const Value.absent(),
            required int caloriesPerServing,
            required int totalCalories,
            Value<String?> note = const Value.absent(),
          }) =>
              FoodLogsCompanion.insert(
            id: id,
            entryId: entryId,
            foodItemId: foodItemId,
            foodName: foodName,
            servingLabel: servingLabel,
            servings: servings,
            caloriesPerServing: caloriesPerServing,
            totalCalories: totalCalories,
            note: note,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (
                    e.readTable<$FoodLogsTable, FoodLog>(table),
                    $$FoodLogsTableReferences(db, table, e)
                  ))
              .toList(),
          prefetchHooksCallback: ({entryId = false, foodItemId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins: <
                  T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic>>(state) {
                if (entryId) {
                  state = state.withJoin(
                    currentTable: table,
                    currentColumn: table.entryId,
                    referencedTable:
                        $$FoodLogsTableReferences._entryIdTable(db),
                    referencedColumn:
                        $$FoodLogsTableReferences._entryIdTable(db).id,
                  ) as T;
                }
                if (foodItemId) {
                  state = state.withJoin(
                    currentTable: table,
                    currentColumn: table.foodItemId,
                    referencedTable:
                        $$FoodLogsTableReferences._foodItemIdTable(db),
                    referencedColumn:
                        $$FoodLogsTableReferences._foodItemIdTable(db).id,
                  ) as T;
                }

                return state;
              },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ));
}

typedef $$FoodLogsTableProcessedTableManager = ProcessedTableManager<
    _$AppDatabase,
    $FoodLogsTable,
    FoodLog,
    $$FoodLogsTableFilterComposer,
    $$FoodLogsTableOrderingComposer,
    $$FoodLogsTableAnnotationComposer,
    $$FoodLogsTableCreateCompanionBuilder,
    $$FoodLogsTableUpdateCompanionBuilder,
    (FoodLog, $$FoodLogsTableReferences),
    FoodLog,
    PrefetchHooks Function({bool entryId, bool foodItemId})>;
typedef $$BooksTableCreateCompanionBuilder = BooksCompanion Function({
  Value<int> id,
  required String title,
  required int totalPages,
  Value<bool> isArchived,
  Value<DateTime> createdAt,
});
typedef $$BooksTableUpdateCompanionBuilder = BooksCompanion Function({
  Value<int> id,
  Value<String> title,
  Value<int> totalPages,
  Value<bool> isArchived,
  Value<DateTime> createdAt,
});

final class $$BooksTableReferences
    extends BaseReferences<_$AppDatabase, $BooksTable, Book> {
  $$BooksTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<$BookReadingLogsTable, List<BookReadingLog>>
      _bookReadingLogsRefsTable(_$AppDatabase db) =>
          MultiTypedResultKey.fromTable(db.bookReadingLogs,
              aliasName: 'books__id__book_reading_logs__book_id');

  $$BookReadingLogsTableProcessedTableManager get bookReadingLogsRefs {
    final manager =
        $$BookReadingLogsTableTableManager($_db, $_db.bookReadingLogs)
            .filter((f) => f.bookId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache =
        $_typedResult.readTableOrNull(_bookReadingLogsRefsTable($_db));
    return ProcessedTableManager(
        manager.$state.copyWith(prefetchedData: cache));
  }
}

class $$BooksTableFilterComposer extends Composer<_$AppDatabase, $BooksTable> {
  $$BooksTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get title => $composableBuilder(
      column: $table.title, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get totalPages => $composableBuilder(
      column: $table.totalPages, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get isArchived => $composableBuilder(
      column: $table.isArchived, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnFilters(column));

  Expression<bool> bookReadingLogsRefs(
      Expression<bool> Function($$BookReadingLogsTableFilterComposer f) f) {
    final $$BookReadingLogsTableFilterComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.id,
        referencedTable: $db.bookReadingLogs,
        getReferencedColumn: (t) => t.bookId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$BookReadingLogsTableFilterComposer(
              $db: $db,
              $table: $db.bookReadingLogs,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return f(composer);
  }
}

class $$BooksTableOrderingComposer
    extends Composer<_$AppDatabase, $BooksTable> {
  $$BooksTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get title => $composableBuilder(
      column: $table.title, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get totalPages => $composableBuilder(
      column: $table.totalPages, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get isArchived => $composableBuilder(
      column: $table.isArchived, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnOrderings(column));
}

class $$BooksTableAnnotationComposer
    extends Composer<_$AppDatabase, $BooksTable> {
  $$BooksTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumn<int> get totalPages => $composableBuilder(
      column: $table.totalPages, builder: (column) => column);

  GeneratedColumn<bool> get isArchived => $composableBuilder(
      column: $table.isArchived, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  Expression<T> bookReadingLogsRefs<T extends Object>(
      Expression<T> Function($$BookReadingLogsTableAnnotationComposer a) f) {
    final $$BookReadingLogsTableAnnotationComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.id,
        referencedTable: $db.bookReadingLogs,
        getReferencedColumn: (t) => t.bookId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$BookReadingLogsTableAnnotationComposer(
              $db: $db,
              $table: $db.bookReadingLogs,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return f(composer);
  }
}

class $$BooksTableTableManager extends RootTableManager<
    _$AppDatabase,
    $BooksTable,
    Book,
    $$BooksTableFilterComposer,
    $$BooksTableOrderingComposer,
    $$BooksTableAnnotationComposer,
    $$BooksTableCreateCompanionBuilder,
    $$BooksTableUpdateCompanionBuilder,
    (Book, $$BooksTableReferences),
    Book,
    PrefetchHooks Function({bool bookReadingLogsRefs})> {
  $$BooksTableTableManager(_$AppDatabase db, $BooksTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$BooksTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$BooksTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$BooksTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<int> id = const Value.absent(),
            Value<String> title = const Value.absent(),
            Value<int> totalPages = const Value.absent(),
            Value<bool> isArchived = const Value.absent(),
            Value<DateTime> createdAt = const Value.absent(),
          }) =>
              BooksCompanion(
            id: id,
            title: title,
            totalPages: totalPages,
            isArchived: isArchived,
            createdAt: createdAt,
          ),
          createCompanionCallback: ({
            Value<int> id = const Value.absent(),
            required String title,
            required int totalPages,
            Value<bool> isArchived = const Value.absent(),
            Value<DateTime> createdAt = const Value.absent(),
          }) =>
              BooksCompanion.insert(
            id: id,
            title: title,
            totalPages: totalPages,
            isArchived: isArchived,
            createdAt: createdAt,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (
                    e.readTable<$BooksTable, Book>(table),
                    $$BooksTableReferences(db, table, e)
                  ))
              .toList(),
          prefetchHooksCallback: ({bookReadingLogsRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [
                if (bookReadingLogsRefs) db.bookReadingLogs
              ],
              addJoins: null,
              getPrefetchedDataCallback: (items) async {
                return [
                  if (bookReadingLogsRefs)
                    await $_getPrefetchedDataByColumns<Book, $BooksTable,
                            BookReadingLog, $BookReadingLogsTable>(
                        currentTable: table,
                        referencedTable: $$BooksTableReferences
                            ._bookReadingLogsRefsTable(db),
                        managerFromTypedResult: (p0) =>
                            $$BooksTableReferences(db, table, p0)
                                .bookReadingLogsRefs,
                        currentColumn: 'id',
                        referencedColumn: 'book_id',
                        typedResults: items)
                ];
              },
            );
          },
        ));
}

typedef $$BooksTableProcessedTableManager = ProcessedTableManager<
    _$AppDatabase,
    $BooksTable,
    Book,
    $$BooksTableFilterComposer,
    $$BooksTableOrderingComposer,
    $$BooksTableAnnotationComposer,
    $$BooksTableCreateCompanionBuilder,
    $$BooksTableUpdateCompanionBuilder,
    (Book, $$BooksTableReferences),
    Book,
    PrefetchHooks Function({bool bookReadingLogsRefs})>;
typedef $$BookReadingLogsTableCreateCompanionBuilder = BookReadingLogsCompanion
    Function({
  Value<int> id,
  required int entryId,
  required int bookId,
  required int pageNumber,
  Value<DateTime> updatedAt,
});
typedef $$BookReadingLogsTableUpdateCompanionBuilder = BookReadingLogsCompanion
    Function({
  Value<int> id,
  Value<int> entryId,
  Value<int> bookId,
  Value<int> pageNumber,
  Value<DateTime> updatedAt,
});

final class $$BookReadingLogsTableReferences extends BaseReferences<
    _$AppDatabase, $BookReadingLogsTable, BookReadingLog> {
  $$BookReadingLogsTableReferences(
      super.$_db, super.$_table, super.$_typedResult);

  static $DailyEntriesTable _entryIdTable(_$AppDatabase db) => db.dailyEntries
      .createAlias('book_reading_logs__entry_id__daily_entries__id');

  $$DailyEntriesTableProcessedTableManager get entryId {
    final $_column = $_itemColumn<int>('entry_id')!;

    final manager = $$DailyEntriesTableTableManager($_db, $_db.dailyEntries)
        .filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_entryIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
        manager.$state.copyWith(prefetchedData: [item]));
  }

  static $BooksTable _bookIdTable(_$AppDatabase db) =>
      db.books.createAlias('book_reading_logs__book_id__books__id');

  $$BooksTableProcessedTableManager get bookId {
    final $_column = $_itemColumn<int>('book_id')!;

    final manager = $$BooksTableTableManager($_db, $_db.books)
        .filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_bookIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
        manager.$state.copyWith(prefetchedData: [item]));
  }
}

class $$BookReadingLogsTableFilterComposer
    extends Composer<_$AppDatabase, $BookReadingLogsTable> {
  $$BookReadingLogsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get pageNumber => $composableBuilder(
      column: $table.pageNumber, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
      column: $table.updatedAt, builder: (column) => ColumnFilters(column));

  $$DailyEntriesTableFilterComposer get entryId {
    final $$DailyEntriesTableFilterComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.entryId,
        referencedTable: $db.dailyEntries,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$DailyEntriesTableFilterComposer(
              $db: $db,
              $table: $db.dailyEntries,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }

  $$BooksTableFilterComposer get bookId {
    final $$BooksTableFilterComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.bookId,
        referencedTable: $db.books,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$BooksTableFilterComposer(
              $db: $db,
              $table: $db.books,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }
}

class $$BookReadingLogsTableOrderingComposer
    extends Composer<_$AppDatabase, $BookReadingLogsTable> {
  $$BookReadingLogsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get pageNumber => $composableBuilder(
      column: $table.pageNumber, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
      column: $table.updatedAt, builder: (column) => ColumnOrderings(column));

  $$DailyEntriesTableOrderingComposer get entryId {
    final $$DailyEntriesTableOrderingComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.entryId,
        referencedTable: $db.dailyEntries,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$DailyEntriesTableOrderingComposer(
              $db: $db,
              $table: $db.dailyEntries,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }

  $$BooksTableOrderingComposer get bookId {
    final $$BooksTableOrderingComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.bookId,
        referencedTable: $db.books,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$BooksTableOrderingComposer(
              $db: $db,
              $table: $db.books,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }
}

class $$BookReadingLogsTableAnnotationComposer
    extends Composer<_$AppDatabase, $BookReadingLogsTable> {
  $$BookReadingLogsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get pageNumber => $composableBuilder(
      column: $table.pageNumber, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  $$DailyEntriesTableAnnotationComposer get entryId {
    final $$DailyEntriesTableAnnotationComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.entryId,
        referencedTable: $db.dailyEntries,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$DailyEntriesTableAnnotationComposer(
              $db: $db,
              $table: $db.dailyEntries,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }

  $$BooksTableAnnotationComposer get bookId {
    final $$BooksTableAnnotationComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.bookId,
        referencedTable: $db.books,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$BooksTableAnnotationComposer(
              $db: $db,
              $table: $db.books,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }
}

class $$BookReadingLogsTableTableManager extends RootTableManager<
    _$AppDatabase,
    $BookReadingLogsTable,
    BookReadingLog,
    $$BookReadingLogsTableFilterComposer,
    $$BookReadingLogsTableOrderingComposer,
    $$BookReadingLogsTableAnnotationComposer,
    $$BookReadingLogsTableCreateCompanionBuilder,
    $$BookReadingLogsTableUpdateCompanionBuilder,
    (BookReadingLog, $$BookReadingLogsTableReferences),
    BookReadingLog,
    PrefetchHooks Function({bool entryId, bool bookId})> {
  $$BookReadingLogsTableTableManager(
      _$AppDatabase db, $BookReadingLogsTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$BookReadingLogsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$BookReadingLogsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$BookReadingLogsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<int> id = const Value.absent(),
            Value<int> entryId = const Value.absent(),
            Value<int> bookId = const Value.absent(),
            Value<int> pageNumber = const Value.absent(),
            Value<DateTime> updatedAt = const Value.absent(),
          }) =>
              BookReadingLogsCompanion(
            id: id,
            entryId: entryId,
            bookId: bookId,
            pageNumber: pageNumber,
            updatedAt: updatedAt,
          ),
          createCompanionCallback: ({
            Value<int> id = const Value.absent(),
            required int entryId,
            required int bookId,
            required int pageNumber,
            Value<DateTime> updatedAt = const Value.absent(),
          }) =>
              BookReadingLogsCompanion.insert(
            id: id,
            entryId: entryId,
            bookId: bookId,
            pageNumber: pageNumber,
            updatedAt: updatedAt,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (
                    e.readTable<$BookReadingLogsTable, BookReadingLog>(table),
                    $$BookReadingLogsTableReferences(db, table, e)
                  ))
              .toList(),
          prefetchHooksCallback: ({entryId = false, bookId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins: <
                  T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic>>(state) {
                if (entryId) {
                  state = state.withJoin(
                    currentTable: table,
                    currentColumn: table.entryId,
                    referencedTable:
                        $$BookReadingLogsTableReferences._entryIdTable(db),
                    referencedColumn:
                        $$BookReadingLogsTableReferences._entryIdTable(db).id,
                  ) as T;
                }
                if (bookId) {
                  state = state.withJoin(
                    currentTable: table,
                    currentColumn: table.bookId,
                    referencedTable:
                        $$BookReadingLogsTableReferences._bookIdTable(db),
                    referencedColumn:
                        $$BookReadingLogsTableReferences._bookIdTable(db).id,
                  ) as T;
                }

                return state;
              },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ));
}

typedef $$BookReadingLogsTableProcessedTableManager = ProcessedTableManager<
    _$AppDatabase,
    $BookReadingLogsTable,
    BookReadingLog,
    $$BookReadingLogsTableFilterComposer,
    $$BookReadingLogsTableOrderingComposer,
    $$BookReadingLogsTableAnnotationComposer,
    $$BookReadingLogsTableCreateCompanionBuilder,
    $$BookReadingLogsTableUpdateCompanionBuilder,
    (BookReadingLog, $$BookReadingLogsTableReferences),
    BookReadingLog,
    PrefetchHooks Function({bool entryId, bool bookId})>;
typedef $$MedicationItemsTableCreateCompanionBuilder = MedicationItemsCompanion
    Function({
  Value<int> id,
  required String name,
  Value<String?> dosage,
  Value<String> scheduleTimesCsv,
  Value<String> daysOfWeekCsv,
  Value<bool> reminderEnabled,
  Value<int> reminderMinutesBefore,
  Value<bool> isTemporary,
  Value<String?> startDateKey,
  Value<String?> endDateKey,
  Value<String?> notes,
  Value<bool> isArchived,
  Value<DateTime> createdAt,
});
typedef $$MedicationItemsTableUpdateCompanionBuilder = MedicationItemsCompanion
    Function({
  Value<int> id,
  Value<String> name,
  Value<String?> dosage,
  Value<String> scheduleTimesCsv,
  Value<String> daysOfWeekCsv,
  Value<bool> reminderEnabled,
  Value<int> reminderMinutesBefore,
  Value<bool> isTemporary,
  Value<String?> startDateKey,
  Value<String?> endDateKey,
  Value<String?> notes,
  Value<bool> isArchived,
  Value<DateTime> createdAt,
});

final class $$MedicationItemsTableReferences extends BaseReferences<
    _$AppDatabase, $MedicationItemsTable, MedicationItem> {
  $$MedicationItemsTableReferences(
      super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<$MedicationLogsTable, List<MedicationLog>>
      _medicationLogsRefsTable(_$AppDatabase db) =>
          MultiTypedResultKey.fromTable(db.medicationLogs,
              aliasName:
                  'medication_items__id__medication_logs__medication_id');

  $$MedicationLogsTableProcessedTableManager get medicationLogsRefs {
    final manager = $$MedicationLogsTableTableManager($_db, $_db.medicationLogs)
        .filter((f) => f.medicationId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_medicationLogsRefsTable($_db));
    return ProcessedTableManager(
        manager.$state.copyWith(prefetchedData: cache));
  }
}

class $$MedicationItemsTableFilterComposer
    extends Composer<_$AppDatabase, $MedicationItemsTable> {
  $$MedicationItemsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get name => $composableBuilder(
      column: $table.name, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get dosage => $composableBuilder(
      column: $table.dosage, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get scheduleTimesCsv => $composableBuilder(
      column: $table.scheduleTimesCsv,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get daysOfWeekCsv => $composableBuilder(
      column: $table.daysOfWeekCsv, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get reminderEnabled => $composableBuilder(
      column: $table.reminderEnabled,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get reminderMinutesBefore => $composableBuilder(
      column: $table.reminderMinutesBefore,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get isTemporary => $composableBuilder(
      column: $table.isTemporary, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get startDateKey => $composableBuilder(
      column: $table.startDateKey, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get endDateKey => $composableBuilder(
      column: $table.endDateKey, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get notes => $composableBuilder(
      column: $table.notes, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get isArchived => $composableBuilder(
      column: $table.isArchived, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnFilters(column));

  Expression<bool> medicationLogsRefs(
      Expression<bool> Function($$MedicationLogsTableFilterComposer f) f) {
    final $$MedicationLogsTableFilterComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.id,
        referencedTable: $db.medicationLogs,
        getReferencedColumn: (t) => t.medicationId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$MedicationLogsTableFilterComposer(
              $db: $db,
              $table: $db.medicationLogs,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return f(composer);
  }
}

class $$MedicationItemsTableOrderingComposer
    extends Composer<_$AppDatabase, $MedicationItemsTable> {
  $$MedicationItemsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get name => $composableBuilder(
      column: $table.name, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get dosage => $composableBuilder(
      column: $table.dosage, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get scheduleTimesCsv => $composableBuilder(
      column: $table.scheduleTimesCsv,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get daysOfWeekCsv => $composableBuilder(
      column: $table.daysOfWeekCsv,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get reminderEnabled => $composableBuilder(
      column: $table.reminderEnabled,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get reminderMinutesBefore => $composableBuilder(
      column: $table.reminderMinutesBefore,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get isTemporary => $composableBuilder(
      column: $table.isTemporary, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get startDateKey => $composableBuilder(
      column: $table.startDateKey,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get endDateKey => $composableBuilder(
      column: $table.endDateKey, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get notes => $composableBuilder(
      column: $table.notes, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get isArchived => $composableBuilder(
      column: $table.isArchived, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnOrderings(column));
}

class $$MedicationItemsTableAnnotationComposer
    extends Composer<_$AppDatabase, $MedicationItemsTable> {
  $$MedicationItemsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get dosage =>
      $composableBuilder(column: $table.dosage, builder: (column) => column);

  GeneratedColumn<String> get scheduleTimesCsv => $composableBuilder(
      column: $table.scheduleTimesCsv, builder: (column) => column);

  GeneratedColumn<String> get daysOfWeekCsv => $composableBuilder(
      column: $table.daysOfWeekCsv, builder: (column) => column);

  GeneratedColumn<bool> get reminderEnabled => $composableBuilder(
      column: $table.reminderEnabled, builder: (column) => column);

  GeneratedColumn<int> get reminderMinutesBefore => $composableBuilder(
      column: $table.reminderMinutesBefore, builder: (column) => column);

  GeneratedColumn<bool> get isTemporary => $composableBuilder(
      column: $table.isTemporary, builder: (column) => column);

  GeneratedColumn<String> get startDateKey => $composableBuilder(
      column: $table.startDateKey, builder: (column) => column);

  GeneratedColumn<String> get endDateKey => $composableBuilder(
      column: $table.endDateKey, builder: (column) => column);

  GeneratedColumn<String> get notes =>
      $composableBuilder(column: $table.notes, builder: (column) => column);

  GeneratedColumn<bool> get isArchived => $composableBuilder(
      column: $table.isArchived, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  Expression<T> medicationLogsRefs<T extends Object>(
      Expression<T> Function($$MedicationLogsTableAnnotationComposer a) f) {
    final $$MedicationLogsTableAnnotationComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.id,
        referencedTable: $db.medicationLogs,
        getReferencedColumn: (t) => t.medicationId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$MedicationLogsTableAnnotationComposer(
              $db: $db,
              $table: $db.medicationLogs,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return f(composer);
  }
}

class $$MedicationItemsTableTableManager extends RootTableManager<
    _$AppDatabase,
    $MedicationItemsTable,
    MedicationItem,
    $$MedicationItemsTableFilterComposer,
    $$MedicationItemsTableOrderingComposer,
    $$MedicationItemsTableAnnotationComposer,
    $$MedicationItemsTableCreateCompanionBuilder,
    $$MedicationItemsTableUpdateCompanionBuilder,
    (MedicationItem, $$MedicationItemsTableReferences),
    MedicationItem,
    PrefetchHooks Function({bool medicationLogsRefs})> {
  $$MedicationItemsTableTableManager(
      _$AppDatabase db, $MedicationItemsTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$MedicationItemsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$MedicationItemsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$MedicationItemsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<int> id = const Value.absent(),
            Value<String> name = const Value.absent(),
            Value<String?> dosage = const Value.absent(),
            Value<String> scheduleTimesCsv = const Value.absent(),
            Value<String> daysOfWeekCsv = const Value.absent(),
            Value<bool> reminderEnabled = const Value.absent(),
            Value<int> reminderMinutesBefore = const Value.absent(),
            Value<bool> isTemporary = const Value.absent(),
            Value<String?> startDateKey = const Value.absent(),
            Value<String?> endDateKey = const Value.absent(),
            Value<String?> notes = const Value.absent(),
            Value<bool> isArchived = const Value.absent(),
            Value<DateTime> createdAt = const Value.absent(),
          }) =>
              MedicationItemsCompanion(
            id: id,
            name: name,
            dosage: dosage,
            scheduleTimesCsv: scheduleTimesCsv,
            daysOfWeekCsv: daysOfWeekCsv,
            reminderEnabled: reminderEnabled,
            reminderMinutesBefore: reminderMinutesBefore,
            isTemporary: isTemporary,
            startDateKey: startDateKey,
            endDateKey: endDateKey,
            notes: notes,
            isArchived: isArchived,
            createdAt: createdAt,
          ),
          createCompanionCallback: ({
            Value<int> id = const Value.absent(),
            required String name,
            Value<String?> dosage = const Value.absent(),
            Value<String> scheduleTimesCsv = const Value.absent(),
            Value<String> daysOfWeekCsv = const Value.absent(),
            Value<bool> reminderEnabled = const Value.absent(),
            Value<int> reminderMinutesBefore = const Value.absent(),
            Value<bool> isTemporary = const Value.absent(),
            Value<String?> startDateKey = const Value.absent(),
            Value<String?> endDateKey = const Value.absent(),
            Value<String?> notes = const Value.absent(),
            Value<bool> isArchived = const Value.absent(),
            Value<DateTime> createdAt = const Value.absent(),
          }) =>
              MedicationItemsCompanion.insert(
            id: id,
            name: name,
            dosage: dosage,
            scheduleTimesCsv: scheduleTimesCsv,
            daysOfWeekCsv: daysOfWeekCsv,
            reminderEnabled: reminderEnabled,
            reminderMinutesBefore: reminderMinutesBefore,
            isTemporary: isTemporary,
            startDateKey: startDateKey,
            endDateKey: endDateKey,
            notes: notes,
            isArchived: isArchived,
            createdAt: createdAt,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (
                    e.readTable<$MedicationItemsTable, MedicationItem>(table),
                    $$MedicationItemsTableReferences(db, table, e)
                  ))
              .toList(),
          prefetchHooksCallback: ({medicationLogsRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [
                if (medicationLogsRefs) db.medicationLogs
              ],
              addJoins: null,
              getPrefetchedDataCallback: (items) async {
                return [
                  if (medicationLogsRefs)
                    await $_getPrefetchedDataByColumns<
                            MedicationItem,
                            $MedicationItemsTable,
                            MedicationLog,
                            $MedicationLogsTable>(
                        currentTable: table,
                        referencedTable: $$MedicationItemsTableReferences
                            ._medicationLogsRefsTable(db),
                        managerFromTypedResult: (p0) =>
                            $$MedicationItemsTableReferences(db, table, p0)
                                .medicationLogsRefs,
                        currentColumn: 'id',
                        referencedColumn: 'medication_id',
                        typedResults: items)
                ];
              },
            );
          },
        ));
}

typedef $$MedicationItemsTableProcessedTableManager = ProcessedTableManager<
    _$AppDatabase,
    $MedicationItemsTable,
    MedicationItem,
    $$MedicationItemsTableFilterComposer,
    $$MedicationItemsTableOrderingComposer,
    $$MedicationItemsTableAnnotationComposer,
    $$MedicationItemsTableCreateCompanionBuilder,
    $$MedicationItemsTableUpdateCompanionBuilder,
    (MedicationItem, $$MedicationItemsTableReferences),
    MedicationItem,
    PrefetchHooks Function({bool medicationLogsRefs})>;
typedef $$MedicationLogsTableCreateCompanionBuilder = MedicationLogsCompanion
    Function({
  Value<int> id,
  required int entryId,
  required int medicationId,
  required String scheduledTime,
  Value<DateTime> takenAt,
});
typedef $$MedicationLogsTableUpdateCompanionBuilder = MedicationLogsCompanion
    Function({
  Value<int> id,
  Value<int> entryId,
  Value<int> medicationId,
  Value<String> scheduledTime,
  Value<DateTime> takenAt,
});

final class $$MedicationLogsTableReferences
    extends BaseReferences<_$AppDatabase, $MedicationLogsTable, MedicationLog> {
  $$MedicationLogsTableReferences(
      super.$_db, super.$_table, super.$_typedResult);

  static $DailyEntriesTable _entryIdTable(_$AppDatabase db) => db.dailyEntries
      .createAlias('medication_logs__entry_id__daily_entries__id');

  $$DailyEntriesTableProcessedTableManager get entryId {
    final $_column = $_itemColumn<int>('entry_id')!;

    final manager = $$DailyEntriesTableTableManager($_db, $_db.dailyEntries)
        .filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_entryIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
        manager.$state.copyWith(prefetchedData: [item]));
  }

  static $MedicationItemsTable _medicationIdTable(_$AppDatabase db) =>
      db.medicationItems
          .createAlias('medication_logs__medication_id__medication_items__id');

  $$MedicationItemsTableProcessedTableManager get medicationId {
    final $_column = $_itemColumn<int>('medication_id')!;

    final manager =
        $$MedicationItemsTableTableManager($_db, $_db.medicationItems)
            .filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_medicationIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
        manager.$state.copyWith(prefetchedData: [item]));
  }
}

class $$MedicationLogsTableFilterComposer
    extends Composer<_$AppDatabase, $MedicationLogsTable> {
  $$MedicationLogsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get scheduledTime => $composableBuilder(
      column: $table.scheduledTime, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get takenAt => $composableBuilder(
      column: $table.takenAt, builder: (column) => ColumnFilters(column));

  $$DailyEntriesTableFilterComposer get entryId {
    final $$DailyEntriesTableFilterComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.entryId,
        referencedTable: $db.dailyEntries,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$DailyEntriesTableFilterComposer(
              $db: $db,
              $table: $db.dailyEntries,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }

  $$MedicationItemsTableFilterComposer get medicationId {
    final $$MedicationItemsTableFilterComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.medicationId,
        referencedTable: $db.medicationItems,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$MedicationItemsTableFilterComposer(
              $db: $db,
              $table: $db.medicationItems,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }
}

class $$MedicationLogsTableOrderingComposer
    extends Composer<_$AppDatabase, $MedicationLogsTable> {
  $$MedicationLogsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get scheduledTime => $composableBuilder(
      column: $table.scheduledTime,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get takenAt => $composableBuilder(
      column: $table.takenAt, builder: (column) => ColumnOrderings(column));

  $$DailyEntriesTableOrderingComposer get entryId {
    final $$DailyEntriesTableOrderingComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.entryId,
        referencedTable: $db.dailyEntries,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$DailyEntriesTableOrderingComposer(
              $db: $db,
              $table: $db.dailyEntries,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }

  $$MedicationItemsTableOrderingComposer get medicationId {
    final $$MedicationItemsTableOrderingComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.medicationId,
        referencedTable: $db.medicationItems,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$MedicationItemsTableOrderingComposer(
              $db: $db,
              $table: $db.medicationItems,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }
}

class $$MedicationLogsTableAnnotationComposer
    extends Composer<_$AppDatabase, $MedicationLogsTable> {
  $$MedicationLogsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get scheduledTime => $composableBuilder(
      column: $table.scheduledTime, builder: (column) => column);

  GeneratedColumn<DateTime> get takenAt =>
      $composableBuilder(column: $table.takenAt, builder: (column) => column);

  $$DailyEntriesTableAnnotationComposer get entryId {
    final $$DailyEntriesTableAnnotationComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.entryId,
        referencedTable: $db.dailyEntries,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$DailyEntriesTableAnnotationComposer(
              $db: $db,
              $table: $db.dailyEntries,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }

  $$MedicationItemsTableAnnotationComposer get medicationId {
    final $$MedicationItemsTableAnnotationComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.medicationId,
        referencedTable: $db.medicationItems,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$MedicationItemsTableAnnotationComposer(
              $db: $db,
              $table: $db.medicationItems,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }
}

class $$MedicationLogsTableTableManager extends RootTableManager<
    _$AppDatabase,
    $MedicationLogsTable,
    MedicationLog,
    $$MedicationLogsTableFilterComposer,
    $$MedicationLogsTableOrderingComposer,
    $$MedicationLogsTableAnnotationComposer,
    $$MedicationLogsTableCreateCompanionBuilder,
    $$MedicationLogsTableUpdateCompanionBuilder,
    (MedicationLog, $$MedicationLogsTableReferences),
    MedicationLog,
    PrefetchHooks Function({bool entryId, bool medicationId})> {
  $$MedicationLogsTableTableManager(
      _$AppDatabase db, $MedicationLogsTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$MedicationLogsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$MedicationLogsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$MedicationLogsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<int> id = const Value.absent(),
            Value<int> entryId = const Value.absent(),
            Value<int> medicationId = const Value.absent(),
            Value<String> scheduledTime = const Value.absent(),
            Value<DateTime> takenAt = const Value.absent(),
          }) =>
              MedicationLogsCompanion(
            id: id,
            entryId: entryId,
            medicationId: medicationId,
            scheduledTime: scheduledTime,
            takenAt: takenAt,
          ),
          createCompanionCallback: ({
            Value<int> id = const Value.absent(),
            required int entryId,
            required int medicationId,
            required String scheduledTime,
            Value<DateTime> takenAt = const Value.absent(),
          }) =>
              MedicationLogsCompanion.insert(
            id: id,
            entryId: entryId,
            medicationId: medicationId,
            scheduledTime: scheduledTime,
            takenAt: takenAt,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (
                    e.readTable<$MedicationLogsTable, MedicationLog>(table),
                    $$MedicationLogsTableReferences(db, table, e)
                  ))
              .toList(),
          prefetchHooksCallback: ({entryId = false, medicationId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins: <
                  T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic>>(state) {
                if (entryId) {
                  state = state.withJoin(
                    currentTable: table,
                    currentColumn: table.entryId,
                    referencedTable:
                        $$MedicationLogsTableReferences._entryIdTable(db),
                    referencedColumn:
                        $$MedicationLogsTableReferences._entryIdTable(db).id,
                  ) as T;
                }
                if (medicationId) {
                  state = state.withJoin(
                    currentTable: table,
                    currentColumn: table.medicationId,
                    referencedTable:
                        $$MedicationLogsTableReferences._medicationIdTable(db),
                    referencedColumn: $$MedicationLogsTableReferences
                        ._medicationIdTable(db)
                        .id,
                  ) as T;
                }

                return state;
              },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ));
}

typedef $$MedicationLogsTableProcessedTableManager = ProcessedTableManager<
    _$AppDatabase,
    $MedicationLogsTable,
    MedicationLog,
    $$MedicationLogsTableFilterComposer,
    $$MedicationLogsTableOrderingComposer,
    $$MedicationLogsTableAnnotationComposer,
    $$MedicationLogsTableCreateCompanionBuilder,
    $$MedicationLogsTableUpdateCompanionBuilder,
    (MedicationLog, $$MedicationLogsTableReferences),
    MedicationLog,
    PrefetchHooks Function({bool entryId, bool medicationId})>;
typedef $$CaffeineLogsTableCreateCompanionBuilder = CaffeineLogsCompanion
    Function({
  Value<int> id,
  required int entryId,
  required String drinkType,
  required int caffeineMg,
  required String timeOfDay,
  Value<String?> note,
});
typedef $$CaffeineLogsTableUpdateCompanionBuilder = CaffeineLogsCompanion
    Function({
  Value<int> id,
  Value<int> entryId,
  Value<String> drinkType,
  Value<int> caffeineMg,
  Value<String> timeOfDay,
  Value<String?> note,
});

final class $$CaffeineLogsTableReferences
    extends BaseReferences<_$AppDatabase, $CaffeineLogsTable, CaffeineLog> {
  $$CaffeineLogsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $DailyEntriesTable _entryIdTable(_$AppDatabase db) =>
      db.dailyEntries.createAlias('caffeine_logs__entry_id__daily_entries__id');

  $$DailyEntriesTableProcessedTableManager get entryId {
    final $_column = $_itemColumn<int>('entry_id')!;

    final manager = $$DailyEntriesTableTableManager($_db, $_db.dailyEntries)
        .filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_entryIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
        manager.$state.copyWith(prefetchedData: [item]));
  }
}

class $$CaffeineLogsTableFilterComposer
    extends Composer<_$AppDatabase, $CaffeineLogsTable> {
  $$CaffeineLogsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get drinkType => $composableBuilder(
      column: $table.drinkType, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get caffeineMg => $composableBuilder(
      column: $table.caffeineMg, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get timeOfDay => $composableBuilder(
      column: $table.timeOfDay, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get note => $composableBuilder(
      column: $table.note, builder: (column) => ColumnFilters(column));

  $$DailyEntriesTableFilterComposer get entryId {
    final $$DailyEntriesTableFilterComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.entryId,
        referencedTable: $db.dailyEntries,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$DailyEntriesTableFilterComposer(
              $db: $db,
              $table: $db.dailyEntries,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }
}

class $$CaffeineLogsTableOrderingComposer
    extends Composer<_$AppDatabase, $CaffeineLogsTable> {
  $$CaffeineLogsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get drinkType => $composableBuilder(
      column: $table.drinkType, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get caffeineMg => $composableBuilder(
      column: $table.caffeineMg, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get timeOfDay => $composableBuilder(
      column: $table.timeOfDay, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get note => $composableBuilder(
      column: $table.note, builder: (column) => ColumnOrderings(column));

  $$DailyEntriesTableOrderingComposer get entryId {
    final $$DailyEntriesTableOrderingComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.entryId,
        referencedTable: $db.dailyEntries,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$DailyEntriesTableOrderingComposer(
              $db: $db,
              $table: $db.dailyEntries,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }
}

class $$CaffeineLogsTableAnnotationComposer
    extends Composer<_$AppDatabase, $CaffeineLogsTable> {
  $$CaffeineLogsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get drinkType =>
      $composableBuilder(column: $table.drinkType, builder: (column) => column);

  GeneratedColumn<int> get caffeineMg => $composableBuilder(
      column: $table.caffeineMg, builder: (column) => column);

  GeneratedColumn<String> get timeOfDay =>
      $composableBuilder(column: $table.timeOfDay, builder: (column) => column);

  GeneratedColumn<String> get note =>
      $composableBuilder(column: $table.note, builder: (column) => column);

  $$DailyEntriesTableAnnotationComposer get entryId {
    final $$DailyEntriesTableAnnotationComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.entryId,
        referencedTable: $db.dailyEntries,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$DailyEntriesTableAnnotationComposer(
              $db: $db,
              $table: $db.dailyEntries,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }
}

class $$CaffeineLogsTableTableManager extends RootTableManager<
    _$AppDatabase,
    $CaffeineLogsTable,
    CaffeineLog,
    $$CaffeineLogsTableFilterComposer,
    $$CaffeineLogsTableOrderingComposer,
    $$CaffeineLogsTableAnnotationComposer,
    $$CaffeineLogsTableCreateCompanionBuilder,
    $$CaffeineLogsTableUpdateCompanionBuilder,
    (CaffeineLog, $$CaffeineLogsTableReferences),
    CaffeineLog,
    PrefetchHooks Function({bool entryId})> {
  $$CaffeineLogsTableTableManager(_$AppDatabase db, $CaffeineLogsTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CaffeineLogsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CaffeineLogsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$CaffeineLogsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<int> id = const Value.absent(),
            Value<int> entryId = const Value.absent(),
            Value<String> drinkType = const Value.absent(),
            Value<int> caffeineMg = const Value.absent(),
            Value<String> timeOfDay = const Value.absent(),
            Value<String?> note = const Value.absent(),
          }) =>
              CaffeineLogsCompanion(
            id: id,
            entryId: entryId,
            drinkType: drinkType,
            caffeineMg: caffeineMg,
            timeOfDay: timeOfDay,
            note: note,
          ),
          createCompanionCallback: ({
            Value<int> id = const Value.absent(),
            required int entryId,
            required String drinkType,
            required int caffeineMg,
            required String timeOfDay,
            Value<String?> note = const Value.absent(),
          }) =>
              CaffeineLogsCompanion.insert(
            id: id,
            entryId: entryId,
            drinkType: drinkType,
            caffeineMg: caffeineMg,
            timeOfDay: timeOfDay,
            note: note,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (
                    e.readTable<$CaffeineLogsTable, CaffeineLog>(table),
                    $$CaffeineLogsTableReferences(db, table, e)
                  ))
              .toList(),
          prefetchHooksCallback: ({entryId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins: <
                  T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic>>(state) {
                if (entryId) {
                  state = state.withJoin(
                    currentTable: table,
                    currentColumn: table.entryId,
                    referencedTable:
                        $$CaffeineLogsTableReferences._entryIdTable(db),
                    referencedColumn:
                        $$CaffeineLogsTableReferences._entryIdTable(db).id,
                  ) as T;
                }

                return state;
              },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ));
}

typedef $$CaffeineLogsTableProcessedTableManager = ProcessedTableManager<
    _$AppDatabase,
    $CaffeineLogsTable,
    CaffeineLog,
    $$CaffeineLogsTableFilterComposer,
    $$CaffeineLogsTableOrderingComposer,
    $$CaffeineLogsTableAnnotationComposer,
    $$CaffeineLogsTableCreateCompanionBuilder,
    $$CaffeineLogsTableUpdateCompanionBuilder,
    (CaffeineLog, $$CaffeineLogsTableReferences),
    CaffeineLog,
    PrefetchHooks Function({bool entryId})>;
typedef $$InstalledModulesTableCreateCompanionBuilder
    = InstalledModulesCompanion Function({
  Value<int> id,
  required String moduleId,
  required String name,
  required String version,
  required String author,
  Value<String?> description,
  Value<bool> isEnabled,
  required String payloadJson,
  Value<DateTime> installedAt,
  Value<DateTime> updatedAt,
});
typedef $$InstalledModulesTableUpdateCompanionBuilder
    = InstalledModulesCompanion Function({
  Value<int> id,
  Value<String> moduleId,
  Value<String> name,
  Value<String> version,
  Value<String> author,
  Value<String?> description,
  Value<bool> isEnabled,
  Value<String> payloadJson,
  Value<DateTime> installedAt,
  Value<DateTime> updatedAt,
});

class $$InstalledModulesTableFilterComposer
    extends Composer<_$AppDatabase, $InstalledModulesTable> {
  $$InstalledModulesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get moduleId => $composableBuilder(
      column: $table.moduleId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get name => $composableBuilder(
      column: $table.name, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get version => $composableBuilder(
      column: $table.version, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get author => $composableBuilder(
      column: $table.author, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get description => $composableBuilder(
      column: $table.description, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get isEnabled => $composableBuilder(
      column: $table.isEnabled, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get payloadJson => $composableBuilder(
      column: $table.payloadJson, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get installedAt => $composableBuilder(
      column: $table.installedAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
      column: $table.updatedAt, builder: (column) => ColumnFilters(column));
}

class $$InstalledModulesTableOrderingComposer
    extends Composer<_$AppDatabase, $InstalledModulesTable> {
  $$InstalledModulesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get moduleId => $composableBuilder(
      column: $table.moduleId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get name => $composableBuilder(
      column: $table.name, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get version => $composableBuilder(
      column: $table.version, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get author => $composableBuilder(
      column: $table.author, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get description => $composableBuilder(
      column: $table.description, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get isEnabled => $composableBuilder(
      column: $table.isEnabled, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get payloadJson => $composableBuilder(
      column: $table.payloadJson, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get installedAt => $composableBuilder(
      column: $table.installedAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
      column: $table.updatedAt, builder: (column) => ColumnOrderings(column));
}

class $$InstalledModulesTableAnnotationComposer
    extends Composer<_$AppDatabase, $InstalledModulesTable> {
  $$InstalledModulesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get moduleId =>
      $composableBuilder(column: $table.moduleId, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get version =>
      $composableBuilder(column: $table.version, builder: (column) => column);

  GeneratedColumn<String> get author =>
      $composableBuilder(column: $table.author, builder: (column) => column);

  GeneratedColumn<String> get description => $composableBuilder(
      column: $table.description, builder: (column) => column);

  GeneratedColumn<bool> get isEnabled =>
      $composableBuilder(column: $table.isEnabled, builder: (column) => column);

  GeneratedColumn<String> get payloadJson => $composableBuilder(
      column: $table.payloadJson, builder: (column) => column);

  GeneratedColumn<DateTime> get installedAt => $composableBuilder(
      column: $table.installedAt, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$InstalledModulesTableTableManager extends RootTableManager<
    _$AppDatabase,
    $InstalledModulesTable,
    InstalledModule,
    $$InstalledModulesTableFilterComposer,
    $$InstalledModulesTableOrderingComposer,
    $$InstalledModulesTableAnnotationComposer,
    $$InstalledModulesTableCreateCompanionBuilder,
    $$InstalledModulesTableUpdateCompanionBuilder,
    (
      InstalledModule,
      BaseReferences<_$AppDatabase, $InstalledModulesTable, InstalledModule>
    ),
    InstalledModule,
    PrefetchHooks Function()> {
  $$InstalledModulesTableTableManager(
      _$AppDatabase db, $InstalledModulesTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$InstalledModulesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$InstalledModulesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$InstalledModulesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<int> id = const Value.absent(),
            Value<String> moduleId = const Value.absent(),
            Value<String> name = const Value.absent(),
            Value<String> version = const Value.absent(),
            Value<String> author = const Value.absent(),
            Value<String?> description = const Value.absent(),
            Value<bool> isEnabled = const Value.absent(),
            Value<String> payloadJson = const Value.absent(),
            Value<DateTime> installedAt = const Value.absent(),
            Value<DateTime> updatedAt = const Value.absent(),
          }) =>
              InstalledModulesCompanion(
            id: id,
            moduleId: moduleId,
            name: name,
            version: version,
            author: author,
            description: description,
            isEnabled: isEnabled,
            payloadJson: payloadJson,
            installedAt: installedAt,
            updatedAt: updatedAt,
          ),
          createCompanionCallback: ({
            Value<int> id = const Value.absent(),
            required String moduleId,
            required String name,
            required String version,
            required String author,
            Value<String?> description = const Value.absent(),
            Value<bool> isEnabled = const Value.absent(),
            required String payloadJson,
            Value<DateTime> installedAt = const Value.absent(),
            Value<DateTime> updatedAt = const Value.absent(),
          }) =>
              InstalledModulesCompanion.insert(
            id: id,
            moduleId: moduleId,
            name: name,
            version: version,
            author: author,
            description: description,
            isEnabled: isEnabled,
            payloadJson: payloadJson,
            installedAt: installedAt,
            updatedAt: updatedAt,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (
                    e.readTable<$InstalledModulesTable, InstalledModule>(table),
                    BaseReferences<_$AppDatabase, $InstalledModulesTable,
                        InstalledModule>(db, table, e)
                  ))
              .toList(),
          prefetchHooksCallback: null,
        ));
}

typedef $$InstalledModulesTableProcessedTableManager = ProcessedTableManager<
    _$AppDatabase,
    $InstalledModulesTable,
    InstalledModule,
    $$InstalledModulesTableFilterComposer,
    $$InstalledModulesTableOrderingComposer,
    $$InstalledModulesTableAnnotationComposer,
    $$InstalledModulesTableCreateCompanionBuilder,
    $$InstalledModulesTableUpdateCompanionBuilder,
    (
      InstalledModule,
      BaseReferences<_$AppDatabase, $InstalledModulesTable, InstalledModule>
    ),
    InstalledModule,
    PrefetchHooks Function()>;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$DailyEntriesTableTableManager get dailyEntries =>
      $$DailyEntriesTableTableManager(_db, _db.dailyEntries);
  $$ActivityLogsTableTableManager get activityLogs =>
      $$ActivityLogsTableTableManager(_db, _db.activityLogs);
  $$HabitsTableTableManager get habits =>
      $$HabitsTableTableManager(_db, _db.habits);
  $$HabitLogsTableTableManager get habitLogs =>
      $$HabitLogsTableTableManager(_db, _db.habitLogs);
  $$FoodItemsTableTableManager get foodItems =>
      $$FoodItemsTableTableManager(_db, _db.foodItems);
  $$FoodLogsTableTableManager get foodLogs =>
      $$FoodLogsTableTableManager(_db, _db.foodLogs);
  $$BooksTableTableManager get books =>
      $$BooksTableTableManager(_db, _db.books);
  $$BookReadingLogsTableTableManager get bookReadingLogs =>
      $$BookReadingLogsTableTableManager(_db, _db.bookReadingLogs);
  $$MedicationItemsTableTableManager get medicationItems =>
      $$MedicationItemsTableTableManager(_db, _db.medicationItems);
  $$MedicationLogsTableTableManager get medicationLogs =>
      $$MedicationLogsTableTableManager(_db, _db.medicationLogs);
  $$CaffeineLogsTableTableManager get caffeineLogs =>
      $$CaffeineLogsTableTableManager(_db, _db.caffeineLogs);
  $$InstalledModulesTableTableManager get installedModules =>
      $$InstalledModulesTableTableManager(_db, _db.installedModules);
}
