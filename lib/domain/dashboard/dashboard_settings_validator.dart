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
    ]) {
      if (settings.containsKey(key) && settings[key] is! bool) {
        errors.add('boolean:$key');
      }
    }
    for (final key in ['label', 'labelKey', 'unit', 'template', 'text']) {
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
    return errors;
  }
}
