enum DtcCodeScope { standardized, manufacturer, reserved }

/// A localized identification of a five-character diagnostic trouble code.
class DtcCatalogEntry {
  const DtcCatalogEntry({
    required this.code,
    required this.system,
    required this.scope,
    required this.subsystem,
    required this.description,
    required this.isListed,
  });

  final String code;
  final String system;
  final DtcCodeScope scope;
  final String? subsystem;
  final String description;
  final bool isListed;

  bool get isGeneric => scope == DtcCodeScope.standardized;
  bool get manufacturerSpecific => scope == DtcCodeScope.manufacturer;
}

abstract final class DtcCatalog {
  static final _codePattern = RegExp(r'^[PCBU][0-3][0-9A-F]{3}$');

  /// Returns null for input that is outside the five-character DTC format.
  static DtcCatalogEntry? describe(String code, {required bool isChinese}) {
    final normalized = code.trim().toUpperCase();
    if (normalized.length != 5 || !_codePattern.hasMatch(normalized)) {
      return null;
    }

    final system = _systems[normalized[0]]!;
    // ISO 15031-6:2015, tables 3–6. Powertrain and network use
    // different rules from body and chassis for digits 2 and 3.
    final prefix = normalized.substring(0, 2);
    final scope = switch (prefix) {
      'B0' || 'C0' || 'P0' || 'P2' || 'U0' || 'U3' => DtcCodeScope.standardized,
      'P3' when int.parse(normalized[2], radix: 16) >= 4 =>
        DtcCodeScope.standardized,
      'B3' || 'C3' => DtcCodeScope.reserved,
      _ => DtcCodeScope.manufacturer,
    };
    final subsystem = switch (prefix) {
      'P0' => _p0Subsystems[normalized[2]],
      'P2' => _p2Subsystems[normalized[2]],
      _ => null,
    };
    final description = _descriptions[normalized];
    final label = _localized(system, isChinese);
    final subsystemLabel = subsystem == null
        ? null
        : _localized(subsystem, isChinese);
    final scopeLabel = _localized(switch (scope) {
      DtcCodeScope.standardized => ('Generic code', '通用故障码'),
      DtcCodeScope.manufacturer => ('Manufacturer-specific code', '制造商专用故障码'),
      DtcCodeScope.reserved => ('Reserved code range', '保留故障码范围'),
    }, isChinese);
    return DtcCatalogEntry(
      code: normalized,
      system: label,
      scope: scope,
      subsystem: subsystemLabel,
      isListed: description != null,
      description: description == null
          ? [label, ?subsystemLabel, scopeLabel].join(' · ')
          : _localized(description, isChinese),
    );
  }

  static String _localized((String, String) text, bool isChinese) =>
      isChinese ? text.$2 : text.$1;

  static const _systems = {
    'P': ('Powertrain', '动力总成'),
    'C': ('Chassis', '底盘'),
    'B': ('Body', '车身'),
    'U': ('Network', '网络'),
  };

  static const _fuelAir = ('Fuel and air metering', '燃油与空气计量');
  static const _fuelAirEmissions = (
    'Fuel and air metering and auxiliary emissions',
    '燃油与空气计量及辅助排放控制',
  );
  static const _ignition = ('Ignition or misfire', '点火或失火');
  static const _emissions = ('Auxiliary emissions controls', '辅助排放控制');
  static const _outputs = ('Computer and auxiliary outputs', '控制模块及辅助输出');
  static const _transmission = ('Transmission', '变速箱');

  static const _p0Subsystems = {
    '0': _fuelAir,
    '1': _fuelAir,
    '2': ('Fuel and air metering (injectors)', '燃油与空气计量（喷油器）'),
    '3': _ignition,
    '4': _emissions,
    '5': ('Vehicle speed, idle and auxiliary inputs', '车速、怠速及辅助输入'),
    '6': _outputs,
    '7': _transmission,
    '8': _transmission,
    '9': _transmission,
  };

  static const _p2Subsystems = {
    '0': _fuelAirEmissions,
    '1': _fuelAirEmissions,
    '2': _fuelAirEmissions,
    '3': _ignition,
    '4': _emissions,
    '5': ('Auxiliary inputs', '辅助输入'),
    '6': _outputs,
    '7': _transmission,
    '8': _transmission,
    '9': _transmission,
  };

