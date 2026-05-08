part of 'chat_bloc.dart';

enum ChatStatus { idle, sending, streaming, error }

class ChatState extends Equatable {
  const ChatState({
    this.messages = const [],
    this.status = ChatStatus.idle,
    this.errorMessage,
  });

  final List<ChatMessage> messages;
  final ChatStatus status;
  final String? errorMessage;

  bool get isBusy =>
      status == ChatStatus.sending || status == ChatStatus.streaming;

  ChatState copyWith({
    List<ChatMessage>? messages,
    ChatStatus? status,
    String? errorMessage,
    bool clearError = false,
  }) {
    return ChatState(
      messages: messages ?? this.messages,
      status: status ?? this.status,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }

  Map<String, dynamic> toJson() => {
        'messages': messages.map((m) => m.toJson()).toList(),
        // We never persist transient status; it's always restored as idle.
      };

  factory ChatState.fromJson(Map<String, dynamic> json) {
    final raw = (json['messages'] as List?) ?? const [];
    return ChatState(
      messages: raw
          .map((e) => ChatMessage.fromJson(Map<String, dynamic>.from(e as Map)))
          // Drop any half-streamed messages that were in flight when the
          // app was killed.
          .where((m) => !m.isStreaming)
          .toList(),
      status: ChatStatus.idle,
    );
  }

  @override
  List<Object?> get props => [messages, status, errorMessage];
}
