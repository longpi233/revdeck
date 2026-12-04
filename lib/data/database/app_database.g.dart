// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_database.dart';

// ignore_for_file: type=lint
class $DriveSessionsTable extends DriveSessions
    with TableInfo<$DriveSessionsTable, DriveSessionRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $DriveSessionsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _startedAtMeta = const VerificationMeta(
    'startedAt',
  );
  @override
  late final GeneratedColumn<DateTime> startedAt = GeneratedColumn<DateTime>(
    'started_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _endedAtMeta = const VerificationMeta(
    'endedAt',
  );
  @override
  late final GeneratedColumn<DateTime> endedAt = GeneratedColumn<DateTime>(
    'ended_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _sampleCountMeta = const VerificationMeta(
    'sampleCount',
  );
  @override
  late final GeneratedColumn<int> sampleCount = GeneratedColumn<int>(
    'sample_count',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _metadataJsonMeta = const VerificationMeta(
    'metadataJson',
  );
  @override
  late final GeneratedColumn<String> metadataJson = GeneratedColumn<String>(
    'metadata_json',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _sourceLabelMeta = const VerificationMeta(
    'sourceLabel',
  );
  @override
  late final GeneratedColumn<String> sourceLabel = GeneratedColumn<String>(
    'source_label',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _adapterNameMeta = const VerificationMeta(
    'adapterName',
  );
  @override
  late final GeneratedColumn<String> adapterName = GeneratedColumn<String>(
    'adapter_name',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    startedAt,
    endedAt,
    sampleCount,
    metadataJson,
    sourceLabel,
    adapterName,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'drive_sessions';
  @override
  VerificationContext validateIntegrity(
    Insertable<DriveSessionRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('started_at')) {
      context.handle(
        _startedAtMeta,
        startedAt.isAcceptableOrUnknown(data['started_at']!, _startedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_startedAtMeta);
    }
    if (data.containsKey('ended_at')) {
      context.handle(
        _endedAtMeta,
        endedAt.isAcceptableOrUnknown(data['ended_at']!, _endedAtMeta),
      );
    }
    if (data.containsKey('sample_count')) {
      context.handle(
        _sampleCountMeta,
        sampleCount.isAcceptableOrUnknown(
          data['sample_count']!,
          _sampleCountMeta,
        ),
      );
    }
    if (data.containsKey('metadata_json')) {
      context.handle(
        _metadataJsonMeta,
        metadataJson.isAcceptableOrUnknown(
          data['metadata_json']!,
          _metadataJsonMeta,
        ),
      );
    }
    if (data.containsKey('source_label')) {
      context.handle(
        _sourceLabelMeta,
        sourceLabel.isAcceptableOrUnknown(
          data['source_label']!,
          _sourceLabelMeta,
        ),
      );
    }
    if (data.containsKey('adapter_name')) {
      context.handle(
        _adapterNameMeta,
        adapterName.isAcceptableOrUnknown(
          data['adapter_name']!,
          _adapterNameMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  DriveSessionRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return DriveSessionRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      startedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}started_at'],
      )!,
      endedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}ended_at'],
      ),
      sampleCount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}sample_count'],
      )!,
      metadataJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}metadata_json'],
      ),
      sourceLabel: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}source_label'],
      ),
      adapterName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}adapter_name'],
      ),
    );
  }

  @override
  $DriveSessionsTable createAlias(String alias) {
    return $DriveSessionsTable(attachedDatabase, alias);
  }
}

class DriveSessionRow extends DataClass implements Insertable<DriveSessionRow> {
  final String id;
  final DateTime startedAt;
  final DateTime? endedAt;
  final int sampleCount;
  final String? metadataJson;
  final String? sourceLabel;
  final String? adapterName;
  const DriveSessionRow({
    required this.id,
    required this.startedAt,
    this.endedAt,
    required this.sampleCount,
    this.metadataJson,
    this.sourceLabel,
    this.adapterName,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['started_at'] = Variable<DateTime>(startedAt);
    if (!nullToAbsent || endedAt != null) {
      map['ended_at'] = Variable<DateTime>(endedAt);
    }
    map['sample_count'] = Variable<int>(sampleCount);
    if (!nullToAbsent || metadataJson != null) {
      map['metadata_json'] = Variable<String>(metadataJson);
    }
    if (!nullToAbsent || sourceLabel != null) {
      map['source_label'] = Variable<String>(sourceLabel);
    }
    if (!nullToAbsent || adapterName != null) {
      map['adapter_name'] = Variable<String>(adapterName);
    }
    return map;
  }

  DriveSessionsCompanion toCompanion(bool nullToAbsent) {
    return DriveSessionsCompanion(
      id: Value(id),
      startedAt: Value(startedAt),
      endedAt: endedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(endedAt),
      sampleCount: Value(sampleCount),
      metadataJson: metadataJson == null && nullToAbsent
          ? const Value.absent()
          : Value(metadataJson),
      sourceLabel: sourceLabel == null && nullToAbsent
          ? const Value.absent()
          : Value(sourceLabel),
      adapterName: adapterName == null && nullToAbsent
          ? const Value.absent()
          : Value(adapterName),
    );
  }

  factory DriveSessionRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return DriveSessionRow(
      id: serializer.fromJson<String>(json['id']),
      startedAt: serializer.fromJson<DateTime>(json['startedAt']),
      endedAt: serializer.fromJson<DateTime?>(json['endedAt']),
      sampleCount: serializer.fromJson<int>(json['sampleCount']),
      metadataJson: serializer.fromJson<String?>(json['metadataJson']),
      sourceLabel: serializer.fromJson<String?>(json['sourceLabel']),
      adapterName: serializer.fromJson<String?>(json['adapterName']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'startedAt': serializer.toJson<DateTime>(startedAt),
      'endedAt': serializer.toJson<DateTime?>(endedAt),
      'sampleCount': serializer.toJson<int>(sampleCount),
      'metadataJson': serializer.toJson<String?>(metadataJson),
      'sourceLabel': serializer.toJson<String?>(sourceLabel),
      'adapterName': serializer.toJson<String?>(adapterName),
    };
  }

  DriveSessionRow copyWith({
    String? id,
    DateTime? startedAt,
    Value<DateTime?> endedAt = const Value.absent(),
    int? sampleCount,
    Value<String?> metadataJson = const Value.absent(),
    Value<String?> sourceLabel = const Value.absent(),
    Value<String?> adapterName = const Value.absent(),
  }) => DriveSessionRow(
    id: id ?? this.id,
    startedAt: startedAt ?? this.startedAt,
    endedAt: endedAt.present ? endedAt.value : this.endedAt,
    sampleCount: sampleCount ?? this.sampleCount,
    metadataJson: metadataJson.present ? metadataJson.value : this.metadataJson,
    sourceLabel: sourceLabel.present ? sourceLabel.value : this.sourceLabel,
    adapterName: adapterName.present ? adapterName.value : this.adapterName,
  );
  DriveSessionRow copyWithCompanion(DriveSessionsCompanion data) {
    return DriveSessionRow(
      id: data.id.present ? data.id.value : this.id,
      startedAt: data.startedAt.present ? data.startedAt.value : this.startedAt,
      endedAt: data.endedAt.present ? data.endedAt.value : this.endedAt,
      sampleCount: data.sampleCount.present
          ? data.sampleCount.value
          : this.sampleCount,
      metadataJson: data.metadataJson.present
          ? data.metadataJson.value
          : this.metadataJson,
      sourceLabel: data.sourceLabel.present
          ? data.sourceLabel.value
          : this.sourceLabel,
      adapterName: data.adapterName.present
          ? data.adapterName.value
          : this.adapterName,
    );
  }

  @override
  String toString() {
    return (StringBuffer('DriveSessionRow(')
          ..write('id: $id, ')
          ..write('startedAt: $startedAt, ')
          ..write('endedAt: $endedAt, ')
          ..write('sampleCount: $sampleCount, ')
          ..write('metadataJson: $metadataJson, ')
          ..write('sourceLabel: $sourceLabel, ')
          ..write('adapterName: $adapterName')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    startedAt,
    endedAt,
    sampleCount,
    metadataJson,
    sourceLabel,
    adapterName,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is DriveSessionRow &&
          other.id == this.id &&
          other.startedAt == this.startedAt &&
          other.endedAt == this.endedAt &&
          other.sampleCount == this.sampleCount &&
          other.metadataJson == this.metadataJson &&
          other.sourceLabel == this.sourceLabel &&
          other.adapterName == this.adapterName);
}

class DriveSessionsCompanion extends UpdateCompanion<DriveSessionRow> {
  final Value<String> id;
  final Value<DateTime> startedAt;
  final Value<DateTime?> endedAt;
  final Value<int> sampleCount;
  final Value<String?> metadataJson;
  final Value<String?> sourceLabel;
  final Value<String?> adapterName;
  final Value<int> rowid;
  const DriveSessionsCompanion({
    this.id = const Value.absent(),
    this.startedAt = const Value.absent(),
    this.endedAt = const Value.absent(),
    this.sampleCount = const Value.absent(),
    this.metadataJson = const Value.absent(),
    this.sourceLabel = const Value.absent(),
    this.adapterName = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  DriveSessionsCompanion.insert({
    required String id,
    required DateTime startedAt,
    this.endedAt = const Value.absent(),
    this.sampleCount = const Value.absent(),
    this.metadataJson = const Value.absent(),
    this.sourceLabel = const Value.absent(),
    this.adapterName = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       startedAt = Value(startedAt);
  static Insertable<DriveSessionRow> custom({
    Expression<String>? id,
    Expression<DateTime>? startedAt,
    Expression<DateTime>? endedAt,
    Expression<int>? sampleCount,
    Expression<String>? metadataJson,
    Expression<String>? sourceLabel,
    Expression<String>? adapterName,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (startedAt != null) 'started_at': startedAt,
      if (endedAt != null) 'ended_at': endedAt,
      if (sampleCount != null) 'sample_count': sampleCount,
      if (metadataJson != null) 'metadata_json': metadataJson,
      if (sourceLabel != null) 'source_label': sourceLabel,
      if (adapterName != null) 'adapter_name': adapterName,
      if (rowid != null) 'rowid': rowid,
    });
  }

  DriveSessionsCompanion copyWith({
    Value<String>? id,
    Value<DateTime>? startedAt,
    Value<DateTime?>? endedAt,
    Value<int>? sampleCount,
    Value<String?>? metadataJson,
    Value<String?>? sourceLabel,
    Value<String?>? adapterName,
    Value<int>? rowid,
  }) {
    return DriveSessionsCompanion(
      id: id ?? this.id,
      startedAt: startedAt ?? this.startedAt,
      endedAt: endedAt ?? this.endedAt,
      sampleCount: sampleCount ?? this.sampleCount,
      metadataJson: metadataJson ?? this.metadataJson,
      sourceLabel: sourceLabel ?? this.sourceLabel,
      adapterName: adapterName ?? this.adapterName,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (startedAt.present) {
      map['started_at'] = Variable<DateTime>(startedAt.value);
    }
    if (endedAt.present) {
      map['ended_at'] = Variable<DateTime>(endedAt.value);
    }
    if (sampleCount.present) {
      map['sample_count'] = Variable<int>(sampleCount.value);
    }
    if (metadataJson.present) {
      map['metadata_json'] = Variable<String>(metadataJson.value);
    }
    if (sourceLabel.present) {
      map['source_label'] = Variable<String>(sourceLabel.value);
    }
    if (adapterName.present) {
      map['adapter_name'] = Variable<String>(adapterName.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('DriveSessionsCompanion(')
          ..write('id: $id, ')
          ..write('startedAt: $startedAt, ')
          ..write('endedAt: $endedAt, ')
          ..write('sampleCount: $sampleCount, ')
          ..write('metadataJson: $metadataJson, ')
          ..write('sourceLabel: $sourceLabel, ')
          ..write('adapterName: $adapterName, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $TelemetrySamplesTable extends TelemetrySamples
    with TableInfo<$TelemetrySamplesTable, TelemetrySampleRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $TelemetrySamplesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _sessionIdMeta = const VerificationMeta(
    'sessionId',
  );
  @override
  late final GeneratedColumn<String> sessionId = GeneratedColumn<String>(
    'session_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES drive_sessions (id)',
    ),
  );
  static const VerificationMeta _signalIdMeta = const VerificationMeta(
    'signalId',
  );
  @override
  late final GeneratedColumn<String> signalId = GeneratedColumn<String>(
    'signal_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _valueMeta = const VerificationMeta('value');
  @override
  late final GeneratedColumn<double> value = GeneratedColumn<double>(
    'value',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _unitMeta = const VerificationMeta('unit');
  @override
  late final GeneratedColumn<String> unit = GeneratedColumn<String>(
    'unit',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _timestampMeta = const VerificationMeta(
    'timestamp',
  );
  @override
  late final GeneratedColumn<DateTime> timestamp = GeneratedColumn<DateTime>(
    'timestamp',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _timestampMsMeta = const VerificationMeta(
    'timestampMs',
  );
  @override
  late final GeneratedColumn<int> timestampMs = GeneratedColumn<int>(
    'timestamp_ms',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _sourceMeta = const VerificationMeta('source');
  @override
  late final GeneratedColumn<String> source = GeneratedColumn<String>(
    'source',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _qualityMeta = const VerificationMeta(
    'quality',
  );
  @override
  late final GeneratedColumn<String> quality = GeneratedColumn<String>(
    'quality',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _rawResponseMeta = const VerificationMeta(
    'rawResponse',
  );
  @override
  late final GeneratedColumn<String> rawResponse = GeneratedColumn<String>(
    'raw_response',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _sequenceMeta = const VerificationMeta(
    'sequence',
  );
  @override
  late final GeneratedColumn<int> sequence = GeneratedColumn<int>(
    'sequence',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    sessionId,
    signalId,
    value,
    unit,
    timestamp,
    timestampMs,
    source,
    quality,
    rawResponse,
    sequence,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'telemetry_samples';
  @override
  VerificationContext validateIntegrity(
    Insertable<TelemetrySampleRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('session_id')) {
      context.handle(
        _sessionIdMeta,
        sessionId.isAcceptableOrUnknown(data['session_id']!, _sessionIdMeta),
      );
    } else if (isInserting) {
      context.missing(_sessionIdMeta);
    }
    if (data.containsKey('signal_id')) {
      context.handle(
        _signalIdMeta,
        signalId.isAcceptableOrUnknown(data['signal_id']!, _signalIdMeta),
      );
    } else if (isInserting) {
      context.missing(_signalIdMeta);
    }
    if (data.containsKey('value')) {
      context.handle(
        _valueMeta,
        value.isAcceptableOrUnknown(data['value']!, _valueMeta),
      );
    }
    if (data.containsKey('unit')) {
      context.handle(
        _unitMeta,
        unit.isAcceptableOrUnknown(data['unit']!, _unitMeta),
      );
    } else if (isInserting) {
      context.missing(_unitMeta);
    }
    if (data.containsKey('timestamp')) {
      context.handle(
        _timestampMeta,
        timestamp.isAcceptableOrUnknown(data['timestamp']!, _timestampMeta),
      );
    } else if (isInserting) {
      context.missing(_timestampMeta);
    }
    if (data.containsKey('timestamp_ms')) {
      context.handle(
        _timestampMsMeta,
        timestampMs.isAcceptableOrUnknown(
          data['timestamp_ms']!,
          _timestampMsMeta,
        ),
      );
    }
    if (data.containsKey('source')) {
      context.handle(
        _sourceMeta,
        source.isAcceptableOrUnknown(data['source']!, _sourceMeta),
      );
    } else if (isInserting) {
      context.missing(_sourceMeta);
    }
    if (data.containsKey('quality')) {
      context.handle(
        _qualityMeta,
        quality.isAcceptableOrUnknown(data['quality']!, _qualityMeta),
      );
    } else if (isInserting) {
      context.missing(_qualityMeta);
    }
    if (data.containsKey('raw_response')) {
      context.handle(
        _rawResponseMeta,
        rawResponse.isAcceptableOrUnknown(
          data['raw_response']!,
          _rawResponseMeta,
        ),
      );
    }
    if (data.containsKey('sequence')) {
      context.handle(
        _sequenceMeta,
        sequence.isAcceptableOrUnknown(data['sequence']!, _sequenceMeta),
      );
    } else if (isInserting) {
      context.missing(_sequenceMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  TelemetrySampleRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return TelemetrySampleRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      sessionId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}session_id'],
      )!,
      signalId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}signal_id'],
      )!,
      value: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}value'],
      ),
      unit: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}unit'],
      )!,
      timestamp: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}timestamp'],
      )!,
      timestampMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}timestamp_ms'],
      ),
      source: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}source'],
      )!,
      quality: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}quality'],
      )!,
      rawResponse: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}raw_response'],
      ),
      sequence: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}sequence'],
      )!,
    );
  }

  @override
  $TelemetrySamplesTable createAlias(String alias) {
    return $TelemetrySamplesTable(attachedDatabase, alias);
  }
}

