import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:michi_wiki/app.dart';
import 'package:michi_wiki/core/constants/env_keys.dart';

void main() {
  EnvKeys.ensureConfigured();
  runApp(const ProviderScope(child: MichiWikiApp()));
}
