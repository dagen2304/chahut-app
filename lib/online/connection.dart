import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:web_socket_channel/web_socket_channel.dart';

/// A WebSocket to the Chahut server that reconnects by itself.
class Connection {
  final Uri uri;

  /// Message sent after every (re)connection, e.g. to rejoin the room.
  final Map<String, dynamic>? Function() hello;
  final void Function(Map<String, dynamic> message) onMessage;
  final void Function(bool connected) onStatus;

  WebSocketChannel? _channel;
  StreamSubscription<dynamic>? _sub;
  Timer? _ping;
  Timer? _retry;
  int _attempt = 0;
  bool _closed = false;
  bool _connecting = false;
  bool connected = false;

  Connection({
    required this.uri,
    required this.hello,
    required this.onMessage,
    required this.onStatus,
  });

  void open() => _connect();

  Future<void> _connect() async {
    if (_closed || _connecting) return;
    _connecting = true;
    _retry?.cancel();
    try {
      final channel = WebSocketChannel.connect(uri);
      await channel.ready.timeout(const Duration(seconds: 8));
      if (_closed) {
        await channel.sink.close();
        return;
      }
      _channel = channel;
      _attempt = 0;
      connected = true;
      onStatus(true);
      _sub = channel.stream.listen(
        _receive,
        onDone: _dropped,
        onError: (Object _) => _dropped(),
        cancelOnError: true,
      );
      _ping?.cancel();
      _ping = Timer.periodic(const Duration(seconds: 20), (_) => send({'t': 'ping'}));
      final first = hello();
      if (first != null) send(first);
    } catch (_) {
      _scheduleRetry();
    } finally {
      _connecting = false;
    }
  }

  void _receive(dynamic raw) {
    if (raw is! String) return;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map) onMessage(Map<String, dynamic>.from(decoded));
    } catch (_) {
      // Ignore malformed messages.
    }
  }

  void _dropped() {
    _ping?.cancel();
    _sub?.cancel();
    _sub = null;
    _channel = null;
    if (connected) {
      connected = false;
      onStatus(false);
    }
    _scheduleRetry();
  }

  void _scheduleRetry() {
    if (_closed) return;
    if (connected) {
      connected = false;
      onStatus(false);
    }
    _retry?.cancel();
    final ms = min(8000, 500 * pow(2, min(_attempt, 4)).toInt());
    _attempt++;
    _retry = Timer(Duration(milliseconds: ms), _connect);
  }

  void send(Map<String, dynamic> message) {
    final channel = _channel;
    if (channel == null) return;
    try {
      channel.sink.add(jsonEncode(message));
    } catch (_) {
      // The drop handler will reconnect.
    }
  }

  Future<void> close() async {
    _closed = true;
    _retry?.cancel();
    _ping?.cancel();
    await _sub?.cancel();
    await _channel?.sink.close();
    _channel = null;
    connected = false;
  }
}

/// Accepts "chahut.example.com", "https://…" or "wss://…/ws".
Uri? serverUri(String raw) {
  var s = raw.trim();
  if (s.isEmpty) return null;
  if (s.startsWith('https://')) s = 'wss://${s.substring(8)}';
  if (s.startsWith('http://')) s = 'ws://${s.substring(7)}';
  if (!s.startsWith('ws://') && !s.startsWith('wss://')) s = 'wss://$s';
  final uri = Uri.tryParse(s);
  if (uri == null || uri.host.isEmpty) return null;
  final path = uri.path.isEmpty || uri.path == '/' ? '/ws' : uri.path;
  return uri.replace(path: path);
}