class TelemetrySampleRow extends DataClass
    implements Insertable<TelemetrySampleRow> {
  final int id;
  final String sessionId;
  final String signalId;
  final double? value;
  final String unit;
  final DateTime timestamp;
  final int? timestampMs;
  final String source;
  final String quality;
  final String? rawResponse;
  final int sequence;
  const TelemetrySampleRow({
    required this.id,
    required this.sessionId,
    required this.signalId,
    this.value,
    required this.unit,
    required this.timestamp,
    this.timestampMs,
    required this.source,
    required this.quality,
    this.rawResponse,
    required this.sequence,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['session_id'] = Variable<String>(sessionId);
    map['signal_id'] = Variable<String>(signalId);
    if (!nullToAbsent || value != null) {
      map['value'] = Variable<double>(value);
    }
    map['unit'] = Variable<String>(unit);
    map['timestamp'] = Variable<DateTime>(timestamp);
    if (!nullToAbsent || timestampMs != null) {
      map['timestamp_ms'] = Variable<int>(timestampMs);
    }
    map['source'] = Variable<String>(source);
    map['quality'] = Variable<String>(quality);
    if (!nullToAbsent || rawResponse != null) {
      map['raw_response'] = Variable<String>(rawResponse);
    }
    map['sequence'] = Variable<int>(sequence);
    return map;
  }

  TelemetrySamplesCompanion toCompanion(bool nullToAbsent) {
    return TelemetrySamplesCompanion(
      id: Value(id),
      sessionId: Value(sessionId),
      signalId: Value(signalId),
      value: value == null && nullToAbsent
          ? const Value.absent()
          : Value(value),
      unit: Value(unit),
      timestamp: Value(timestamp),
      timestampMs: timestampMs == null && nullToAbsent
          ? const Value.absent()
          : Value(timestampMs),
      source: Value(source),
      quality: Value(quality),
      rawResponse: rawResponse == null && nullToAbsent
          ? const Value.absent()
          : Value(rawResponse),
      sequence: Value(sequence),
    );
  }

  factory TelemetrySampleRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return TelemetrySampleRow(
      id: serializer.fromJson<int>(json['id']),
      sessionId: serializer.fromJson<String>(json['sessionId']),
      signalId: serializer.fromJson<String>(json['signalId']),
      value: serializer.fromJson<double?>(json['value']),
      unit: serializer.fromJson<String>(json['unit']),
      timestamp: serializer.fromJson<DateTime>(json['timestamp']),
      timestampMs: serializer.fromJson<int?>(json['timestampMs']),
      source: serializer.fromJson<String>(json['source']),
      quality: serializer.fromJson<String>(json['quality']),
      rawResponse: serializer.fromJson<String?>(json['rawResponse']),
      sequence: serializer.fromJson<int>(json['sequence']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'sessionId': serializer.toJson<String>(sessionId),
      'signalId': serializer.toJson<String>(signalId),
      'value': serializer.toJson<double?>(value),
      'unit': serializer.toJson<String>(unit),
      'timestamp': serializer.toJson<DateTime>(timestamp),
      'timestampMs': serializer.toJson<int?>(timestampMs),
      'source': serializer.toJson<String>(source),
      'quality': serializer.toJson<String>(quality),
      'rawResponse': serializer.toJson<String?>(rawResponse),
      'sequence': serializer.toJson<int>(sequence),
    };
  }

  TelemetrySampleRow copyWith({
    int? id,
    String? sessionId,
    String? signalId,
    Value<double?> value = const Value.absent(),
    String? unit,
    DateTime? timestamp,
    Value<int?> timestampMs = const Value.absent(),
    String? source,
    String? quality,
    Value<String?> rawResponse = const Value.absent(),
    int? sequence,
  }) => TelemetrySampleRow(
    id: id ?? this.id,
    sessionId: sessionId ?? this.sessionId,
    signalId: signalId ?? this.signalId,
    value: value.present ? value.value : this.value,
    unit: unit ?? this.unit,
    timestamp: timestamp ?? this.timestamp,
    timestampMs: timestampMs.present ? timestampMs.value : this.timestampMs,
    source: source ?? this.source,
    quality: quality ?? this.quality,
    rawResponse: rawResponse.present ? rawResponse.value : this.rawResponse,
    sequence: sequence ?? this.sequence,
  );
  TelemetrySampleRow copyWithCompanion(TelemetrySamplesCompanion data) {
    return TelemetrySampleRow(
      id: data.id.present ? data.id.value : this.id,
      sessionId: data.sessionId.present ? data.sessionId.value : this.sessionId,
      signalId: data.signalId.present ? data.signalId.value : this.signalId,
      value: data.value.present ? data.value.value : this.value,
      unit: data.unit.present ? data.unit.value : this.unit,
      timestamp: data.timestamp.present ? data.timestamp.value : this.timestamp,
      timestampMs: data.timestampMs.present
          ? data.timestampMs.value
          : this.timestampMs,
      source: data.source.present ? data.source.value : this.source,
      quality: data.quality.present ? data.quality.value : this.quality,
      rawResponse: data.rawResponse.present
          ? data.rawResponse.value
          : this.rawResponse,
      sequence: data.sequence.present ? data.sequence.value : this.sequence,
    );
  }

  @override
  String toString() {
    return (StringBuffer('TelemetrySampleRow(')
          ..write('id: $id, ')
          ..write('sessionId: $sessionId, ')
          ..write('signalId: $signalId, ')
          ..write('value: $value, ')
          ..write('unit: $unit, ')
          ..write('timestamp: $timestamp, ')
          ..write('timestampMs: $timestampMs, ')
          ..write('source: $source, ')
          ..write('quality: $quality, ')
          ..write('rawResponse: $rawResponse, ')
          ..write('sequence: $sequence')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    sessionId,
    signalId,
    value,
    unit,
    timestamp,
    timestampMs,
    source,
    quality,
    rawResponse,
    sequence,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is TelemetrySampleRow &&
          other.id == this.id &&
          other.sessionId == this.sessionId &&
          other.signalId == this.signalId &&
          other.value == this.value &&
          other.unit == this.unit &&
          other.timestamp == this.timestamp &&
          other.timestampMs == this.timestampMs &&
          other.source == this.source &&
          other.quality == this.quality &&
          other.rawResponse == this.rawResponse &&
          other.sequence == this.sequence);
}

class TelemetrySamplesCompanion extends UpdateCompanion<TelemetrySampleRow> {
  final Value<int> id;
  final Value<String> sessionId;
  final Value<String> signalId;
  final Value<double?> value;
  final Value<String> unit;
  final Value<DateTime> timestamp;
  final Value<int?> timestampMs;
  final Value<String> source;
  final Value<String> quality;
  final Value<String?> rawResponse;
  final Value<int> sequence;
  const TelemetrySamplesCompanion({
    this.id = const Value.absent(),
    this.sessionId = const Value.absent(),
    this.signalId = const Value.absent(),
    this.value = const Value.absent(),
    this.unit = const Value.absent(),
    this.timestamp = const Value.absent(),
    this.timestampMs = const Value.absent(),
    this.source = const Value.absent(),
    this.quality = const Value.absent(),
    this.rawResponse = const Value.absent(),
    this.sequence = const Value.absent(),
  });
  TelemetrySamplesCompanion.insert({
    this.id = const Value.absent(),
    required String sessionId,
    required String signalId,
    this.value = const Value.absent(),
    required String unit,
    required DateTime timestamp,
    this.timestampMs = const Value.absent(),
    required String source,
    required String quality,
    this.rawResponse = const Value.absent(),
    required int sequence,
  }) : sessionId = Value(sessionId),
       signalId = Value(signalId),
       unit = Value(unit),
       timestamp = Value(timestamp),
       source = Value(source),
       quality = Value(quality),
       sequence = Value(sequence);
  static Insertable<TelemetrySampleRow> custom({
    Expression<int>? id,
    Expression<String>? sessionId,
    Expression<String>? signalId,
    Expression<double>? value,
    Expression<String>? unit,
    Expression<DateTime>? timestamp,
    Expression<int>? timestampMs,
    Expression<String>? source,
    Expression<String>? quality,
    Expression<String>? rawResponse,
    Expression<int>? sequence,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (sessionId != null) 'session_id': sessionId,
      if (signalId != null) 'signal_id': signalId,
      if (value != null) 'value': value,
      if (unit != null) 'unit': unit,
      if (timestamp != null) 'timestamp': timestamp,
      if (timestampMs != null) 'timestamp_ms': timestampMs,
      if (source != null) 'source': source,
      if (quality != null) 'quality': quality,
      if (rawResponse != null) 'raw_response': rawResponse,
      if (sequence != null) 'sequence': sequence,
    });
  }

  TelemetrySamplesCompanion copyWith({
    Value<int>? id,
    Value<String>? sessionId,
    Value<String>? signalId,
    Value<double?>? value,
    Value<String>? unit,
    Value<DateTime>? timestamp,
    Value<int?>? timestampMs,
    Value<String>? source,
    Value<String>? quality,
    Value<String?>? rawResponse,
    Value<int>? sequence,
  }) {
    return TelemetrySamplesCompanion(
      id: id ?? this.id,
      sessionId: sessionId ?? this.sessionId,
      signalId: signalId ?? this.signalId,
      value: value ?? this.value,
      unit: unit ?? this.unit,
      timestamp: timestamp ?? this.timestamp,
      timestampMs: timestampMs ?? this.timestampMs,
      source: source ?? this.source,
      quality: quality ?? this.quality,
      rawResponse: rawResponse ?? this.rawResponse,
      sequence: sequence ?? this.sequence,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (sessionId.present) {
      map['session_id'] = Variable<String>(sessionId.value);
    }
    if (signalId.present) {
      map['signal_id'] = Variable<String>(signalId.value);
    }
    if (value.present) {
      map['value'] = Variable<double>(value.value);
    }
    if (unit.present) {
      map['unit'] = Variable<String>(unit.value);
    }
    if (timestamp.present) {
      map['timestamp'] = Variable<DateTime>(timestamp.value);
    }
    if (timestampMs.present) {
      map['timestamp_ms'] = Variable<int>(timestampMs.value);
    }
    if (source.present) {
      map['source'] = Variable<String>(source.value);
    }
    if (quality.present) {
      map['quality'] = Variable<String>(quality.value);
    }
    if (rawResponse.present) {
      map['raw_response'] = Variable<String>(rawResponse.value);
    }
    if (sequence.present) {
      map['sequence'] = Variable<int>(sequence.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('TelemetrySamplesCompanion(')
          ..write('id: $id, ')
          ..write('sessionId: $sessionId, ')
          ..write('signalId: $signalId, ')
          ..write('value: $value, ')
          ..write('unit: $unit, ')
          ..write('timestamp: $timestamp, ')
          ..write('timestampMs: $timestampMs, ')
          ..write('source: $source, ')
          ..write('quality: $quality, ')
          ..write('rawResponse: $rawResponse, ')
          ..write('sequence: $sequence')
          ..write(')'))
        .toString();
  }
}

class $DtcRecordsTable extends DtcRecords
    with TableInfo<$DtcRecordsTable, DtcRecord> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $DtcRecordsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _sessionIdMeta = const VerificationMeta(
    'sessionId',
  );
  @override
  late final GeneratedColumn<String> sessionId = GeneratedColumn<String>(
    'session_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES drive_sessions (id)',
    ),
  );
  static const VerificationMeta _codeMeta = const VerificationMeta('code');
  @override
  late final GeneratedColumn<String> code = GeneratedColumn<String>(
    'code',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  @override
  late final GeneratedColumn<String> status = GeneratedColumn<String>(
    'status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _readAtMeta = const VerificationMeta('readAt');
  @override
  late final GeneratedColumn<DateTime> readAt = GeneratedColumn<DateTime>(
    'read_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _descriptionMeta = const VerificationMeta(
    'description',
  );
  @override
  late final GeneratedColumn<String> description = GeneratedColumn<String>(
    'description',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    sessionId,
    code,
    status,
    readAt,
    description,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'dtc_records';
  @override
  VerificationContext validateIntegrity(
    Insertable<DtcRecord> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('session_id')) {
      context.handle(
        _sessionIdMeta,
        sessionId.isAcceptableOrUnknown(data['session_id']!, _sessionIdMeta),
      );
    }
    if (data.containsKey('code')) {
      context.handle(
        _codeMeta,
        code.isAcceptableOrUnknown(data['code']!, _codeMeta),
      );
    } else if (isInserting) {
      context.missing(_codeMeta);
    }
    if (data.containsKey('status')) {
      context.handle(
        _statusMeta,
        status.isAcceptableOrUnknown(data['status']!, _statusMeta),
      );
    } else if (isInserting) {
      context.missing(_statusMeta);
    }
    if (data.containsKey('read_at')) {
      context.handle(
        _readAtMeta,
        readAt.isAcceptableOrUnknown(data['read_at']!, _readAtMeta),
      );
    } else if (isInserting) {
      context.missing(_readAtMeta);
    }
    if (data.containsKey('description')) {
      context.handle(
        _descriptionMeta,
        description.isAcceptableOrUnknown(
          data['description']!,
          _descriptionMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  DtcRecord map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return DtcRecord(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      sessionId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}session_id'],
      ),
      code: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}code'],
      )!,
      status: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}status'],
      )!,
      readAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}read_at'],
      )!,
      description: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}description'],
      ),
    );
  }

  @override
  $DtcRecordsTable createAlias(String alias) {
    return $DtcRecordsTable(attachedDatabase, alias);
  }
}

