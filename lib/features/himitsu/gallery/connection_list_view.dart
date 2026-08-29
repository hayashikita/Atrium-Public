import 'package:fl_clash/features/himitsu/gallery/alist_view.dart';
import 'package:fl_clash/features/himitsu/gallery/gallery_store.dart';
import 'package:fl_clash/features/himitsu/gallery/terminal_view.dart';
import 'package:fl_clash/features/himitsu/strings.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter/material.dart';

class ConnectionListView extends StatefulWidget {
  const ConnectionListView({required this.type, super.key});

  final GalleryProfileType type;

  @override
  State<ConnectionListView> createState() => _ConnectionListViewState();
}

class _ConnectionListViewState extends State<ConnectionListView> {
  final _store = GalleryStore();
  late Future<List<GalleryProfile>> _profiles;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  void _reload() {
    _profiles = _store.load(widget.type);
  }

  Future<void> _edit([GalleryProfile? profile]) async {
    final saved = await showDialog<bool>(
      context: context,
      builder: (context) =>
          _ProfileDialog(type: widget.type, profile: profile, store: _store),
    );
    if (saved == true && mounted) {
      setState(_reload);
    }
  }

  Future<void> _delete(GalleryProfile profile) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(context.himitsu.delete),
        content: Text(profile.name),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(context.himitsu.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(context.himitsu.delete),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await _store.delete(profile);
      if (mounted) setState(_reload);
    }
  }

  Future<void> _open(GalleryProfile profile) async {
    final password = await _store.password(profile.id);
    if (!mounted) return;
    final page = widget.type == GalleryProfileType.ssh
        ? TerminalSessionView(
            profile: profile,
            password: password,
            store: _store,
          )
        : AlistBrowserView(profile: profile, password: password);
    await Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => page));
  }

  @override
  Widget build(BuildContext context) {
    final title = widget.type == GalleryProfileType.ssh ? 'Terminal' : 'AList';
    return CommonScaffold(
      title: title,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _edit,
        icon: const Icon(Icons.add),
        label: Text(context.himitsu.addConnection),
      ),
      body: FutureBuilder<List<GalleryProfile>>(
        future: _profiles,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return _MessageState(
              icon: Icons.error_outline,
              message: snapshot.error.toString(),
              action: context.himitsu.retry,
              onPressed: () => setState(_reload),
            );
          }
          final profiles = snapshot.data ?? [];
          if (profiles.isEmpty) {
            return _MessageState(
              icon: widget.type == GalleryProfileType.ssh
                  ? Icons.terminal
                  : Icons.folder_open_outlined,
              message: context.himitsu.noConnections,
              action: context.himitsu.addConnection,
              onPressed: _edit,
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
            itemCount: profiles.length,
            separatorBuilder: (_, _) => const SizedBox(height: 8),
            itemBuilder: (context, index) {
              final profile = profiles[index];
              final subtitle = widget.type == GalleryProfileType.ssh
                  ? '${profile.username}@${profile.address}:${profile.port}'
                  : '${profile.address} · ${profile.username}';
              return Card(
                child: ListTile(
                  leading: Icon(
                    widget.type == GalleryProfileType.ssh
                        ? Icons.terminal
                        : Icons.cloud_outlined,
                  ),
                  title: Text(profile.name),
                  subtitle: Text(subtitle),
                  trailing: PopupMenuButton<String>(
                    onSelected: (value) {
                      if (value == 'edit') _edit(profile);
                      if (value == 'delete') _delete(profile);
                    },
                    itemBuilder: (context) => [
                      PopupMenuItem(
                        value: 'edit',
                        child: Text(context.himitsu.edit),
                      ),
                      PopupMenuItem(
                        value: 'delete',
                        child: Text(context.himitsu.delete),
                      ),
                    ],
                  ),
                  onTap: () => _open(profile),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class _ProfileDialog extends StatefulWidget {
  const _ProfileDialog({required this.type, required this.store, this.profile});

  final GalleryProfileType type;
  final GalleryProfile? profile;
  final GalleryStore store;

  @override
  State<_ProfileDialog> createState() => _ProfileDialogState();
}

class _ProfileDialogState extends State<_ProfileDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _address;
  late final TextEditingController _username;
  late final TextEditingController _port;
  final _password = TextEditingController();
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final profile = widget.profile;
    _name = TextEditingController(text: profile?.name ?? '');
    _address = TextEditingController(text: profile?.address ?? '');
    _username = TextEditingController(text: profile?.username ?? '');
    _port = TextEditingController(text: '${profile?.port ?? 22}');
    if (profile != null) {
      widget.store.password(profile.id).then((value) {
        if (mounted) _password.text = value;
      });
    }
  }

  @override
  void dispose() {
    _name.dispose();
    _address.dispose();
    _username.dispose();
    _port.dispose();
    _password.dispose();
    super.dispose();
  }

  String? _required(String? value) {
    return value == null || value.trim().isEmpty
        ? context.himitsu.requiredField
        : null;
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    final id =
        widget.profile?.id ??
        DateTime.now().microsecondsSinceEpoch.toRadixString(36);
    final profile = GalleryProfile(
      id: id,
      type: widget.type,
      name: _name.text.trim(),
      address: widget.type == GalleryProfileType.alist
          ? normalizeAlistAddress(_address.text)
          : _address.text.trim(),
      username: _username.text.trim(),
      port: widget.type == GalleryProfileType.ssh
          ? int.parse(_port.text)
          : null,
    );
    await widget.store.save(profile, _password.text);
    if (mounted) Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    final s = context.himitsu;
    return AlertDialog(
      title: Text(widget.profile == null ? s.addConnection : s.edit),
      content: SizedBox(
        width: 420,
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: _name,
                  decoration: InputDecoration(labelText: s.connectionName),
                  validator: _required,
                ),
                TextFormField(
                  controller: _address,
                  decoration: InputDecoration(
                    labelText: widget.type == GalleryProfileType.ssh
                        ? s.host
                        : s.serverUrl,
                    hintText: widget.type == GalleryProfileType.alist
                        ? 'https://alist.example.com'
                        : null,
                  ),
                  keyboardType: widget.type == GalleryProfileType.alist
                      ? TextInputType.url
                      : TextInputType.text,
                  validator: _required,
                ),
                if (widget.type == GalleryProfileType.ssh)
                  TextFormField(
                    controller: _port,
                    decoration: InputDecoration(labelText: s.port),
                    keyboardType: TextInputType.number,
                    validator: (value) {
                      final port = int.tryParse(value ?? '');
                      return port == null || port < 1 || port > 65535
                          ? s.invalidPort
                          : null;
                    },
                  ),
                TextFormField(
                  controller: _username,
                  decoration: InputDecoration(labelText: s.username),
                  validator: _required,
                ),
                TextFormField(
                  controller: _password,
                  decoration: InputDecoration(labelText: s.password),
                  obscureText: true,
                  enableSuggestions: false,
                  autocorrect: false,
                  validator: _required,
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.pop(context),
          child: Text(s.cancel),
        ),
        FilledButton(
          onPressed: _saving ? null : _save,
          child: _saving
              ? const SizedBox.square(
                  dimension: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : Text(s.save),
        ),
      ],
    );
  }
}

class _MessageState extends StatelessWidget {
  const _MessageState({
    required this.icon,
    required this.message,
    required this.action,
    required this.onPressed,
  });

  final IconData icon;
  final String message;
  final String action;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 56, color: Theme.of(context).colorScheme.outline),
            const SizedBox(height: 16),
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 16),
            FilledButton(onPressed: onPressed, child: Text(action)),
          ],
        ),
      ),
    );
  }
}
