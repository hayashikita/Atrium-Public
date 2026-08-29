import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dartssh2/dartssh2.dart';
import 'package:fl_clash/features/himitsu/gallery/gallery_store.dart';
import 'package:fl_clash/features/himitsu/strings.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter/material.dart';
import 'package:xterm/xterm.dart';

class TerminalSessionView extends StatefulWidget {
  const TerminalSessionView({
    required this.profile,
    required this.password,
    required this.store,
    super.key,
  });

  final GalleryProfile profile;
  final String password;
  final GalleryStore store;

  @override
  State<TerminalSessionView> createState() => _TerminalSessionViewState();
}

class _TerminalSessionViewState extends State<TerminalSessionView> {
  final _terminal = Terminal(maxLines: 10000);
  SSHClient? _client;
  SSHSession? _session;
  StreamSubscription<String>? _stdout;
  StreamSubscription<String>? _stderr;
  Object? _error;
  bool _connecting = true;

  @override
  void initState() {
    super.initState();
    _connect();
  }

  Future<bool> _verifyHostKey(String type, Uint8List fingerprint) async {
    final value = utf8.decode(fingerprint);
    final saved = await widget.store.fingerprint(widget.profile.id);
    if (saved == value) return true;
    if (!mounted) return false;
    final accepted = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: Text(
          saved == null
              ? context.himitsu.trustHost
              : context.himitsu.hostKeyChanged,
        ),
        content: SelectableText(
          '$type\n${context.himitsu.fingerprint}:\n$value',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(context.himitsu.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(context.himitsu.trustAndConnect),
          ),
        ],
      ),
    );
    if (accepted == true) {
      await widget.store.saveFingerprint(widget.profile.id, value);
      return true;
    }
    return false;
  }

  Future<void> _connect() async {
    await _close();
    if (mounted) {
      setState(() {
        _connecting = true;
        _error = null;
      });
    }
    try {
      final socket = await SSHSocket.connect(
        widget.profile.address,
        widget.profile.port ?? 22,
        timeout: const Duration(seconds: 15),
      );
      final client = SSHClient(
        socket,
        username: widget.profile.username,
        onPasswordRequest: () => widget.password,
        onVerifyHostKey: _verifyHostKey,
        handshakeTimeout: const Duration(seconds: 15),
        authTimeout: const Duration(seconds: 15),
      );
      final session = await client.shell(
        pty: SSHPtyConfig(
          width: _terminal.viewWidth,
          height: _terminal.viewHeight,
        ),
      );
      _client = client;
      _session = session;
      _terminal.buffer.clear();
      _terminal.buffer.setCursor(0, 0);
      _terminal.onOutput = (value) => session.write(utf8.encode(value));
      _terminal.onResize = (width, height, pixelWidth, pixelHeight) {
        session.resizeTerminal(width, height, pixelWidth, pixelHeight);
      };
      _stdout = session.stdout
          .cast<List<int>>()
          .transform(const Utf8Decoder(allowMalformed: true))
          .listen(_terminal.write);
      _stderr = session.stderr
          .cast<List<int>>()
          .transform(const Utf8Decoder(allowMalformed: true))
          .listen(_terminal.write);
      if (mounted) setState(() => _connecting = false);
    } catch (error) {
      if (mounted) {
        setState(() {
          _error = error;
          _connecting = false;
        });
      }
    }
  }

  void _send(List<int> value) {
    // Ensure we pass a Uint8List to SSHSession.write to satisfy the expected type.
    final bytes = value is Uint8List ? value : Uint8List.fromList(value);
    _session?.write(bytes);
  }

  Future<void> _close() async {
    await _stdout?.cancel();
    await _stderr?.cancel();
    _session?.close();
    _client?.close();
    _stdout = null;
    _stderr = null;
    _session = null;
    _client = null;
  }

  @override
  void dispose() {
    _close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return CommonScaffold(
      title: widget.profile.name,
      actions: [
        IconButton(
          tooltip: context.himitsu.retry,
          onPressed: _connecting ? null : _connect,
          icon: const Icon(Icons.refresh),
        ),
      ],
      body: Column(
        children: [
          if (_connecting) const LinearProgressIndicator(),
          if (_error != null)
            MaterialBanner(
              content: Text(_error.toString()),
              actions: [
                TextButton(
                  onPressed: _connect,
                  child: Text(context.himitsu.retry),
                ),
              ],
            ),
          Expanded(
            child: ColoredBox(
              color: const Color(0xFF101010),
              child: TerminalView(
                _terminal,
                autofocus: true,
                textStyle: const TerminalStyle(fontFamily: 'JetBrainsMono'),
              ),
            ),
          ),
          SafeArea(
            top: false,
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
              child: Row(
                children: [
                  _KeyButton(label: 'Esc', onTap: () => _send([27])),
                  _KeyButton(label: 'Tab', onTap: () => _send([9])),
                  _KeyButton(label: 'Ctrl+C', onTap: () => _send([3])),
                  _KeyButton(label: '↑', onTap: () => _send([27, 91, 65])),
                  _KeyButton(label: '↓', onTap: () => _send([27, 91, 66])),
                  _KeyButton(label: '←', onTap: () => _send([27, 91, 68])),
                  _KeyButton(label: '→', onTap: () => _send([27, 91, 67])),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _KeyButton extends StatelessWidget {
  const _KeyButton({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 3),
      child: OutlinedButton(onPressed: onTap, child: Text(label)),
    );
  }
}
