import 'package:supabase_flutter/supabase_flutter.dart';
import 'application/workspace.dart';
import 'data/backend.dart';
import 'data/demo.dart';
import 'domain/account.dart';
import 'domain/customers.dart';
import 'presentation/auth.dart';
import 'presentation/common.dart';
import 'presentation/dashboard.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Supabase.initialize(
    debug: false,
    url: const String.fromEnvironment(
      'SUPABASE_URL',
      defaultValue: 'https://ghgvfyrnvknsukldwdur.supabase.co',
    ),
    publishableKey: const String.fromEnvironment(
      'SUPABASE_PUBLISHABLE_KEY',
      defaultValue: 'sb_publishable_L8ek2ot4gLf3knw7KXz4YQ_XDL_4PDI',
    ),
  );
  final client = Supabase.instance.client;
  runApp(
    ProviderScope(
      overrides: [
        authProvider.overrideWithValue(SupabaseAuthRepository(client)),
        errorMessageProvider.overrideWithValue(messageFor),
      ],
      child: AirCargo(repository: SupabaseCargo(client)),
    ),
  );
}

class AirCargo extends ConsumerStatefulWidget {
  const AirCargo({super.key, required this.repository});
  final WorkspaceRepository repository;
  @override
  ConsumerState<AirCargo> createState() => _AirCargoState();
}

class _AirCargoState extends ConsumerState<AirCargo> {
  DemoCargo? demo;
  @override
  Widget build(BuildContext context) {
    final session = ref.watch(sessionProvider);
    final user = session.value;
    final account =
        user ??
        (demo == null
            ? null
            : const Account('demo', 'Alex Morgan', 'Demo workspace'));
    final Widget home;
    if (account?.recovering == true) {
      home = const AuthScreen(recovery: true);
    } else if (account != null) {
      home = Dashboard(
        account: account,
        onExit: user == null
            ? () {
                setState(() => demo = null);
              }
            : null,
      );
    } else if (session.isLoading) {
      home = const Scaffold(body: Center(child: CircularProgressIndicator()));
    } else {
      home = AuthScreen(onDemo: () => setState(() => demo = DemoCargo()));
    }
    return ProviderScope(
      key: ValueKey((account?.id, account?.recovering)),
      overrides: [
        repositoryProvider.overrideWithValue(
          user == null && demo != null ? demo! : widget.repository,
        ),
      ],
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'AirCargo',
        theme: appTheme(),
        home: home,
      ),
    );
  }
}
