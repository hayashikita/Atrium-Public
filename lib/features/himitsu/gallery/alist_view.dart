import 'package:dio/dio.dart';
import 'package:fl_clash/features/himitsu/gallery/gallery_store.dart';
import 'package:fl_clash/features/himitsu/strings.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

class AlistBrowserView extends StatefulWidget {
  const AlistBrowserView({
    required this.profile,
    required this.password,
    super.key,
  });

  final GalleryProfile profile;
  final String password;

  @override
  State<AlistBrowserView> createState() => _AlistBrowserViewState();
}

class _AlistBrowserViewState extends State<AlistBrowserView> {
  late final Dio _dio;
  String? _token;
  String _path = '/';
  List<_AlistEntry> _entries = [];
  Object? _error;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _dio = Dio(
      BaseOptions(
        baseUrl: widget.profile.address,
        connectTimeout: const Duration(seconds: 15),
        receiveTimeout: const Duration(seconds: 30),
      ),
    );
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      _token ??= await _login();
      final response = await _dio.post<Map<String, dynamic>>(
        '/api/fs/list',
        data: {'path': _path, 'page': 1, 'per_page': 0, 'refresh': false},
        options: Options(headers: {'Authorization': _token}),
      );
      final data = _data(response.data);
      final content = data['content'] as List<dynamic>? ?? [];
      final entries =
          content
              .map((item) => _AlistEntry.fromJson(item as Map<String, dynamic>))
              .toList()
            ..sort((a, b) {
              if (a.isDirectory != b.isDirectory) return a.isDirectory ? -1 : 1;
              return a.name.toLowerCase().compareTo(b.name.toLowerCase());
            });
      if (mounted) setState(() => _entries = entries);
    } catch (error) {
      if (mounted) setState(() => _error = error);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<String> _login() async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/api/auth/login',
      data: {'username': widget.profile.username, 'password': widget.password},
    );
    final data = _data(response.data);
    final token = data['token'] as String?;
    if (token == null || token.isEmpty)
      throw StateError(context.himitsu.loginFailed);
    return token;
  }

  Map<String, dynamic> _data(Map<String, dynamic>? body) {
    if (body == null || body['code'] != 200) {
      throw StateError(
        body?['message']?.toString() ?? context.himitsu.loginFailed,
      );
    }
    return body['data'] as Map<String, dynamic>? ?? {};
  }

  String _childPath(String name) {
    return _path == '/' ? '/$name' : '$_path/$name';
  }

  Future<void> _open(_AlistEntry entry) async {
    if (entry.isDirectory) {
      setState(() => _path = _childPath(entry.name));
      await _load();
      return;
    }
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        '/api/fs/get',
        data: {'path': _childPath(entry.name)},
        options: Options(headers: {'Authorization': _token}),
      );
      final rawUrl = _data(response.data)['raw_url'] as String?;
      if (rawUrl == null || !await launchUrl(Uri.parse(rawUrl))) {
        throw StateError('Unable to open ${entry.name}');
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(error.toString())));
      }
    }
  }

  Future<void> _goUp() async {
    if (_path == '/') return;
    final parts = _path.split('/')..removeLast();
    setState(() => _path = parts.join('/').isEmpty ? '/' : parts.join('/'));
    await _load();
  }

  Future<void> _createFolder() async {
    final controller = TextEditingController();
    final name = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(context.himitsu.newFolder),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: InputDecoration(labelText: context.himitsu.folderName),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(context.himitsu.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, controller.text.trim()),
            child: Text(context.himitsu.save),
          ),
        ],
      ),
    );
    controller.dispose();
    if (name == null || name.isEmpty) return;
    await _dio.post<Map<String, dynamic>>(
      '/api/fs/mkdir',
      data: {'path': _childPath(name)},
      options: Options(headers: {'Authorization': _token}),
    );
    await _load();
  }

  Future<void> _delete(_AlistEntry entry) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(context.himitsu.delete),
        content: Text(entry.name),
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
    if (confirmed != true) return;
    await _dio.post<Map<String, dynamic>>(
      '/api/fs/remove',
      data: {
        'dir': _path,
        'names': [entry.name],
      },
      options: Options(headers: {'Authorization': _token}),
    );
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    return CommonScaffold(
      title: widget.profile.name,
      actions: [
        IconButton(
          tooltip: context.himitsu.newFolder,
          onPressed: _loading ? null : _createFolder,
          icon: const Icon(Icons.create_new_folder_outlined),
        ),
        IconButton(
          tooltip: context.himitsu.refresh,
          onPressed: _loading ? null : _load,
          icon: const Icon(Icons.refresh),
        ),
      ],
      body: Column(
        children: [
          if (_loading) const LinearProgressIndicator(),
          ListTile(
            leading: IconButton(
              onPressed: _path == '/' ? null : _goUp,
              icon: const Icon(Icons.arrow_upward),
            ),
            title: Text(_path, maxLines: 1, overflow: TextOverflow.ellipsis),
          ),
          const Divider(height: 1),
          Expanded(child: _buildBody()),
        ],
      ),
    );
  }

  Widget _buildBody() {
    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.cloud_off_outlined, size: 56),
              const SizedBox(height: 12),
              Text(_error.toString(), textAlign: TextAlign.center),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: _load,
                child: Text(context.himitsu.retry),
              ),
            ],
          ),
        ),
      );
    }
    if (!_loading && _entries.isEmpty) {
      return Center(child: Text(context.himitsu.emptyFolder));
    }
    return ListView.separated(
      itemCount: _entries.length,
      separatorBuilder: (_, _) => const Divider(height: 1, indent: 72),
      itemBuilder: (context, index) {
        final entry = _entries[index];
        return ListTile(
          leading: Icon(
            entry.isDirectory
                ? Icons.folder_outlined
                : Icons.insert_drive_file_outlined,
            color: entry.isDirectory
                ? Theme.of(context).colorScheme.primary
                : null,
          ),
          title: Text(entry.name),
          subtitle: entry.isDirectory ? null : Text(_formatSize(entry.size)),
          trailing: PopupMenuButton<String>(
            onSelected: (value) {
              if (value == 'delete') _delete(entry);
            },
            itemBuilder: (context) => [
              PopupMenuItem(
                value: 'delete',
                child: Text(context.himitsu.delete),
              ),
            ],
          ),
          onTap: () => _open(entry),
        );
      },
    );
  }

  String _formatSize(int size) {
    if (size < 1024) return '$size B';
    if (size < 1024 * 1024) return '${(size / 1024).toStringAsFixed(1)} KB';
    if (size < 1024 * 1024 * 1024) {
      return '${(size / 1024 / 1024).toStringAsFixed(1)} MB';
    }
    return '${(size / 1024 / 1024 / 1024).toStringAsFixed(1)} GB';
  }
}

class _AlistEntry {
  const _AlistEntry({
    required this.name,
    required this.isDirectory,
    required this.size,
  });

  final String name;
  final bool isDirectory;
  final int size;

  factory _AlistEntry.fromJson(Map<String, dynamic> json) {
    return _AlistEntry(
      name: json['name'] as String,
      isDirectory: json['is_dir'] as bool? ?? false,
      size: json['size'] as int? ?? 0,
    );
  }
}