class DtcRecord extends DataClass implements Insertable<DtcRecord> {
  final int id;
  final String? sessionId;
  final String code;
  final String status;
  final DateTime readAt;
  final String? description;
  const DtcRecord({
    required this.id,
    this.sessionId,
    required this.code,
    required this.status,
    required this.readAt,
    this.description,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    if (!nullToAbsent || sessionId != null) {
      map['session_id'] = Variable<String>(sessionId);
    }
    map['code'] = Variable<String>(code);
    map['status'] = Variable<String>(status);
    map['read_at'] = Variable<DateTime>(readAt);
    if (!nullToAbsent || description != null) {
      map['description'] = Variable<String>(description);
    }
    return map;
  }

  DtcRecordsCompanion toCompanion(bool nullToAbsent) {
    return DtcRecordsCompanion(
      id: Value(id),
      sessionId: sessionId == null && nullToAbsent
          ? const Value.absent()
          : Value(sessionId),
      code: Value(code),
      status: Value(status),
      readAt: Value(readAt),
      description: description == null && nullToAbsent
          ? const Value.absent()
          : Value(description),
    );
  }

  factory DtcRecord.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return DtcRecord(
      id: serializer.fromJson<int>(json['id']),
      sessionId: serializer.fromJson<String?>(json['sessionId']),
      code: serializer.fromJson<String>(json['code']),
      status: serializer.fromJson<String>(json['status']),
      readAt: serializer.fromJson<DateTime>(json['readAt']),
      description: serializer.fromJson<String?>(json['description']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'sessionId': serializer.toJson<String?>(sessionId),
      'code': serializer.toJson<String>(code),
      'status': serializer.toJson<String>(status),
      'readAt': serializer.toJson<DateTime>(readAt),
      'description': serializer.toJson<String?>(description),
    };
  }

  DtcRecord copyWith({
    int? id,
    Value<String?> sessionId = const Value.absent(),
    String? code,
    String? status,
    DateTime? readAt,
    Value<String?> description = const Value.absent(),
  }) => DtcRecord(
    id: id ?? this.id,
    sessionId: sessionId.present ? sessionId.value : this.sessionId,
    code: code ?? this.code,
    status: status ?? this.status,
    readAt: readAt ?? this.readAt,
    description: description.present ? description.value : this.description,
  );
  DtcRecord copyWithCompanion(DtcRecordsCompanion data) {
    return DtcRecord(
      id: data.id.present ? data.id.value : this.id,
      sessionId: data.sessionId.present ? data.sessionId.value : this.sessionId,
      code: data.code.present ? data.code.value : this.code,
      status: data.status.present ? data.status.value : this.status,
      readAt: data.readAt.present ? data.readAt.value : this.readAt,
      description: data.description.present
          ? data.description.value
          : this.description,
    );
  }

  @override
  String toString() {
    return (StringBuffer('DtcRecord(')
          ..write('id: $id, ')
          ..write('sessionId: $sessionId, ')
          ..write('code: $code, ')
          ..write('status: $status, ')
          ..write('readAt: $readAt, ')
          ..write('description: $description')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, sessionId, code, status, readAt, description);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is DtcRecord &&
          other.id == this.id &&
          other.sessionId == this.sessionId &&
          other.code == this.code &&
          other.status == this.status &&
          other.readAt == this.readAt &&
          other.description == this.description);
}

class DtcRecordsCompanion extends UpdateCompanion<DtcRecord> {
  final Value<int> id;
  final Value<String?> sessionId;
  final Value<String> code;
  final Value<String> status;
  final Value<DateTime> readAt;
  final Value<String?> description;
  const DtcRecordsCompanion({
    this.id = const Value.absent(),
    this.sessionId = const Value.absent(),
    this.code = const Value.absent(),
    this.status = const Value.absent(),
    this.readAt = const Value.absent(),
    this.description = const Value.absent(),
  });
  DtcRecordsCompanion.insert({
    this.id = const Value.absent(),
    this.sessionId = const Value.absent(),
    required String code,
    required String status,
    required DateTime readAt,
    this.description = const Value.absent(),
  }) : code = Value(code),
       status = Value(status),
       readAt = Value(readAt);
  static Insertable<DtcRecord> custom({
    Expression<int>? id,
    Expression<String>? sessionId,
    Expression<String>? code,
    Expression<String>? status,
    Expression<DateTime>? readAt,
    Expression<String>? description,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (sessionId != null) 'session_id': sessionId,
      if (code != null) 'code': code,
      if (status != null) 'status': status,
      if (readAt != null) 'read_at': readAt,
      if (description != null) 'description': description,
    });
  }