  // Curated short identifiers for offline lookup. Some older vehicles use
  // different definitions for the same chassis code.
  static const _descriptions = {
    'P0001': ('Fuel volume regulator control circuit open', '燃油量调节器控制电路开路'),
    'P0100': (
      'Mass or volume airflow sensor circuit fault',
      '空气质量或体积流量传感器电路故障',
    ),
    'P0101': (
      'Mass or volume airflow sensor signal out of range',
      '空气质量或体积流量传感器信号超出范围',
    ),
    'P0102': ('Mass or volume airflow sensor signal low', '空气质量或体积流量传感器信号过低'),
    'P0103': ('Mass or volume airflow sensor signal high', '空气质量或体积流量传感器信号过高'),
    'P0104': (
      'Intermittent mass or volume airflow sensor signal',
      '空气质量或体积流量传感器信号间歇异常',
    ),
    'P0105': (
      'Manifold absolute pressure or barometric pressure sensor circuit fault',
      '进气歧管绝对压力或大气压力传感器电路故障',
    ),
    'P0106': (
      'Manifold absolute pressure or barometric pressure signal out of range',
      '进气歧管绝对压力或大气压力信号超出范围',
    ),
    'P0107': (
      'Manifold absolute pressure or barometric pressure signal low',
      '进气歧管绝对压力或大气压力信号过低',
    ),
    'P0108': (
      'Manifold absolute pressure or barometric pressure signal high',
      '进气歧管绝对压力或大气压力信号过高',
    ),
    'P0110': (
      'Intake air temperature sensor 1 circuit fault',
      '进气温度传感器 1 电路故障',
    ),
    'P0111': (
      'Intake air temperature sensor 1 signal out of range',
      '进气温度传感器 1 信号超出范围',
    ),
    'P0112': ('Intake air temperature sensor 1 signal low', '进气温度传感器 1 信号过低'),
    'P0113': ('Intake air temperature sensor 1 signal high', '进气温度传感器 1 信号过高'),
    'P0115': (
      'Engine coolant temperature sensor 1 circuit fault',
      '发动机冷却液温度传感器 1 电路故障',
    ),
    'P0116': (
      'Engine coolant temperature sensor 1 signal out of range',
      '发动机冷却液温度传感器 1 信号超出范围',
    ),
    'P0117': (
      'Engine coolant temperature sensor 1 signal low',
      '发动机冷却液温度传感器 1 信号过低',
    ),
    'P0118': (
      'Engine coolant temperature sensor 1 signal high',
      '发动机冷却液温度传感器 1 信号过高',
    ),
    'P0120': (
      'Throttle/pedal position sensor A circuit fault',
      '节气门或踏板位置传感器 A 电路故障',
    ),
    'P0121': (
      'Throttle/pedal position sensor A signal out of range',
      '节气门或踏板位置传感器 A 信号超出范围',
    ),
    'P0122': (
      'Throttle/pedal position sensor A signal low',
      '节气门或踏板位置传感器 A 信号过低',
    ),
    'P0123': (
      'Throttle/pedal position sensor A signal high',
      '节气门或踏板位置传感器 A 信号过高',
    ),
    'P0125': (
      'Coolant temperature too low for closed-loop fuel control',
      '冷却液温度过低，无法进行闭环燃油控制',
    ),
    'P0128': (
      'Coolant temperature below thermostat regulating temperature',
      '冷却液温度低于节温器调节温度',
    ),
    'P0130': (
      'Oxygen sensor circuit fault (bank 1, sensor 1)',
      '氧传感器电路故障（第 1 排，传感器 1）',
    ),
    'P0131': (
      'Oxygen sensor voltage low (bank 1, sensor 1)',
      '氧传感器电压过低（第 1 排，传感器 1）',
    ),
    'P0132': (
      'Oxygen sensor voltage high (bank 1, sensor 1)',
      '氧传感器电压过高（第 1 排，传感器 1）',
    ),
    'P0133': (
      'Slow oxygen sensor response (bank 1, sensor 1)',
      '氧传感器响应缓慢（第 1 排，传感器 1）',
    ),
    'P0134': (
      'No oxygen sensor activity (bank 1, sensor 1)',
      '氧传感器无信号活动（第 1 排，传感器 1）',
    ),
    'P0135': (
      'Oxygen sensor heater circuit fault (bank 1, sensor 1)',
      '氧传感器加热电路故障（第 1 排，传感器 1）',
    ),
    'P0136': (
      'Oxygen sensor circuit fault (bank 1, sensor 2)',
      '氧传感器电路故障（第 1 排，传感器 2）',
    ),
    'P0141': (
      'Oxygen sensor heater circuit fault (bank 1, sensor 2)',
      '氧传感器加热电路故障（第 1 排，传感器 2）',
    ),
    'P0150': (
      'Oxygen sensor circuit fault (bank 2, sensor 1)',
      '氧传感器电路故障（第 2 排，传感器 1）',
    ),
    'P0155': (
      'Oxygen sensor heater circuit fault (bank 2, sensor 1)',
      '氧传感器加热电路故障（第 2 排，传感器 1）',
    ),
    'P0161': (
      'Oxygen sensor heater circuit fault (bank 2, sensor 2)',
      '氧传感器加热电路故障（第 2 排，传感器 2）',
    ),
    'P0170': ('Fuel trim fault (bank 1)', '燃油修正故障（第 1 排）'),
    'P0171': ('Fuel mixture too lean (bank 1)', '混合气过稀（第 1 排）'),
    'P0172': ('Fuel mixture too rich (bank 1)', '混合气过浓（第 1 排）'),
    'P0173': ('Fuel trim fault (bank 2)', '燃油修正故障（第 2 排）'),
    'P0174': ('Fuel mixture too lean (bank 2)', '混合气过稀（第 2 排）'),
    'P0175': ('Fuel mixture too rich (bank 2)', '混合气过浓（第 2 排）'),
    'P0200': ('Fuel injector circuit fault or open circuit', '喷油器电路故障或开路'),
    'P0300': ('Random or multiple cylinder misfires detected', '检测到随机或多缸失火'),
    'P0301': ('Cylinder 1 misfire detected', '检测到第 1 缸失火'),
    'P0302': ('Cylinder 2 misfire detected', '检测到第 2 缸失火'),
    'P0303': ('Cylinder 3 misfire detected', '检测到第 3 缸失火'),
    'P0304': ('Cylinder 4 misfire detected', '检测到第 4 缸失火'),
    'P0305': ('Cylinder 5 misfire detected', '检测到第 5 缸失火'),
    'P0306': ('Cylinder 6 misfire detected', '检测到第 6 缸失火'),
    'P0307': ('Cylinder 7 misfire detected', '检测到第 7 缸失火'),
    'P0308': ('Cylinder 8 misfire detected', '检测到第 8 缸失火'),
    'P0325': (
      'Knock sensor 1 circuit fault (bank 1 or single sensor)',
      '爆震传感器 1 电路故障（第 1 排或单传感器）',
    ),
    'P0335': ('Crankshaft position sensor A circuit fault', '曲轴位置传感器 A 电路故障'),
    'P0340': (
      'Camshaft position sensor A circuit fault (bank 1 or single sensor)',
      '凸轮轴位置传感器 A 电路故障（第 1 排或单传感器）',
    ),
    'P0400': ('Exhaust gas recirculation flow fault', '废气再循环流量故障'),
    'P0401': ('Insufficient exhaust gas recirculation flow', '废气再循环流量不足'),
    'P0402': ('Excessive exhaust gas recirculation flow', '废气再循环流量过大'),
    'P0420': (
      'Catalyst efficiency below threshold (bank 1)',
      '催化转化效率低于阈值（第 1 排）',
    ),
    'P0430': (
      'Catalyst efficiency below threshold (bank 2)',
      '催化转化效率低于阈值（第 2 排）',
    ),
    'P0440': ('Evaporative emissions system fault', '燃油蒸发排放系统故障'),
    'P0441': ('Incorrect evaporative emissions purge flow', '燃油蒸发排放系统清污流量异常'),
    'P0442': ('Small evaporative emissions system leak', '燃油蒸发排放系统小泄漏'),
    'P0443': (
      'Evaporative emissions purge valve control circuit fault',
      '燃油蒸发排放系统清污阀控制电路故障',
    ),
    'P0446': (
      'Evaporative emissions vent control circuit fault',
      '燃油蒸发排放系统通风控制电路故障',
    ),
    'P0450': (
      'Evaporative emissions pressure sensor circuit fault',
      '燃油蒸发排放系统压力传感器电路故障',
    ),
    'P0451': (
      'Evaporative emissions pressure sensor signal out of range',
      '燃油蒸发排放系统压力传感器信号超出范围',
    ),
    'P0452': (
      'Evaporative emissions pressure sensor signal low',
      '燃油蒸发排放系统压力传感器信号过低',
    ),
    'P0453': (
      'Evaporative emissions pressure sensor signal high',
      '燃油蒸发排放系统压力传感器信号过高',
    ),
    'P0455': ('Large evaporative emissions system leak', '燃油蒸发排放系统大泄漏'),
    'P0456': ('Very small evaporative emissions system leak', '燃油蒸发排放系统极小泄漏'),
    'P0500': ('Vehicle speed sensor A fault', '车速传感器 A 故障'),
    'P0505': ('Idle speed control system fault', '怠速控制系统故障'),
    'P0562': ('System voltage low', '系统电压过低'),
    'P0601': ('Internal control module memory checksum error', '控制模块内部存储器校验错误'),
    'P0700': (
      'Transmission control system requested the warning lamp',
      '变速箱控制系统请求点亮故障指示灯',
    ),
    'P0705': ('Transmission range sensor circuit fault', '变速箱挡位范围传感器电路故障'),
    'P0715': (
      'Transmission input/turbine speed sensor A circuit fault',
      '变速箱输入轴或涡轮转速传感器 A 电路故障',
    ),
    'P0720': (
      'Transmission output speed sensor circuit fault',
      '变速箱输出轴转速传感器电路故障',
    ),
    'P0730': ('Incorrect transmission gear ratio', '变速箱传动比不正确'),
    'P0740': (
      'Torque converter clutch circuit fault or open circuit',
      '液力变矩器锁止离合器电路故障或开路',
    ),
    'P0741': (
      'Torque converter clutch performance fault or stuck off',
      '液力变矩器锁止离合器性能异常或卡在分离位置',
    ),
    'P0750': ('Shift solenoid A fault', '换挡电磁阀 A 故障'),
    'P2002': (
      'Particulate filter efficiency below threshold (bank 1)',
      '颗粒捕集器效率低于阈值（第 1 排）',
    ),
    'P2195': (
      'Oxygen sensor signal biased or stuck lean (bank 1, sensor 1)',
      '氧传感器信号偏稀或卡在偏稀状态（第 1 排，传感器 1）',
    ),
    'C0031': ('Left front wheel speed sensor', '左前轮速传感器'),
    'C0035': ('Right front wheel speed sensor supply', '右前轮速传感器供电'),
    'C0037': ('Left rear wheel speed sensor', '左后轮速传感器'),
    'C003A': ('Right rear wheel speed sensor', '右后轮速传感器'),
    'C0040': ('Brake pedal switch A', '制动踏板开关 A'),
    'C0045': ('Brake pressure sensor B', '制动压力传感器 B'),
    'C0050': (
      'Right rear wheel speed sensor circuit (legacy GM usage)',
      '右后轮速传感器电路（通用汽车旧版定义）',
    ),
    'B0001': (
      'Driver frontal airbag stage 1 deployment control',
      '驾驶员正面安全气囊第 1 级点火控制',
    ),
    'B0002': (
      'Driver frontal airbag stage 2 deployment control',
      '驾驶员正面安全气囊第 2 级点火控制',
    ),
    'B0100': ('Sensor cleaning air blower actuator A', '传感器清洁空气鼓风机执行器 A'),
    'U0073': ('Control module communication bus A off', '控制模块通信总线 A 关闭'),
    'U0100': (
      'Lost communication with engine or powertrain control module A',
      '与发动机或动力总成控制模块 A 失去通信',
    ),
    'U0101': (
      'Lost communication with transmission control module',
      '与变速箱控制模块失去通信',
    ),
    'U0121': ('Lost communication with ABS control module', '与防抱死制动系统控制模块失去通信'),
    'U0140': ('Lost communication with body control module', '与车身控制模块失去通信'),
    'U0151': (
      'Lost communication with restraints control module',
      '与乘员约束系统控制模块失去通信',
    ),
    'U0155': ('Lost communication with instrument cluster', '与仪表盘控制模块失去通信'),
  };
}
