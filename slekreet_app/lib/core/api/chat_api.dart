import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../features/chat/models/chat_message.dart';
import '../config/app_config.dart';

/// One streamed event from the backend's SSE `/chat` endpoint.
sealed class ChatStreamEvent {
  const ChatStreamEvent();
}

class ChatTokenEvent extends ChatStreamEvent {
  const ChatTokenEvent(this.delta);
  final String delta;
}

class ChatDoneEvent extends ChatStreamEvent {
  const ChatDoneEvent(this.finishReason);
  final String finishReason;
}

class ChatErrorEvent extends ChatStreamEvent {
  const ChatErrorEvent(this.message);
  final String message;
}

/// Streams a chat completion from the backend.
///
/// The backend speaks Server-Sent Events with named events:
///   token / done / end / error
class ChatApi {
  ChatApi({http.Client? client, String? baseUrl})
      : _client = client ?? http.Client(),
        _baseUrl = baseUrl ?? AppConfig.apiBaseUrl;

  final http.Client _client;
  final String _baseUrl;

  /// POSTs the conversation to the backend and yields [ChatStreamEvent]s
  /// as the server emits SSE frames.
  Stream<ChatStreamEvent> sendMessage(List<ChatMessage> messages) async* {
    final uri = Uri.parse('$_baseUrl/chat');
    final request = http.Request('POST', uri)
      ..headers['Content-Type'] = 'application/json'
      ..headers['Accept'] = 'text/event-stream'
      ..body = jsonEncode({
        'messages': messages
            .where((m) => m.role != ChatRole.system)
            .map((m) => {'role': m.role.wire, 'content': m.content})
            .toList(),
      });

    final http.StreamedResponse response;
    try {
      response = await _client.send(request);
    } catch (e) {
      yield ChatErrorEvent('Could not reach the server: $e');
      return;
    }

    if (response.statusCode != 200) {
      final body = await response.stream.bytesToString();
      yield ChatErrorEvent('Server returned ${response.statusCode}: $body');
      return;
    }

    final lines = response.stream
        .transform(utf8.decoder)
        .transform(const LineSplitter());

    String currentEvent = 'message';
    final dataBuffer = StringBuffer();

    await for (final line in lines) {
      if (line.isEmpty) {
        // Dispatch the buffered SSE frame.
        if (dataBuffer.isNotEmpty) {
          final raw = dataBuffer.toString();
          dataBuffer.clear();
          final event = _decodeFrame(currentEvent, raw);
          if (event != null) yield event;
          if (event is ChatDoneEvent || event is ChatErrorEvent) {
            // We still consume the trailing 'end' event but it's safe
            // either way — caller treats first done/error as terminal.
          }
        }
        currentEvent = 'message';
        continue;
      }

      if (line.startsWith(':')) continue; // SSE comment — ignore

      if (line.startsWith('event:')) {
        currentEvent = line.substring(6).trim();
      } else if (line.startsWith('data:')) {
        if (dataBuffer.isNotEmpty) dataBuffer.write('\n');
        dataBuffer.write(line.substring(5).trim());
      }
      // Other SSE fields (id, retry) are not used here.
    }

    // Flush any trailing frame the server didn't terminate with a blank line.
    if (dataBuffer.isNotEmpty) {
      final event = _decodeFrame(currentEvent, dataBuffer.toString());
      if (event != null) yield event;
    }
  }

  ChatStreamEvent? _decodeFrame(String event, String data) {
    if (data.isEmpty) return null;
    try {
      final json = jsonDecode(data) as Map<String, dynamic>;
      switch (event) {
        case 'token':
          final content = json['content'] as String? ?? '';
          if (content.isEmpty) return null;
          return ChatTokenEvent(content);
        case 'done':
          return ChatDoneEvent(
            json['finish_reason'] as String? ?? 'stop',
          );
        case 'error':
          return ChatErrorEvent(
            json['error'] as String? ?? 'Unknown server error',
          );
        case 'end':
          return null; // purely a terminator
        default:
          return null;
      }
    } catch (_) {
      return null;
    }
  }

  void dispose() {
    _client.close();
  }
}
