import 'package:flutter/material.dart';

import '../config/app_config.dart';

/// Підпис поточного середовища (з env/dev.json або env/prod.json)
/// на екранах авторизації.
class EnvCaption extends StatelessWidget {
  const EnvCaption({super.key});

  @override
  Widget build(BuildContext context) {
    return Text(
      '${AppConfig.appName} · env: ${AppConfig.env}',
      key: const Key('env-caption'),
      style: const TextStyle(color: Colors.grey, fontSize: 12),
    );
  }
}
