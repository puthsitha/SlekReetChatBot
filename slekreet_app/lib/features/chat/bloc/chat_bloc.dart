import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:hydrated_bloc/hydrated_bloc.dart';
import 'package:uuid/uuid.dart';

import '../../../core/api/chat_api.dart';
import '../models/chat_message.dart';

part 'chat_event.dart';
part 'chat_state.dart';

/// Chat state machine, persisted via [HydratedBloc] so the conversation
/// survives across app restarts.
class ChatBloc extends HydratedBloc<ChatEvent, ChatState> {
  ChatBloc({ChatApi? api})
      : _api = api ?? ChatApi(),
        super(const ChatState()) {
    on<ChatMessageSent>(_onMessageSent);
    on<_ChatTokenReceived>(_onTokenReceived);
    on<_ChatStreamCompleted>(_onStreamCompleted);
    on<_ChatStreamFailed>(_onStreamFailed);
    on<ChatCleared>(_onCleared);
    on<ChatStreamCancelled>(_onCancelled);
  }

  final ChatApi _api;
  final _uuid = const Uuid();
  StreamSubscription<ChatStreamEvent>? _streamSub;
  String? _streamingAssistantId;

  Future<void> _onMessageSent(
    ChatMessageSent event,
    Emitter<ChatState> emit,
  ) async {
    final trimmed = event.content.trim();
    if (trimmed.isEmpty || state.isBusy) return;

    final now = DateTime.now();
    final userMsg = ChatMessage(
      id: _uuid.v4(),
      role: ChatRole.user,
      content: trimmed,
      createdAt: now,
    );

    final assistantMsg = ChatMessage(
      id: _uuid.v4(),
      role: ChatRole.assistant,
      content: '',
      createdAt: now.add(const Duration(milliseconds: 1)),
      isStreaming: true,
    );
    _streamingAssistantId = assistantMsg.id;

    emit(state.copyWith(
      messages: [...state.messages, userMsg, assistantMsg],
      status: ChatStatus.streaming,
      clearError: true,
    ));

    // Build the conversation we send upstream — exclude the empty
    // placeholder we just appended.
    final upstream = state.messages
        .where((m) => m.id != assistantMsg.id)
        .toList(growable: false);

    await _streamSub?.cancel();
    _streamSub = _api.sendMessage(upstream).listen(
      (event) {
        switch (event) {
          case ChatTokenEvent(delta: final d):
            add(_ChatTokenReceived(d));
          case ChatDoneEvent():
            // Wait for the stream to close naturally; onDone handles it.
            break;
          case ChatErrorEvent(message: final m):
            add(_ChatStreamFailed(m));
        }
      },
      onDone: () => add(const _ChatStreamCompleted()),
      onError: (Object e) => add(_ChatStreamFailed(e.toString())),
      cancelOnError: true,
    );
  }

  void _onTokenReceived(
    _ChatTokenReceived event,
    Emitter<ChatState> emit,
  ) {
    final id = _streamingAssistantId;
    if (id == null) return;

    final updated = state.messages.map((m) {
      if (m.id != id) return m;
      return m.copyWith(content: m.content + event.delta);
    }).toList(growable: false);

    emit(state.copyWith(messages: updated));
  }

  void _onStreamCompleted(
    _ChatStreamCompleted event,
    Emitter<ChatState> emit,
  ) {
    final id = _streamingAssistantId;
    _streamingAssistantId = null;

    final updated = state.messages.map((m) {
      if (m.id != id) return m;
      return m.copyWith(isStreaming: false);
    }).toList(growable: false);

    emit(state.copyWith(
      messages: updated,
      status: ChatStatus.idle,
      clearError: true,
    ));
  }

  void _onStreamFailed(
    _ChatStreamFailed event,
    Emitter<ChatState> emit,
  ) {
    final id = _streamingAssistantId;
    _streamingAssistantId = null;

    final updated = state.messages.map((m) {
      if (m.id != id) return m;
      // If we never received a token, mark the placeholder as errored.
      // If we did, keep the partial content but stop the stream indicator.
      return m.copyWith(
        isStreaming: false,
        hasError: m.content.isEmpty,
      );
    }).toList(growable: false);

    emit(state.copyWith(
      messages: updated,
      status: ChatStatus.error,
      errorMessage: event.error,
    ));
  }

  Future<void> _onCancelled(
    ChatStreamCancelled event,
    Emitter<ChatState> emit,
  ) async {
    await _streamSub?.cancel();
    _streamSub = null;
    final id = _streamingAssistantId;
    _streamingAssistantId = null;

    final updated = state.messages.map((m) {
      if (m.id != id) return m;
      return m.copyWith(isStreaming: false);
    }).toList(growable: false);

    emit(state.copyWith(messages: updated, status: ChatStatus.idle));
  }

  void _onCleared(ChatCleared event, Emitter<ChatState> emit) {
    _streamSub?.cancel();
    _streamSub = null;
    _streamingAssistantId = null;
    emit(const ChatState());
  }

  // ---- HydratedBloc -------------------------------------------------------

  @override
  ChatState? fromJson(Map<String, dynamic> json) {
    try {
      return ChatState.fromJson(json);
    } catch (_) {
      return null;
    }
  }

  @override
  Map<String, dynamic>? toJson(ChatState state) => state.toJson();

  @override
  Future<void> close() async {
    await _streamSub?.cancel();
    _api.dispose();
    return super.close();
  }
}
