import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../apis/auth_repository.dart';
import '../models/auth_countries.dart';
import 'session_controller.dart';

final countryCatalogProvider =
    AsyncNotifierProvider<CountryCatalogController, List<AuthCountry>>(
      CountryCatalogController.new,
    );

class CountryCatalogController extends AsyncNotifier<List<AuthCountry>> {
  @override
  Future<List<AuthCountry>> build() async {
    final remote = await ref.read(authRepositoryProvider).countries();
    if (remote.isEmpty) return AuthCountries.all;
    return remote;
  }
}

/// Loads dial codes once, and only while login or registration is required.
class CountryCatalogBootstrap extends ConsumerWidget {
  const CountryCatalogBootstrap({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final signedOut = ref.watch(
      sessionProvider.select(
        (session) => session.value?.status == SessionStatus.signedOut,
      ),
    );
    if (signedOut) ref.watch(countryCatalogProvider);
    return const SizedBox.shrink();
  }
}
