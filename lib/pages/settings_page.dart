import 'package:material_ui/material_ui.dart';

import '../services/credentials_store.dart';
import '../services/sender_id_store.dart';
import '../widgets/text_prompt_dialog.dart';
import 'onboarding_page.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({
    super.key,
    this.store = const CredentialsStore(),
    this.senderIds,
  });

  final CredentialsStore store;
  final SenderIdStore? senderIds;

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  late final SenderIdStore _senderIds = widget.senderIds ?? SenderIdStore();
  late Future<String?> _username = widget.store.readUsername();
  late Future<String?> _defaultSenderId = _senderIds.loadDefault();

  Future<void> _chooseDefaultSenderId(String? current) async {
    final choice = await showDialog<_DefaultSenderChoice>(
      context: context,
      builder: (context) => SimpleDialog(
        title: const Text('Standard-Absenderkennung'),
        children: [
          SimpleDialogOption(
            onPressed: () =>
                Navigator.of(context).pop(_DefaultSenderChoice.firmensms),
            child: const ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(Icons.verified_outlined),
              title: Text(SenderIdStore.firmensmsDefault),
              subtitle: Text('FirmenSMS-Standardabsender'),
            ),
          ),
          SimpleDialogOption(
            onPressed: () =>
                Navigator.of(context).pop(_DefaultSenderChoice.custom),
            child: const ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(Icons.edit_outlined),
              title: Text('Eigene Absenderkennung'),
            ),
          ),
          SimpleDialogOption(
            onPressed: () =>
                Navigator.of(context).pop(_DefaultSenderChoice.none),
            child: const ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(Icons.clear),
              title: Text('Keine'),
              subtitle: Text('Feld bleibt beim Start leer'),
            ),
          ),
        ],
      ),
    );
    if (choice == null || !mounted) {
      return;
    }
    String? senderId;
    switch (choice) {
      case _DefaultSenderChoice.firmensms:
        senderId = SenderIdStore.firmensmsDefault;
      case _DefaultSenderChoice.none:
        senderId = null;
      case _DefaultSenderChoice.custom:
        final entered = await showTextPromptDialog(
          context,
          title: 'Standard-Absenderkennung',
          hintText: 'Absenderkennung eingeben',
          initialValue: current ?? '',
          maxLength: 17,
        );
        if (entered == null) {
          return;
        }
        senderId = entered;
    }
    await _senderIds.setDefault(senderId);
    if (mounted) {
      setState(() {
        _defaultSenderId = _senderIds.loadDefault();
      });
    }
  }

  Future<void> _askForUsername(String current) async {
    final username = await showTextPromptDialog(
      context,
      title: 'Benutzername',
      hintText: 'Benutzername eingeben',
      initialValue: current,
    );
    if (username == null) {
      return;
    }
    await widget.store.writeUsername(username);
    if (mounted) {
      setState(() {
        _username = Future.value(username);
      });
    }
  }

  Future<void> _askForPassword() async {
    final password = await showTextPromptDialog(
      context,
      title: 'Passwort',
      hintText: 'Passwort eingeben',
      obscureText: true,
    );
    if (password != null) {
      await widget.store.writePassword(password);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Einstellungen')),
      body: SafeArea(
        top: false,
        child: FutureBuilder<String?>(
          future: _username,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            final username = snapshot.data ?? '';
            return ListView(
              children: [
                const _SectionTitle('Authentifizierung'),
                ListTile(
                  leading: const Icon(Icons.person),
                  title: const Text('Benutzername'),
                  subtitle: Text(
                    username.isNotEmpty ? username : '(noch nicht gesetzt)',
                  ),
                  onTap: () => _askForUsername(username),
                ),
                ListTile(
                  leading: const Icon(Icons.vpn_key),
                  title: const Text('Passwort (Programmspezifisch)'),
                  subtitle: const Text('(verborgen)'),
                  onTap: _askForPassword,
                ),
                const _SectionTitle('Absender'),
                FutureBuilder<String?>(
                  future: _defaultSenderId,
                  builder: (context, snapshot) => ListTile(
                    leading: const Icon(Icons.badge_outlined),
                    title: const Text('Standard-Absenderkennung'),
                    subtitle: Text(
                      snapshot.data ?? '(keine, Feld bleibt leer)',
                    ),
                    onTap: () => _chooseDefaultSenderId(snapshot.data),
                  ),
                ),
                const _SectionTitle('Hilfe'),
                ListTile(
                  leading: const Icon(Icons.school_outlined),
                  title: const Text('Einführung erneut anzeigen'),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      fullscreenDialog: true,
                      builder: (context) => OnboardingPage(
                        credentials: widget.store,
                        onFinished: () => Navigator.of(context).pop(),
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
      child: Text(
        text,
        style: theme.textTheme.titleSmall?.copyWith(
          color: theme.colorScheme.primary,
        ),
      ),
    );
  }
}

enum _DefaultSenderChoice { firmensms, custom, none }
