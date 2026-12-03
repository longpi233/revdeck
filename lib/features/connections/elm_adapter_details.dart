import 'package:flutter/material.dart';
import 'package:obd_dashboard/domain/obd/elm327/elm_adapter_profile.dart';
import 'package:obd_dashboard/l10n/generated/app_localizations.dart';

class ElmAdapterDetails extends StatelessWidget {
  const ElmAdapterDetails({required this.info, super.key});

  final ElmAdapterInfo info;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final protocol =
        info.detectedProtocol ??
        ObdProtocolSelection.values
            .where((selection) => selection.number == info.protocolNumber)
            .firstOrNull
            ?.displayName;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(l10n.diagnosticsAdapter(info.adapterBanner)),
        Text(l10n.diagnosticsProtocol(protocol ?? l10n.dataUnavailable)),
      ],
    );
  }
}
