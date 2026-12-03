/// Shared by the property editor and imported preset validation.
class DashboardSettingsValidator {
  const DashboardSettingsValidator();

  List<String> validate(Map<String, dynamic> settings) {
    final errors = <String>[];
    for (final key in [
      'min',
      'max',
      'alertMin',
      'alertMax',
      'precision',
      'redline',
    ]) {
      if (!settings.containsKey(key)) continue;
      final value = settings[key];
      if (value is! num || !value.isFinite) errors.add('finite:$key');
    }
    for (final key in [
      'showName',
      'showValue',
      'showUnit',
      'alertEnabled',
      'autoScale',
      'lockAspect',
      'showTicks',
      'showChartAxis',
    ]) {
      if (settings.containsKey(key) && settings[key] is! bool) {
        errors.add('boolean:$key');
      }
    }
    for (final key in [
      'label',
      'labelKey',
      'unit',
      'template',
      'text',
      'statusNormalText',
      'statusWarningText',
      'statusCriticalText',
      'needleStyle',
    ]) {
      if (settings.containsKey(key) && settings[key] is! String) {
        errors.add('text:$key');
      }
    }
    if (errors.isNotEmpty) return errors;
    final min = (settings['min'] as num?) ?? 0;
    final max = (settings['max'] as num?) ?? 100;
    if (max <= min) errors.add('range');
    final lower = (settings['alertMin'] as num?) ?? min;
    final upper = (settings['alertMax'] as num?) ?? max;
    if (lower > upper) errors.add('alertRange');
    final precision = settings['precision'] as num?;
    if (precision != null &&
        (precision < 0 ||
            precision > 6 ||
            precision != precision.truncateToDouble())) {
      errors.add('precision');
    }
    final needleStyle = settings['needleStyle'];
    if (needleStyle is String &&
        needleStyle != 'outer' &&
        needleStyle != 'center') {
      errors.add('needleStyle');
    }
    final align = settings['align'];
    if (align != null) {
      if (align is! String) {
        errors.add('text:align');
      } else if (align != 'left' && align != 'center' && align != 'right') {
        errors.add('align');
      }
    }
    final barOrientation = settings['barOrientation'];
    if (barOrientation != null) {
      if (barOrientation is! String) {
        errors.add('text:barOrientation');
      } else if (barOrientation != 'auto' &&
          barOrientation != 'horizontal' &&
          barOrientation != 'vertical') {
        errors.add('barOrientation');
      }
    }
    final statusWarningAt = settings['statusWarningAt'];
    final statusCriticalAt = settings['statusCriticalAt'];
    if (statusWarningAt != null &&
        (statusWarningAt is! num || !statusWarningAt.isFinite)) {
      errors.add('finite:statusWarningAt');
    }
    if (statusCriticalAt != null &&
        (statusCriticalAt is! num || !statusCriticalAt.isFinite)) {
      errors.add('finite:statusCriticalAt');
    }
    if (statusWarningAt is num &&
        statusCriticalAt is num &&
        statusWarningAt > statusCriticalAt) {
      errors.add('statusRange');
    }
    final slots = settings['slots'];
    if (slots != null && slots is! Map) {
      errors.add('slots');
    } else if (slots is Map) {
      for (final entry in slots.entries) {
        final slot = entry.key.toString();
        final value = entry.value;
        if (value is! Map) {
          errors.add('slots/$slot');
          continue;
        }
        for (final key in [
          'min',
          'max',
          'warningAt',
          'criticalAt',
          'alertMin',
          'alertMax',
        ]) {
          final candidate = value[key];
          if (candidate != null && (candidate is! num || !candidate.isFinite)) {
            errors.add('finite:slots/$slot/$key');
          }
        }
        final min = value['min'];
        final max = value['max'];
        if (min is num &&
            max is num &&
            min.isFinite &&
            max.isFinite &&
            max <= min) {
          errors.add('range:slots/$slot');
        }
        final alertMin = value['alertMin'];
        final alertMax = value['alertMax'];
        if (alertMin is num &&
            alertMax is num &&
            alertMin.isFinite &&
            alertMax.isFinite &&
            alertMin > alertMax) {
          errors.add('alertRange:slots/$slot');
        }
        for (final key in [
          'showName',
          'showValue',
          'showUnit',
          'alertEnabled',
        ]) {
          if (value.containsKey(key) && value[key] is! bool) {
            errors.add('boolean:slots/$slot/$key');
          }
        }
        for (final key in ['binding', 'label', 'unit', 'accent']) {
          if (value.containsKey(key) && value[key] is! String) {
            errors.add('text:slots/$slot/$key');
          }
        }
      }
    }
    return errors;
  }
}