  DtcRecordsCompanion copyWith({
    Value<int>? id,
    Value<String?>? sessionId,
    Value<String>? code,
    Value<String>? status,
    Value<DateTime>? readAt,
    Value<String?>? description,
  }) {
    return DtcRecordsCompanion(
      id: id ?? this.id,
      sessionId: sessionId ?? this.sessionId,
      code: code ?? this.code,
      status: status ?? this.status,
      readAt: readAt ?? this.readAt,
      description: description ?? this.description,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (sessionId.present) {
      map['session_id'] = Variable<String>(sessionId.value);
    }
    if (code.present) {
      map['code'] = Variable<String>(code.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (readAt.present) {
      map['read_at'] = Variable<DateTime>(readAt.value);
    }
    if (description.present) {
      map['description'] = Variable<String>(description.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('DtcRecordsCompanion(')
          ..write('id: $id, ')
          ..write('sessionId: $sessionId, ')
          ..write('code: $code, ')
          ..write('status: $status, ')
          ..write('readAt: $readAt, ')
          ..write('description: $description')
          ..write(')'))
        .toString();
  }
}

class $VehicleProfilesTable extends VehicleProfiles
    with TableInfo<$VehicleProfilesTable, VehicleProfile> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $VehicleProfilesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _schemaVersionMeta = const VerificationMeta(
    'schemaVersion',
  );
  @override
  late final GeneratedColumn<int> schemaVersion = GeneratedColumn<int>(
    'schema_version',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _payloadJsonMeta = const VerificationMeta(
    'payloadJson',
  );
  @override
  late final GeneratedColumn<String> payloadJson = GeneratedColumn<String>(
    'payload_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _importedAtMeta = const VerificationMeta(
    'importedAt',
  );
  @override
  late final GeneratedColumn<DateTime> importedAt = GeneratedColumn<DateTime>(
    'imported_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    schemaVersion,
    name,
    payloadJson,
    importedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'vehicle_profiles';
  @override
  VerificationContext validateIntegrity(
    Insertable<VehicleProfile> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('schema_version')) {
      context.handle(
        _schemaVersionMeta,
        schemaVersion.isAcceptableOrUnknown(
          data['schema_version']!,
          _schemaVersionMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_schemaVersionMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('payload_json')) {
      context.handle(
        _payloadJsonMeta,
        payloadJson.isAcceptableOrUnknown(
          data['payload_json']!,
          _payloadJsonMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_payloadJsonMeta);
    }
    if (data.containsKey('imported_at')) {
      context.handle(
        _importedAtMeta,
        importedAt.isAcceptableOrUnknown(data['imported_at']!, _importedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_importedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  VehicleProfile map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return VehicleProfile(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      schemaVersion: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}schema_version'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      payloadJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}payload_json'],
      )!,
      importedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}imported_at'],
      )!,
    );
  }

  @override
  $VehicleProfilesTable createAlias(String alias) {
    return $VehicleProfilesTable(attachedDatabase, alias);
  }
}

class VehicleProfile extends DataClass implements Insertable<VehicleProfile> {
  final String id;
  final int schemaVersion;
  final String name;
  final String payloadJson;
  final DateTime importedAt;
  const VehicleProfile({
    required this.id,
    required this.schemaVersion,
    required this.name,
    required this.payloadJson,
    required this.importedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['schema_version'] = Variable<int>(schemaVersion);
    map['name'] = Variable<String>(name);
    map['payload_json'] = Variable<String>(payloadJson);
    map['imported_at'] = Variable<DateTime>(importedAt);
    return map;
  }

  VehicleProfilesCompanion toCompanion(bool nullToAbsent) {
    return VehicleProfilesCompanion(
      id: Value(id),
      schemaVersion: Value(schemaVersion),
      name: Value(name),
      payloadJson: Value(payloadJson),
      importedAt: Value(importedAt),
    );
  }

  factory VehicleProfile.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return VehicleProfile(
      id: serializer.fromJson<String>(json['id']),
      schemaVersion: serializer.fromJson<int>(json['schemaVersion']),
      name: serializer.fromJson<String>(json['name']),
      payloadJson: serializer.fromJson<String>(json['payloadJson']),
      importedAt: serializer.fromJson<DateTime>(json['importedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'schemaVersion': serializer.toJson<int>(schemaVersion),
      'name': serializer.toJson<String>(name),
      'payloadJson': serializer.toJson<String>(payloadJson),
      'importedAt': serializer.toJson<DateTime>(importedAt),
    };
  }

  VehicleProfile copyWith({
    String? id,
    int? schemaVersion,
    String? name,
    String? payloadJson,
    DateTime? importedAt,
  }) => VehicleProfile(
    id: id ?? this.id,
    schemaVersion: schemaVersion ?? this.schemaVersion,
    name: name ?? this.name,
    payloadJson: payloadJson ?? this.payloadJson,
    importedAt: importedAt ?? this.importedAt,
  );
  VehicleProfile copyWithCompanion(VehicleProfilesCompanion data) {
    return VehicleProfile(
      id: data.id.present ? data.id.value : this.id,
      schemaVersion: data.schemaVersion.present
          ? data.schemaVersion.value
          : this.schemaVersion,
      name: data.name.present ? data.name.value : this.name,
      payloadJson: data.payloadJson.present
          ? data.payloadJson.value
          : this.payloadJson,
      importedAt: data.importedAt.present
          ? data.importedAt.value
          : this.importedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('VehicleProfile(')
          ..write('id: $id, ')
          ..write('schemaVersion: $schemaVersion, ')
          ..write('name: $name, ')
          ..write('payloadJson: $payloadJson, ')
          ..write('importedAt: $importedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, schemaVersion, name, payloadJson, importedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is VehicleProfile &&
          other.id == this.id &&
          other.schemaVersion == this.schemaVersion &&
          other.name == this.name &&
          other.payloadJson == this.payloadJson &&
          other.importedAt == this.importedAt);
}

class VehicleProfilesCompanion extends UpdateCompanion<VehicleProfile> {
  final Value<String> id;
  final Value<int> schemaVersion;
  final Value<String> name;
  final Value<String> payloadJson;
  final Value<DateTime> importedAt;
  final Value<int> rowid;
  const VehicleProfilesCompanion({
    this.id = const Value.absent(),
    this.schemaVersion = const Value.absent(),
    this.name = const Value.absent(),
    this.payloadJson = const Value.absent(),
    this.importedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  VehicleProfilesCompanion.insert({
    required String id,
    required int schemaVersion,
    required String name,
    required String payloadJson,
    required DateTime importedAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       schemaVersion = Value(schemaVersion),
       name = Value(name),
       payloadJson = Value(payloadJson),
       importedAt = Value(importedAt);
  static Insertable<VehicleProfile> custom({
    Expression<String>? id,
    Expression<int>? schemaVersion,
    Expression<String>? name,
    Expression<String>? payloadJson,
    Expression<DateTime>? importedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (schemaVersion != null) 'schema_version': schemaVersion,
      if (name != null) 'name': name,
      if (payloadJson != null) 'payload_json': payloadJson,
      if (importedAt != null) 'imported_at': importedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  VehicleProfilesCompanion copyWith({
    Value<String>? id,
    Value<int>? schemaVersion,
    Value<String>? name,
    Value<String>? payloadJson,
    Value<DateTime>? importedAt,
    Value<int>? rowid,
  }) {
    return VehicleProfilesCompanion(
      id: id ?? this.id,
      schemaVersion: schemaVersion ?? this.schemaVersion,
      name: name ?? this.name,
      payloadJson: payloadJson ?? this.payloadJson,
      importedAt: importedAt ?? this.importedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (schemaVersion.present) {
      map['schema_version'] = Variable<int>(schemaVersion.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (payloadJson.present) {
      map['payload_json'] = Variable<String>(payloadJson.value);
    }
    if (importedAt.present) {
      map['imported_at'] = Variable<DateTime>(importedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('VehicleProfilesCompanion(')
          ..write('id: $id, ')
          ..write('schemaVersion: $schemaVersion, ')
          ..write('name: $name, ')
          ..write('payloadJson: $payloadJson, ')
          ..write('importedAt: $importedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $DashboardLayoutsTable extends DashboardLayouts
    with TableInfo<$DashboardLayoutsTable, DashboardLayout> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $DashboardLayoutsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _schemaVersionMeta = const VerificationMeta(
    'schemaVersion',
  );
  @override
  late final GeneratedColumn<int> schemaVersion = GeneratedColumn<int>(
    'schema_version',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _payloadJsonMeta = const VerificationMeta(
    'payloadJson',
  );
  @override
  late final GeneratedColumn<String> payloadJson = GeneratedColumn<String>(
    'payload_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    schemaVersion,
    name,
    payloadJson,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'dashboard_layouts';
  @override
  VerificationContext validateIntegrity(
    Insertable<DashboardLayout> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('schema_version')) {
      context.handle(
        _schemaVersionMeta,
        schemaVersion.isAcceptableOrUnknown(
          data['schema_version']!,
          _schemaVersionMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_schemaVersionMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('payload_json')) {
      context.handle(
        _payloadJsonMeta,
        payloadJson.isAcceptableOrUnknown(
          data['payload_json']!,
          _payloadJsonMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_payloadJsonMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  DashboardLayout map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return DashboardLayout(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      schemaVersion: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}schema_version'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      payloadJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}payload_json'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $DashboardLayoutsTable createAlias(String alias) {
    return $DashboardLayoutsTable(attachedDatabase, alias);
  }
}

class DashboardLayout extends DataClass implements Insertable<DashboardLayout> {
  final String id;
  final int schemaVersion;
  final String name;
  final String payloadJson;
  final DateTime updatedAt;
  const DashboardLayout({
    required this.id,
    required this.schemaVersion,
    required this.name,
    required this.payloadJson,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['schema_version'] = Variable<int>(schemaVersion);
    map['name'] = Variable<String>(name);
    map['payload_json'] = Variable<String>(payloadJson);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  DashboardLayoutsCompanion toCompanion(bool nullToAbsent) {
    return DashboardLayoutsCompanion(
      id: Value(id),
      schemaVersion: Value(schemaVersion),
      name: Value(name),
      payloadJson: Value(payloadJson),
      updatedAt: Value(updatedAt),
    );
  }

  factory DashboardLayout.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return DashboardLayout(
      id: serializer.fromJson<String>(json['id']),
      schemaVersion: serializer.fromJson<int>(json['schemaVersion']),
      name: serializer.fromJson<String>(json['name']),
      payloadJson: serializer.fromJson<String>(json['payloadJson']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'schemaVersion': serializer.toJson<int>(schemaVersion),
      'name': serializer.toJson<String>(name),
      'payloadJson': serializer.toJson<String>(payloadJson),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  DashboardLayout copyWith({
    String? id,
    int? schemaVersion,
    String? name,
    String? payloadJson,
    DateTime? updatedAt,
  }) => DashboardLayout(
    id: id ?? this.id,
    schemaVersion: schemaVersion ?? this.schemaVersion,
    name: name ?? this.name,
    payloadJson: payloadJson ?? this.payloadJson,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  DashboardLayout copyWithCompanion(DashboardLayoutsCompanion data) {
    return DashboardLayout(
      id: data.id.present ? data.id.value : this.id,
      schemaVersion: data.schemaVersion.present
          ? data.schemaVersion.value
          : this.schemaVersion,
      name: data.name.present ? data.name.value : this.name,
      payloadJson: data.payloadJson.present
          ? data.payloadJson.value
          : this.payloadJson,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('DashboardLayout(')
          ..write('id: $id, ')
          ..write('schemaVersion: $schemaVersion, ')
          ..write('name: $name, ')
          ..write('payloadJson: $payloadJson, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, schemaVersion, name, payloadJson, updatedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is DashboardLayout &&
          other.id == this.id &&
          other.schemaVersion == this.schemaVersion &&
          other.name == this.name &&
          other.payloadJson == this.payloadJson &&
          other.updatedAt == this.updatedAt);
}

class DashboardLayoutsCompanion extends UpdateCompanion<DashboardLayout> {
  final Value<String> id;
  final Value<int> schemaVersion;
  final Value<String> name;
  final Value<String> payloadJson;
  final Value<DateTime> updatedAt;
  final Value<int> rowid;
  const DashboardLayoutsCompanion({
    this.id = const Value.absent(),
    this.schemaVersion = const Value.absent(),
    this.name = const Value.absent(),
    this.payloadJson = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  DashboardLayoutsCompanion.insert({
    required String id,
    required int schemaVersion,
    required String name,
    required String payloadJson,
    required DateTime updatedAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       schemaVersion = Value(schemaVersion),
       name = Value(name),
       payloadJson = Value(payloadJson),
       updatedAt = Value(updatedAt);
  static Insertable<DashboardLayout> custom({
    Expression<String>? id,
    Expression<int>? schemaVersion,
    Expression<String>? name,
    Expression<String>? payloadJson,
    Expression<DateTime>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (schemaVersion != null) 'schema_version': schemaVersion,
      if (name != null) 'name': name,
      if (payloadJson != null) 'payload_json': payloadJson,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  DashboardLayoutsCompanion copyWith({
    Value<String>? id,
    Value<int>? schemaVersion,
    Value<String>? name,
    Value<String>? payloadJson,
    Value<DateTime>? updatedAt,
    Value<int>? rowid,
  }) {
    return DashboardLayoutsCompanion(
      id: id ?? this.id,
      schemaVersion: schemaVersion ?? this.schemaVersion,
      name: name ?? this.name,
      payloadJson: payloadJson ?? this.payloadJson,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (schemaVersion.present) {
      map['schema_version'] = Variable<int>(schemaVersion.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (payloadJson.present) {
      map['payload_json'] = Variable<String>(payloadJson.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('DashboardLayoutsCompanion(')
          ..write('id: $id, ')
          ..write('schemaVersion: $schemaVersion, ')
          ..write('name: $name, ')
          ..write('payloadJson: $payloadJson, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $DashboardLibrariesTable extends DashboardLibraries
    with TableInfo<$DashboardLibrariesTable, DashboardLibrary> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $DashboardLibrariesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _payloadJsonMeta = const VerificationMeta(
    'payloadJson',
  );
  @override
  late final GeneratedColumn<String> payloadJson = GeneratedColumn<String>(
    'payload_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [id, payloadJson, updatedAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'dashboard_libraries';
  @override
  VerificationContext validateIntegrity(
    Insertable<DashboardLibrary> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('payload_json')) {
      context.handle(
        _payloadJsonMeta,
        payloadJson.isAcceptableOrUnknown(
          data['payload_json']!,
          _payloadJsonMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_payloadJsonMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  DashboardLibrary map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return DashboardLibrary(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      payloadJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}payload_json'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $DashboardLibrariesTable createAlias(String alias) {
    return $DashboardLibrariesTable(attachedDatabase, alias);
  }
}

class DashboardLibrary extends DataClass
    implements Insertable<DashboardLibrary> {
  final String id;
  final String payloadJson;
  final DateTime updatedAt;
  const DashboardLibrary({
    required this.id,
    required this.payloadJson,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['payload_json'] = Variable<String>(payloadJson);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  DashboardLibrariesCompanion toCompanion(bool nullToAbsent) {
    return DashboardLibrariesCompanion(
      id: Value(id),
      payloadJson: Value(payloadJson),
      updatedAt: Value(updatedAt),
    );
  }

  factory DashboardLibrary.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return DashboardLibrary(
      id: serializer.fromJson<String>(json['id']),
      payloadJson: serializer.fromJson<String>(json['payloadJson']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'payloadJson': serializer.toJson<String>(payloadJson),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  DashboardLibrary copyWith({
    String? id,
    String? payloadJson,
    DateTime? updatedAt,
  }) => DashboardLibrary(
    id: id ?? this.id,
    payloadJson: payloadJson ?? this.payloadJson,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  DashboardLibrary copyWithCompanion(DashboardLibrariesCompanion data) {
    return DashboardLibrary(
      id: data.id.present ? data.id.value : this.id,
      payloadJson: data.payloadJson.present
          ? data.payloadJson.value
          : this.payloadJson,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('DashboardLibrary(')
          ..write('id: $id, ')
          ..write('payloadJson: $payloadJson, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, payloadJson, updatedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is DashboardLibrary &&
          other.id == this.id &&
          other.payloadJson == this.payloadJson &&
          other.updatedAt == this.updatedAt);
}

class DashboardLibrariesCompanion extends UpdateCompanion<DashboardLibrary> {
  final Value<String> id;
  final Value<String> payloadJson;
  final Value<DateTime> updatedAt;
  final Value<int> rowid;
  const DashboardLibrariesCompanion({
    this.id = const Value.absent(),
    this.payloadJson = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  DashboardLibrariesCompanion.insert({
    required String id,
    required String payloadJson,
    required DateTime updatedAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       payloadJson = Value(payloadJson),
       updatedAt = Value(updatedAt);
  static Insertable<DashboardLibrary> custom({
    Expression<String>? id,
    Expression<String>? payloadJson,
    Expression<DateTime>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (payloadJson != null) 'payload_json': payloadJson,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  DashboardLibrariesCompanion copyWith({
    Value<String>? id,
    Value<String>? payloadJson,
    Value<DateTime>? updatedAt,
    Value<int>? rowid,
  }) {
    return DashboardLibrariesCompanion(
      id: id ?? this.id,
      payloadJson: payloadJson ?? this.payloadJson,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (payloadJson.present) {
      map['payload_json'] = Variable<String>(payloadJson.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('DashboardLibrariesCompanion(')
          ..write('id: $id, ')
          ..write('payloadJson: $payloadJson, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $AuditEventsTable extends AuditEvents
    with TableInfo<$AuditEventsTable, AuditEvent> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $AuditEventsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _eventTypeMeta = const VerificationMeta(
    'eventType',
  );
  @override
  late final GeneratedColumn<String> eventType = GeneratedColumn<String>(
    'event_type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _messageMeta = const VerificationMeta(
    'message',
  );
  @override
  late final GeneratedColumn<String> message = GeneratedColumn<String>(
    'message',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _timestampMeta = const VerificationMeta(
    'timestamp',
  );
  @override
  late final GeneratedColumn<DateTime> timestamp = GeneratedColumn<DateTime>(
    'timestamp',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _metadataJsonMeta = const VerificationMeta(
    'metadataJson',
  );
  @override
  late final GeneratedColumn<String> metadataJson = GeneratedColumn<String>(
    'metadata_json',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    eventType,
    message,
    timestamp,
    metadataJson,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'audit_events';
  @override
  VerificationContext validateIntegrity(
    Insertable<AuditEvent> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('event_type')) {
      context.handle(
        _eventTypeMeta,
        eventType.isAcceptableOrUnknown(data['event_type']!, _eventTypeMeta),
      );
    } else if (isInserting) {
      context.missing(_eventTypeMeta);
    }
    if (data.containsKey('message')) {
      context.handle(
        _messageMeta,
        message.isAcceptableOrUnknown(data['message']!, _messageMeta),
      );
    } else if (isInserting) {
      context.missing(_messageMeta);
    }
    if (data.containsKey('timestamp')) {
      context.handle(
        _timestampMeta,
        timestamp.isAcceptableOrUnknown(data['timestamp']!, _timestampMeta),
      );
    } else if (isInserting) {
      context.missing(_timestampMeta);
    }
    if (data.containsKey('metadata_json')) {
      context.handle(
        _metadataJsonMeta,
        metadataJson.isAcceptableOrUnknown(
          data['metadata_json']!,
          _metadataJsonMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  AuditEvent map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return AuditEvent(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      eventType: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}event_type'],
      )!,
      message: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}message'],
      )!,
      timestamp: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}timestamp'],
      )!,
      metadataJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}metadata_json'],
      ),
    );
  }

  @override
  $AuditEventsTable createAlias(String alias) {
    return $AuditEventsTable(attachedDatabase, alias);
  }
}

class AuditEvent extends DataClass implements Insertable<AuditEvent> {
  final int id;
  final String eventType;
  final String message;
  final DateTime timestamp;
  final String? metadataJson;
  const AuditEvent({
    required this.id,
    required this.eventType,
    required this.message,
    required this.timestamp,
    this.metadataJson,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['event_type'] = Variable<String>(eventType);
    map['message'] = Variable<String>(message);
    map['timestamp'] = Variable<DateTime>(timestamp);
    if (!nullToAbsent || metadataJson != null) {
      map['metadata_json'] = Variable<String>(metadataJson);
    }
    return map;
  }

  AuditEventsCompanion toCompanion(bool nullToAbsent) {
    return AuditEventsCompanion(
      id: Value(id),
      eventType: Value(eventType),
      message: Value(message),
      timestamp: Value(timestamp),
      metadataJson: metadataJson == null && nullToAbsent
          ? const Value.absent()
          : Value(metadataJson),
    );
  }

  factory AuditEvent.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return AuditEvent(
      id: serializer.fromJson<int>(json['id']),
      eventType: serializer.fromJson<String>(json['eventType']),
      message: serializer.fromJson<String>(json['message']),
      timestamp: serializer.fromJson<DateTime>(json['timestamp']),
      metadataJson: serializer.fromJson<String?>(json['metadataJson']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'eventType': serializer.toJson<String>(eventType),
      'message': serializer.toJson<String>(message),
      'timestamp': serializer.toJson<DateTime>(timestamp),
      'metadataJson': serializer.toJson<String?>(metadataJson),
    };
  }

  AuditEvent copyWith({
    int? id,
    String? eventType,
    String? message,
    DateTime? timestamp,
    Value<String?> metadataJson = const Value.absent(),
  }) => AuditEvent(
    id: id ?? this.id,
    eventType: eventType ?? this.eventType,
    message: message ?? this.message,
    timestamp: timestamp ?? this.timestamp,
    metadataJson: metadataJson.present ? metadataJson.value : this.metadataJson,
  );
  AuditEvent copyWithCompanion(AuditEventsCompanion data) {
    return AuditEvent(
      id: data.id.present ? data.id.value : this.id,
      eventType: data.eventType.present ? data.eventType.value : this.eventType,
      message: data.message.present ? data.message.value : this.message,
      timestamp: data.timestamp.present ? data.timestamp.value : this.timestamp,
      metadataJson: data.metadataJson.present
          ? data.metadataJson.value
          : this.metadataJson,
    );
  }

  @override
  String toString() {
    return (StringBuffer('AuditEvent(')
          ..write('id: $id, ')
          ..write('eventType: $eventType, ')
          ..write('message: $message, ')
          ..write('timestamp: $timestamp, ')
          ..write('metadataJson: $metadataJson')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, eventType, message, timestamp, metadataJson);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is AuditEvent &&
          other.id == this.id &&
          other.eventType == this.eventType &&
          other.message == this.message &&
          other.timestamp == this.timestamp &&
          other.metadataJson == this.metadataJson);
}

class AuditEventsCompanion extends UpdateCompanion<AuditEvent> {
  final Value<int> id;
  final Value<String> eventType;
  final Value<String> message;
  final Value<DateTime> timestamp;
  final Value<String?> metadataJson;
  const AuditEventsCompanion({
    this.id = const Value.absent(),
    this.eventType = const Value.absent(),
    this.message = const Value.absent(),
    this.timestamp = const Value.absent(),
    this.metadataJson = const Value.absent(),
  });
  AuditEventsCompanion.insert({
    this.id = const Value.absent(),
    required String eventType,
    required String message,
    required DateTime timestamp,
    this.metadataJson = const Value.absent(),
  }) : eventType = Value(eventType),
       message = Value(message),
       timestamp = Value(timestamp);
  static Insertable<AuditEvent> custom({
    Expression<int>? id,
    Expression<String>? eventType,
    Expression<String>? message,
    Expression<DateTime>? timestamp,
    Expression<String>? metadataJson,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (eventType != null) 'event_type': eventType,
      if (message != null) 'message': message,
      if (timestamp != null) 'timestamp': timestamp,
      if (metadataJson != null) 'metadata_json': metadataJson,
    });
  }

  AuditEventsCompanion copyWith({
    Value<int>? id,
    Value<String>? eventType,
    Value<String>? message,
    Value<DateTime>? timestamp,
    Value<String?>? metadataJson,
  }) {
    return AuditEventsCompanion(
      id: id ?? this.id,
      eventType: eventType ?? this.eventType,
      message: message ?? this.message,
      timestamp: timestamp ?? this.timestamp,
      metadataJson: metadataJson ?? this.metadataJson,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (eventType.present) {
      map['event_type'] = Variable<String>(eventType.value);
    }
    if (message.present) {
      map['message'] = Variable<String>(message.value);
    }
    if (timestamp.present) {
      map['timestamp'] = Variable<DateTime>(timestamp.value);
    }
    if (metadataJson.present) {
      map['metadata_json'] = Variable<String>(metadataJson.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('AuditEventsCompanion(')
          ..write('id: $id, ')
          ..write('eventType: $eventType, ')
          ..write('message: $message, ')
          ..write('timestamp: $timestamp, ')
          ..write('metadataJson: $metadataJson')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $DriveSessionsTable driveSessions = $DriveSessionsTable(this);
  late final $TelemetrySamplesTable telemetrySamples = $TelemetrySamplesTable(
    this,
  );
  late final $DtcRecordsTable dtcRecords = $DtcRecordsTable(this);
  late final $VehicleProfilesTable vehicleProfiles = $VehicleProfilesTable(
    this,
  );
  late final $DashboardLayoutsTable dashboardLayouts = $DashboardLayoutsTable(
    this,
  );
  late final $DashboardLibrariesTable dashboardLibraries =
      $DashboardLibrariesTable(this);
  late final $AuditEventsTable auditEvents = $AuditEventsTable(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    driveSessions,
    telemetrySamples,
    dtcRecords,
    vehicleProfiles,
    dashboardLayouts,
    dashboardLibraries,
    auditEvents,
  ];
}

typedef $$DriveSessionsTableCreateCompanionBuilder =
    DriveSessionsCompanion Function({
      required String id,
      required DateTime startedAt,
      Value<DateTime?> endedAt,
      Value<int> sampleCount,
      Value<String?> metadataJson,
      Value<String?> sourceLabel,
      Value<String?> adapterName,
      Value<int> rowid,
    });
typedef $$DriveSessionsTableUpdateCompanionBuilder =
    DriveSessionsCompanion Function({
      Value<String> id,
      Value<DateTime> startedAt,
      Value<DateTime?> endedAt,
      Value<int> sampleCount,
      Value<String?> metadataJson,
      Value<String?> sourceLabel,
      Value<String?> adapterName,
      Value<int> rowid,
    });

final class $$DriveSessionsTableReferences
    extends
        BaseReferences<_$AppDatabase, $DriveSessionsTable, DriveSessionRow> {
  $$DriveSessionsTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static MultiTypedResultKey<$TelemetrySamplesTable, List<TelemetrySampleRow>>
  _telemetrySamplesRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.telemetrySamples,
    aliasName: $_aliasNameGenerator(
      db.driveSessions.id,
      db.telemetrySamples.sessionId,
    ),
  );

  $$TelemetrySamplesTableProcessedTableManager get telemetrySamplesRefs {
    final manager = $$TelemetrySamplesTableTableManager(
      $_db,
      $_db.telemetrySamples,
    ).filter((f) => f.sessionId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(
      _telemetrySamplesRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$DtcRecordsTable, List<DtcRecord>>
  _dtcRecordsRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.dtcRecords,
    aliasName: $_aliasNameGenerator(
      db.driveSessions.id,
      db.dtcRecords.sessionId,
    ),
  );

  $$DtcRecordsTableProcessedTableManager get dtcRecordsRefs {
    final manager = $$DtcRecordsTableTableManager(
      $_db,
      $_db.dtcRecords,
    ).filter((f) => f.sessionId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_dtcRecordsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$DriveSessionsTableFilterComposer
    extends Composer<_$AppDatabase, $DriveSessionsTable> {
  $$DriveSessionsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get startedAt => $composableBuilder(
    column: $table.startedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get endedAt => $composableBuilder(
    column: $table.endedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get sampleCount => $composableBuilder(
    column: $table.sampleCount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get metadataJson => $composableBuilder(
    column: $table.metadataJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get sourceLabel => $composableBuilder(
    column: $table.sourceLabel,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get adapterName => $composableBuilder(
    column: $table.adapterName,
    builder: (column) => ColumnFilters(column),
  );

  Expression<bool> telemetrySamplesRefs(
    Expression<bool> Function($$TelemetrySamplesTableFilterComposer f) f,
  ) {
    final $$TelemetrySamplesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.telemetrySamples,
      getReferencedColumn: (t) => t.sessionId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TelemetrySamplesTableFilterComposer(
            $db: $db,
            $table: $db.telemetrySamples,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> dtcRecordsRefs(
    Expression<bool> Function($$DtcRecordsTableFilterComposer f) f,
  ) {
    final $$DtcRecordsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.dtcRecords,
      getReferencedColumn: (t) => t.sessionId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$DtcRecordsTableFilterComposer(
            $db: $db,
            $table: $db.dtcRecords,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$DriveSessionsTableOrderingComposer
    extends Composer<_$AppDatabase, $DriveSessionsTable> {
  $$DriveSessionsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get startedAt => $composableBuilder(
    column: $table.startedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get endedAt => $composableBuilder(
    column: $table.endedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get sampleCount => $composableBuilder(
    column: $table.sampleCount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get metadataJson => $composableBuilder(
    column: $table.metadataJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get sourceLabel => $composableBuilder(
    column: $table.sourceLabel,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get adapterName => $composableBuilder(
    column: $table.adapterName,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$DriveSessionsTableAnnotationComposer
    extends Composer<_$AppDatabase, $DriveSessionsTable> {
  $$DriveSessionsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<DateTime> get startedAt =>
      $composableBuilder(column: $table.startedAt, builder: (column) => column);

  GeneratedColumn<DateTime> get endedAt =>
      $composableBuilder(column: $table.endedAt, builder: (column) => column);

  GeneratedColumn<int> get sampleCount => $composableBuilder(
    column: $table.sampleCount,
    builder: (column) => column,
  );

  GeneratedColumn<String> get metadataJson => $composableBuilder(
    column: $table.metadataJson,
    builder: (column) => column,
  );

  GeneratedColumn<String> get sourceLabel => $composableBuilder(
    column: $table.sourceLabel,
    builder: (column) => column,
  );

  GeneratedColumn<String> get adapterName => $composableBuilder(
    column: $table.adapterName,
    builder: (column) => column,
  );

  Expression<T> telemetrySamplesRefs<T extends Object>(
    Expression<T> Function($$TelemetrySamplesTableAnnotationComposer a) f,
  ) {
    final $$TelemetrySamplesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.telemetrySamples,
      getReferencedColumn: (t) => t.sessionId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TelemetrySamplesTableAnnotationComposer(
            $db: $db,
            $table: $db.telemetrySamples,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> dtcRecordsRefs<T extends Object>(
    Expression<T> Function($$DtcRecordsTableAnnotationComposer a) f,
  ) {
    final $$DtcRecordsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.dtcRecords,
      getReferencedColumn: (t) => t.sessionId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$DtcRecordsTableAnnotationComposer(
            $db: $db,
            $table: $db.dtcRecords,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$DriveSessionsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $DriveSessionsTable,
          DriveSessionRow,
          $$DriveSessionsTableFilterComposer,
          $$DriveSessionsTableOrderingComposer,
          $$DriveSessionsTableAnnotationComposer,
          $$DriveSessionsTableCreateCompanionBuilder,
          $$DriveSessionsTableUpdateCompanionBuilder,
          (DriveSessionRow, $$DriveSessionsTableReferences),
          DriveSessionRow,
          PrefetchHooks Function({
            bool telemetrySamplesRefs,
            bool dtcRecordsRefs,
          })
        > {
  $$DriveSessionsTableTableManager(_$AppDatabase db, $DriveSessionsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$DriveSessionsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$DriveSessionsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$DriveSessionsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<DateTime> startedAt = const Value.absent(),
                Value<DateTime?> endedAt = const Value.absent(),
                Value<int> sampleCount = const Value.absent(),
                Value<String?> metadataJson = const Value.absent(),
                Value<String?> sourceLabel = const Value.absent(),
                Value<String?> adapterName = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => DriveSessionsCompanion(
                id: id,
                startedAt: startedAt,
                endedAt: endedAt,
                sampleCount: sampleCount,
                metadataJson: metadataJson,
                sourceLabel: sourceLabel,
                adapterName: adapterName,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required DateTime startedAt,
                Value<DateTime?> endedAt = const Value.absent(),
                Value<int> sampleCount = const Value.absent(),
                Value<String?> metadataJson = const Value.absent(),
                Value<String?> sourceLabel = const Value.absent(),
                Value<String?> adapterName = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => DriveSessionsCompanion.insert(
                id: id,
                startedAt: startedAt,
                endedAt: endedAt,
                sampleCount: sampleCount,
                metadataJson: metadataJson,
                sourceLabel: sourceLabel,
                adapterName: adapterName,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable(table),
                  $$DriveSessionsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({telemetrySamplesRefs = false, dtcRecordsRefs = false}) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (telemetrySamplesRefs) db.telemetrySamples,
                    if (dtcRecordsRefs) db.dtcRecords,
                  ],
                  addJoins: null,
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (telemetrySamplesRefs)
                        await $_getPrefetchedData<
                          DriveSessionRow,
                          $DriveSessionsTable,
                          TelemetrySampleRow
                        >(
                          currentTable: table,
                          referencedTable: $$DriveSessionsTableReferences
                              ._telemetrySamplesRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$DriveSessionsTableReferences(
                                db,
                                table,
                                p0,
                              ).telemetrySamplesRefs,
                          referencedItemsForCurrentItem:
                              (item, referencedItems) => referencedItems.where(
                                (e) => e.sessionId == item.id,
                              ),
                          typedResults: items,
                        ),
                      if (dtcRecordsRefs)
                        await $_getPrefetchedData<
                          DriveSessionRow,
                          $DriveSessionsTable,
                          DtcRecord
                        >(
                          currentTable: table,
                          referencedTable: $$DriveSessionsTableReferences
                              ._dtcRecordsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$DriveSessionsTableReferences(
                                db,
                                table,
                                p0,
                              ).dtcRecordsRefs,
                          referencedItemsForCurrentItem:
                              (item, referencedItems) => referencedItems.where(
                                (e) => e.sessionId == item.id,
                              ),
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $$DriveSessionsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $DriveSessionsTable,
      DriveSessionRow,
      $$DriveSessionsTableFilterComposer,
      $$DriveSessionsTableOrderingComposer,
      $$DriveSessionsTableAnnotationComposer,
      $$DriveSessionsTableCreateCompanionBuilder,
      $$DriveSessionsTableUpdateCompanionBuilder,
      (DriveSessionRow, $$DriveSessionsTableReferences),
      DriveSessionRow,
      PrefetchHooks Function({bool telemetrySamplesRefs, bool dtcRecordsRefs})
    >;
typedef $$TelemetrySamplesTableCreateCompanionBuilder =
    TelemetrySamplesCompanion Function({
      Value<int> id,
      required String sessionId,
      required String signalId,
      Value<double?> value,
      required String unit,
      required DateTime timestamp,
      Value<int?> timestampMs,
      required String source,
      required String quality,
      Value<String?> rawResponse,
      required int sequence,
    });
typedef $$TelemetrySamplesTableUpdateCompanionBuilder =
    TelemetrySamplesCompanion Function({
      Value<int> id,
      Value<String> sessionId,
      Value<String> signalId,
      Value<double?> value,
      Value<String> unit,
      Value<DateTime> timestamp,
      Value<int?> timestampMs,
      Value<String> source,
      Value<String> quality,
      Value<String?> rawResponse,
      Value<int> sequence,
    });

final class $$TelemetrySamplesTableReferences
    extends
        BaseReferences<
          _$AppDatabase,
          $TelemetrySamplesTable,
          TelemetrySampleRow
        > {
  $$TelemetrySamplesTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $DriveSessionsTable _sessionIdTable(_$AppDatabase db) =>
      db.driveSessions.createAlias(
        $_aliasNameGenerator(
          db.telemetrySamples.sessionId,
          db.driveSessions.id,
        ),
      );

  $$DriveSessionsTableProcessedTableManager get sessionId {
    final $_column = $_itemColumn<String>('session_id')!;

    final manager = $$DriveSessionsTableTableManager(
      $_db,
      $_db.driveSessions,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_sessionIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$TelemetrySamplesTableFilterComposer
    extends Composer<_$AppDatabase, $TelemetrySamplesTable> {
  $$TelemetrySamplesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get signalId => $composableBuilder(
    column: $table.signalId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get value => $composableBuilder(
    column: $table.value,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get unit => $composableBuilder(
    column: $table.unit,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get timestamp => $composableBuilder(
    column: $table.timestamp,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get timestampMs => $composableBuilder(
    column: $table.timestampMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get source => $composableBuilder(
    column: $table.source,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get quality => $composableBuilder(
    column: $table.quality,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get rawResponse => $composableBuilder(
    column: $table.rawResponse,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get sequence => $composableBuilder(
    column: $table.sequence,
    builder: (column) => ColumnFilters(column),
  );

  $$DriveSessionsTableFilterComposer get sessionId {
    final $$DriveSessionsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.sessionId,
      referencedTable: $db.driveSessions,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$DriveSessionsTableFilterComposer(
            $db: $db,
            $table: $db.driveSessions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$TelemetrySamplesTableOrderingComposer
    extends Composer<_$AppDatabase, $TelemetrySamplesTable> {
  $$TelemetrySamplesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get signalId => $composableBuilder(
    column: $table.signalId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get value => $composableBuilder(
    column: $table.value,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get unit => $composableBuilder(
    column: $table.unit,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get timestamp => $composableBuilder(
    column: $table.timestamp,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get timestampMs => $composableBuilder(
    column: $table.timestampMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get source => $composableBuilder(
    column: $table.source,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get quality => $composableBuilder(
    column: $table.quality,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get rawResponse => $composableBuilder(
    column: $table.rawResponse,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get sequence => $composableBuilder(
    column: $table.sequence,
    builder: (column) => ColumnOrderings(column),
  );

  $$DriveSessionsTableOrderingComposer get sessionId {
    final $$DriveSessionsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.sessionId,
      referencedTable: $db.driveSessions,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$DriveSessionsTableOrderingComposer(
            $db: $db,
            $table: $db.driveSessions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$TelemetrySamplesTableAnnotationComposer
    extends Composer<_$AppDatabase, $TelemetrySamplesTable> {
  $$TelemetrySamplesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get signalId =>
      $composableBuilder(column: $table.signalId, builder: (column) => column);

  GeneratedColumn<double> get value =>
      $composableBuilder(column: $table.value, builder: (column) => column);

  GeneratedColumn<String> get unit =>
      $composableBuilder(column: $table.unit, builder: (column) => column);

  GeneratedColumn<DateTime> get timestamp =>
      $composableBuilder(column: $table.timestamp, builder: (column) => column);

  GeneratedColumn<int> get timestampMs => $composableBuilder(
    column: $table.timestampMs,
    builder: (column) => column,
  );

  GeneratedColumn<String> get source =>
      $composableBuilder(column: $table.source, builder: (column) => column);

  GeneratedColumn<String> get quality =>
      $composableBuilder(column: $table.quality, builder: (column) => column);

  GeneratedColumn<String> get rawResponse => $composableBuilder(
    column: $table.rawResponse,
    builder: (column) => column,
  );

  GeneratedColumn<int> get sequence =>
      $composableBuilder(column: $table.sequence, builder: (column) => column);

  $$DriveSessionsTableAnnotationComposer get sessionId {
    final $$DriveSessionsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.sessionId,
      referencedTable: $db.driveSessions,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$DriveSessionsTableAnnotationComposer(
            $db: $db,
            $table: $db.driveSessions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$TelemetrySamplesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $TelemetrySamplesTable,
          TelemetrySampleRow,
          $$TelemetrySamplesTableFilterComposer,
          $$TelemetrySamplesTableOrderingComposer,
          $$TelemetrySamplesTableAnnotationComposer,
          $$TelemetrySamplesTableCreateCompanionBuilder,
          $$TelemetrySamplesTableUpdateCompanionBuilder,
          (TelemetrySampleRow, $$TelemetrySamplesTableReferences),
          TelemetrySampleRow,
          PrefetchHooks Function({bool sessionId})
        > {
  $$TelemetrySamplesTableTableManager(
    _$AppDatabase db,
    $TelemetrySamplesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$TelemetrySamplesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$TelemetrySamplesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$TelemetrySamplesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> sessionId = const Value.absent(),
                Value<String> signalId = const Value.absent(),
                Value<double?> value = const Value.absent(),
                Value<String> unit = const Value.absent(),
                Value<DateTime> timestamp = const Value.absent(),
                Value<int?> timestampMs = const Value.absent(),
                Value<String> source = const Value.absent(),
                Value<String> quality = const Value.absent(),
                Value<String?> rawResponse = const Value.absent(),
                Value<int> sequence = const Value.absent(),
              }) => TelemetrySamplesCompanion(
                id: id,
                sessionId: sessionId,
                signalId: signalId,
                value: value,
                unit: unit,
                timestamp: timestamp,
                timestampMs: timestampMs,
                source: source,
                quality: quality,
                rawResponse: rawResponse,
                sequence: sequence,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String sessionId,
                required String signalId,
                Value<double?> value = const Value.absent(),
                required String unit,
                required DateTime timestamp,
                Value<int?> timestampMs = const Value.absent(),
                required String source,
                required String quality,
                Value<String?> rawResponse = const Value.absent(),
                required int sequence,
              }) => TelemetrySamplesCompanion.insert(
                id: id,
                sessionId: sessionId,
                signalId: signalId,
                value: value,
                unit: unit,
                timestamp: timestamp,
                timestampMs: timestampMs,
                source: source,
                quality: quality,
                rawResponse: rawResponse,
                sequence: sequence,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable(table),
                  $$TelemetrySamplesTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({sessionId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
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
                      dynamic
                    >
                  >(state) {
                    if (sessionId) {
                      state =
                          state.withJoin(
                                currentTable: table,
                                currentColumn: table.sessionId,
                                referencedTable:
                                    $$TelemetrySamplesTableReferences
                                        ._sessionIdTable(db),
                                referencedColumn:
                                    $$TelemetrySamplesTableReferences
                                        ._sessionIdTable(db)
                                        .id,
                              )
                              as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$TelemetrySamplesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $TelemetrySamplesTable,
      TelemetrySampleRow,
      $$TelemetrySamplesTableFilterComposer,
      $$TelemetrySamplesTableOrderingComposer,
      $$TelemetrySamplesTableAnnotationComposer,
      $$TelemetrySamplesTableCreateCompanionBuilder,
      $$TelemetrySamplesTableUpdateCompanionBuilder,
      (TelemetrySampleRow, $$TelemetrySamplesTableReferences),
      TelemetrySampleRow,
      PrefetchHooks Function({bool sessionId})
    >;
typedef $$DtcRecordsTableCreateCompanionBuilder =
    DtcRecordsCompanion Function({
      Value<int> id,
      Value<String?> sessionId,
      required String code,
      required String status,
      required DateTime readAt,
      Value<String?> description,
    });
typedef $$DtcRecordsTableUpdateCompanionBuilder =
    DtcRecordsCompanion Function({
      Value<int> id,
      Value<String?> sessionId,
      Value<String> code,
      Value<String> status,
      Value<DateTime> readAt,
      Value<String?> description,
    });

final class $$DtcRecordsTableReferences
    extends BaseReferences<_$AppDatabase, $DtcRecordsTable, DtcRecord> {
  $$DtcRecordsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $DriveSessionsTable _sessionIdTable(_$AppDatabase db) =>
      db.driveSessions.createAlias(
        $_aliasNameGenerator(db.dtcRecords.sessionId, db.driveSessions.id),
      );

  $$DriveSessionsTableProcessedTableManager? get sessionId {
    final $_column = $_itemColumn<String>('session_id');
    if ($_column == null) return null;
    final manager = $$DriveSessionsTableTableManager(
      $_db,
      $_db.driveSessions,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_sessionIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$DtcRecordsTableFilterComposer
    extends Composer<_$AppDatabase, $DtcRecordsTable> {
  $$DtcRecordsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get code => $composableBuilder(
    column: $table.code,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get readAt => $composableBuilder(
    column: $table.readAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => ColumnFilters(column),
  );

  $$DriveSessionsTableFilterComposer get sessionId {
    final $$DriveSessionsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.sessionId,
      referencedTable: $db.driveSessions,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$DriveSessionsTableFilterComposer(
            $db: $db,
            $table: $db.driveSessions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$DtcRecordsTableOrderingComposer
    extends Composer<_$AppDatabase, $DtcRecordsTable> {
  $$DtcRecordsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get code => $composableBuilder(
    column: $table.code,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get readAt => $composableBuilder(
    column: $table.readAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => ColumnOrderings(column),
  );

  $$DriveSessionsTableOrderingComposer get sessionId {
    final $$DriveSessionsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.sessionId,
      referencedTable: $db.driveSessions,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$DriveSessionsTableOrderingComposer(
            $db: $db,
            $table: $db.driveSessions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$DtcRecordsTableAnnotationComposer
    extends Composer<_$AppDatabase, $DtcRecordsTable> {
  $$DtcRecordsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get code =>
      $composableBuilder(column: $table.code, builder: (column) => column);

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<DateTime> get readAt =>
      $composableBuilder(column: $table.readAt, builder: (column) => column);

  GeneratedColumn<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => column,
  );

  $$DriveSessionsTableAnnotationComposer get sessionId {
    final $$DriveSessionsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.sessionId,
      referencedTable: $db.driveSessions,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$DriveSessionsTableAnnotationComposer(
            $db: $db,
            $table: $db.driveSessions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$DtcRecordsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $DtcRecordsTable,
          DtcRecord,
          $$DtcRecordsTableFilterComposer,
          $$DtcRecordsTableOrderingComposer,
          $$DtcRecordsTableAnnotationComposer,
          $$DtcRecordsTableCreateCompanionBuilder,
          $$DtcRecordsTableUpdateCompanionBuilder,
          (DtcRecord, $$DtcRecordsTableReferences),
          DtcRecord,
          PrefetchHooks Function({bool sessionId})
        > {
  $$DtcRecordsTableTableManager(_$AppDatabase db, $DtcRecordsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$DtcRecordsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$DtcRecordsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$DtcRecordsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String?> sessionId = const Value.absent(),
                Value<String> code = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<DateTime> readAt = const Value.absent(),
                Value<String?> description = const Value.absent(),
              }) => DtcRecordsCompanion(
                id: id,
                sessionId: sessionId,
                code: code,
                status: status,
                readAt: readAt,
                description: description,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String?> sessionId = const Value.absent(),
                required String code,
                required String status,
                required DateTime readAt,
                Value<String?> description = const Value.absent(),
              }) => DtcRecordsCompanion.insert(
                id: id,
                sessionId: sessionId,
                code: code,
                status: status,
                readAt: readAt,
                description: description,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable(table),
                  $$DtcRecordsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({sessionId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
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
                      dynamic
                    >
                  >(state) {
                    if (sessionId) {
                      state =
                          state.withJoin(
                                currentTable: table,
                                currentColumn: table.sessionId,
                                referencedTable: $$DtcRecordsTableReferences
                                    ._sessionIdTable(db),
                                referencedColumn: $$DtcRecordsTableReferences
                                    ._sessionIdTable(db)
                                    .id,
                              )
                              as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$DtcRecordsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $DtcRecordsTable,
      DtcRecord,
      $$DtcRecordsTableFilterComposer,
      $$DtcRecordsTableOrderingComposer,
      $$DtcRecordsTableAnnotationComposer,
      $$DtcRecordsTableCreateCompanionBuilder,
      $$DtcRecordsTableUpdateCompanionBuilder,
      (DtcRecord, $$DtcRecordsTableReferences),
      DtcRecord,
      PrefetchHooks Function({bool sessionId})
    >;
typedef $$VehicleProfilesTableCreateCompanionBuilder =
    VehicleProfilesCompanion Function({
      required String id,
      required int schemaVersion,
      required String name,
      required String payloadJson,
      required DateTime importedAt,
      Value<int> rowid,
    });
typedef $$VehicleProfilesTableUpdateCompanionBuilder =
    VehicleProfilesCompanion Function({
      Value<String> id,
      Value<int> schemaVersion,
      Value<String> name,
      Value<String> payloadJson,
      Value<DateTime> importedAt,
      Value<int> rowid,
    });

class $$VehicleProfilesTableFilterComposer
    extends Composer<_$AppDatabase, $VehicleProfilesTable> {
  $$VehicleProfilesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get schemaVersion => $composableBuilder(
    column: $table.schemaVersion,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get payloadJson => $composableBuilder(
    column: $table.payloadJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get importedAt => $composableBuilder(
    column: $table.importedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$VehicleProfilesTableOrderingComposer
    extends Composer<_$AppDatabase, $VehicleProfilesTable> {
  $$VehicleProfilesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get schemaVersion => $composableBuilder(
    column: $table.schemaVersion,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get payloadJson => $composableBuilder(
    column: $table.payloadJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get importedAt => $composableBuilder(
    column: $table.importedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$VehicleProfilesTableAnnotationComposer
    extends Composer<_$AppDatabase, $VehicleProfilesTable> {
  $$VehicleProfilesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get schemaVersion => $composableBuilder(
    column: $table.schemaVersion,
    builder: (column) => column,
  );

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get payloadJson => $composableBuilder(
    column: $table.payloadJson,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get importedAt => $composableBuilder(
    column: $table.importedAt,
    builder: (column) => column,
  );
}

class $$VehicleProfilesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $VehicleProfilesTable,
          VehicleProfile,
          $$VehicleProfilesTableFilterComposer,
          $$VehicleProfilesTableOrderingComposer,
          $$VehicleProfilesTableAnnotationComposer,
          $$VehicleProfilesTableCreateCompanionBuilder,
          $$VehicleProfilesTableUpdateCompanionBuilder,
          (
            VehicleProfile,
            BaseReferences<
              _$AppDatabase,
              $VehicleProfilesTable,
              VehicleProfile
            >,
          ),
          VehicleProfile,
          PrefetchHooks Function()
        > {
  $$VehicleProfilesTableTableManager(
    _$AppDatabase db,
    $VehicleProfilesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$VehicleProfilesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$VehicleProfilesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$VehicleProfilesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<int> schemaVersion = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String> payloadJson = const Value.absent(),
                Value<DateTime> importedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => VehicleProfilesCompanion(
                id: id,
                schemaVersion: schemaVersion,
                name: name,
                payloadJson: payloadJson,
                importedAt: importedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required int schemaVersion,
                required String name,
                required String payloadJson,
                required DateTime importedAt,
                Value<int> rowid = const Value.absent(),
              }) => VehicleProfilesCompanion.insert(
                id: id,
                schemaVersion: schemaVersion,
                name: name,
                payloadJson: payloadJson,
                importedAt: importedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$VehicleProfilesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $VehicleProfilesTable,
      VehicleProfile,
      $$VehicleProfilesTableFilterComposer,
      $$VehicleProfilesTableOrderingComposer,
      $$VehicleProfilesTableAnnotationComposer,
      $$VehicleProfilesTableCreateCompanionBuilder,
      $$VehicleProfilesTableUpdateCompanionBuilder,
      (
        VehicleProfile,
        BaseReferences<_$AppDatabase, $VehicleProfilesTable, VehicleProfile>,
      ),
      VehicleProfile,
      PrefetchHooks Function()
    >;
typedef $$DashboardLayoutsTableCreateCompanionBuilder =
    DashboardLayoutsCompanion Function({
      required String id,
      required int schemaVersion,
      required String name,
      required String payloadJson,
      required DateTime updatedAt,
      Value<int> rowid,
    });
typedef $$DashboardLayoutsTableUpdateCompanionBuilder =
    DashboardLayoutsCompanion Function({
      Value<String> id,
      Value<int> schemaVersion,
      Value<String> name,
      Value<String> payloadJson,
      Value<DateTime> updatedAt,
      Value<int> rowid,
    });

class $$DashboardLayoutsTableFilterComposer
    extends Composer<_$AppDatabase, $DashboardLayoutsTable> {
  $$DashboardLayoutsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get schemaVersion => $composableBuilder(
    column: $table.schemaVersion,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get payloadJson => $composableBuilder(
    column: $table.payloadJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$DashboardLayoutsTableOrderingComposer
    extends Composer<_$AppDatabase, $DashboardLayoutsTable> {
  $$DashboardLayoutsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get schemaVersion => $composableBuilder(
    column: $table.schemaVersion,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get payloadJson => $composableBuilder(
    column: $table.payloadJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$DashboardLayoutsTableAnnotationComposer
    extends Composer<_$AppDatabase, $DashboardLayoutsTable> {
  $$DashboardLayoutsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get schemaVersion => $composableBuilder(
    column: $table.schemaVersion,
    builder: (column) => column,
  );

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get payloadJson => $composableBuilder(
    column: $table.payloadJson,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$DashboardLayoutsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $DashboardLayoutsTable,
          DashboardLayout,
          $$DashboardLayoutsTableFilterComposer,
          $$DashboardLayoutsTableOrderingComposer,
          $$DashboardLayoutsTableAnnotationComposer,
          $$DashboardLayoutsTableCreateCompanionBuilder,
          $$DashboardLayoutsTableUpdateCompanionBuilder,
          (
            DashboardLayout,
            BaseReferences<
              _$AppDatabase,
              $DashboardLayoutsTable,
              DashboardLayout
            >,
          ),
          DashboardLayout,
          PrefetchHooks Function()
        > {
  $$DashboardLayoutsTableTableManager(
    _$AppDatabase db,
    $DashboardLayoutsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$DashboardLayoutsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$DashboardLayoutsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$DashboardLayoutsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<int> schemaVersion = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String> payloadJson = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => DashboardLayoutsCompanion(
                id: id,
                schemaVersion: schemaVersion,
                name: name,
                payloadJson: payloadJson,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required int schemaVersion,
                required String name,
                required String payloadJson,
                required DateTime updatedAt,
                Value<int> rowid = const Value.absent(),
              }) => DashboardLayoutsCompanion.insert(
                id: id,
                schemaVersion: schemaVersion,
                name: name,
                payloadJson: payloadJson,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$DashboardLayoutsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $DashboardLayoutsTable,
      DashboardLayout,
      $$DashboardLayoutsTableFilterComposer,
      $$DashboardLayoutsTableOrderingComposer,
      $$DashboardLayoutsTableAnnotationComposer,
      $$DashboardLayoutsTableCreateCompanionBuilder,
      $$DashboardLayoutsTableUpdateCompanionBuilder,
      (
        DashboardLayout,
        BaseReferences<_$AppDatabase, $DashboardLayoutsTable, DashboardLayout>,
      ),
      DashboardLayout,
      PrefetchHooks Function()
    >;
typedef $$DashboardLibrariesTableCreateCompanionBuilder =
    DashboardLibrariesCompanion Function({
      required String id,
      required String payloadJson,
      required DateTime updatedAt,
      Value<int> rowid,
    });
typedef $$DashboardLibrariesTableUpdateCompanionBuilder =
    DashboardLibrariesCompanion Function({
      Value<String> id,
      Value<String> payloadJson,
      Value<DateTime> updatedAt,
      Value<int> rowid,
    });

class $$DashboardLibrariesTableFilterComposer
    extends Composer<_$AppDatabase, $DashboardLibrariesTable> {
  $$DashboardLibrariesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get payloadJson => $composableBuilder(
    column: $table.payloadJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$DashboardLibrariesTableOrderingComposer
    extends Composer<_$AppDatabase, $DashboardLibrariesTable> {
  $$DashboardLibrariesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get payloadJson => $composableBuilder(
    column: $table.payloadJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$DashboardLibrariesTableAnnotationComposer
    extends Composer<_$AppDatabase, $DashboardLibrariesTable> {
  $$DashboardLibrariesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get payloadJson => $composableBuilder(
    column: $table.payloadJson,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$DashboardLibrariesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $DashboardLibrariesTable,
          DashboardLibrary,
          $$DashboardLibrariesTableFilterComposer,
          $$DashboardLibrariesTableOrderingComposer,
          $$DashboardLibrariesTableAnnotationComposer,
          $$DashboardLibrariesTableCreateCompanionBuilder,
          $$DashboardLibrariesTableUpdateCompanionBuilder,
          (
            DashboardLibrary,
            BaseReferences<
              _$AppDatabase,
              $DashboardLibrariesTable,
              DashboardLibrary
            >,
          ),
          DashboardLibrary,
          PrefetchHooks Function()
        > {
  $$DashboardLibrariesTableTableManager(
    _$AppDatabase db,
    $DashboardLibrariesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$DashboardLibrariesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$DashboardLibrariesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$DashboardLibrariesTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> payloadJson = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => DashboardLibrariesCompanion(
                id: id,
                payloadJson: payloadJson,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String payloadJson,
                required DateTime updatedAt,
                Value<int> rowid = const Value.absent(),
              }) => DashboardLibrariesCompanion.insert(
                id: id,
                payloadJson: payloadJson,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$DashboardLibrariesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $DashboardLibrariesTable,
      DashboardLibrary,
      $$DashboardLibrariesTableFilterComposer,
      $$DashboardLibrariesTableOrderingComposer,
      $$DashboardLibrariesTableAnnotationComposer,
      $$DashboardLibrariesTableCreateCompanionBuilder,
      $$DashboardLibrariesTableUpdateCompanionBuilder,
      (
        DashboardLibrary,
        BaseReferences<
          _$AppDatabase,
          $DashboardLibrariesTable,
          DashboardLibrary
        >,
      ),
      DashboardLibrary,
      PrefetchHooks Function()
    >;
typedef $$AuditEventsTableCreateCompanionBuilder =
    AuditEventsCompanion Function({
      Value<int> id,
      required String eventType,
      required String message,
      required DateTime timestamp,
      Value<String?> metadataJson,
    });
typedef $$AuditEventsTableUpdateCompanionBuilder =
    AuditEventsCompanion Function({
      Value<int> id,
      Value<String> eventType,
      Value<String> message,
      Value<DateTime> timestamp,
      Value<String?> metadataJson,
    });

class $$AuditEventsTableFilterComposer
    extends Composer<_$AppDatabase, $AuditEventsTable> {
  $$AuditEventsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get eventType => $composableBuilder(
    column: $table.eventType,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get message => $composableBuilder(
    column: $table.message,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get timestamp => $composableBuilder(
    column: $table.timestamp,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get metadataJson => $composableBuilder(
    column: $table.metadataJson,
    builder: (column) => ColumnFilters(column),
  );
}

class $$AuditEventsTableOrderingComposer
    extends Composer<_$AppDatabase, $AuditEventsTable> {
  $$AuditEventsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get eventType => $composableBuilder(
    column: $table.eventType,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get message => $composableBuilder(
    column: $table.message,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get timestamp => $composableBuilder(
    column: $table.timestamp,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get metadataJson => $composableBuilder(
    column: $table.metadataJson,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$AuditEventsTableAnnotationComposer
    extends Composer<_$AppDatabase, $AuditEventsTable> {
  $$AuditEventsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get eventType =>
      $composableBuilder(column: $table.eventType, builder: (column) => column);

  GeneratedColumn<String> get message =>
      $composableBuilder(column: $table.message, builder: (column) => column);

  GeneratedColumn<DateTime> get timestamp =>
      $composableBuilder(column: $table.timestamp, builder: (column) => column);

  GeneratedColumn<String> get metadataJson => $composableBuilder(
    column: $table.metadataJson,
    builder: (column) => column,
  );
}

class $$AuditEventsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $AuditEventsTable,
          AuditEvent,
          $$AuditEventsTableFilterComposer,
          $$AuditEventsTableOrderingComposer,
          $$AuditEventsTableAnnotationComposer,
          $$AuditEventsTableCreateCompanionBuilder,
          $$AuditEventsTableUpdateCompanionBuilder,
          (
            AuditEvent,
            BaseReferences<_$AppDatabase, $AuditEventsTable, AuditEvent>,
          ),
          AuditEvent,
          PrefetchHooks Function()
        > {
  $$AuditEventsTableTableManager(_$AppDatabase db, $AuditEventsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$AuditEventsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$AuditEventsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$AuditEventsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> eventType = const Value.absent(),
                Value<String> message = const Value.absent(),
                Value<DateTime> timestamp = const Value.absent(),
                Value<String?> metadataJson = const Value.absent(),
              }) => AuditEventsCompanion(
                id: id,
                eventType: eventType,
                message: message,
                timestamp: timestamp,
                metadataJson: metadataJson,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String eventType,
                required String message,
                required DateTime timestamp,
                Value<String?> metadataJson = const Value.absent(),
              }) => AuditEventsCompanion.insert(
                id: id,
                eventType: eventType,
                message: message,
                timestamp: timestamp,
                metadataJson: metadataJson,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$AuditEventsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $AuditEventsTable,
      AuditEvent,
      $$AuditEventsTableFilterComposer,
      $$AuditEventsTableOrderingComposer,
      $$AuditEventsTableAnnotationComposer,
      $$AuditEventsTableCreateCompanionBuilder,
      $$AuditEventsTableUpdateCompanionBuilder,
      (
        AuditEvent,
        BaseReferences<_$AppDatabase, $AuditEventsTable, AuditEvent>,
      ),
      AuditEvent,
      PrefetchHooks Function()
    >;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$DriveSessionsTableTableManager get driveSessions =>
      $$DriveSessionsTableTableManager(_db, _db.driveSessions);
  $$TelemetrySamplesTableTableManager get telemetrySamples =>
      $$TelemetrySamplesTableTableManager(_db, _db.telemetrySamples);
  $$DtcRecordsTableTableManager get dtcRecords =>
      $$DtcRecordsTableTableManager(_db, _db.dtcRecords);
  $$VehicleProfilesTableTableManager get vehicleProfiles =>
      $$VehicleProfilesTableTableManager(_db, _db.vehicleProfiles);
  $$DashboardLayoutsTableTableManager get dashboardLayouts =>
      $$DashboardLayoutsTableTableManager(_db, _db.dashboardLayouts);
  $$DashboardLibrariesTableTableManager get dashboardLibraries =>
      $$DashboardLibrariesTableTableManager(_db, _db.dashboardLibraries);
  $$AuditEventsTableTableManager get auditEvents =>
      $$AuditEventsTableTableManager(_db, _db.auditEvents);
}
