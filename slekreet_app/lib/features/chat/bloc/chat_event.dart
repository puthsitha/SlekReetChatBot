part of 'chat_bloc.dart';

sealed class ChatEvent extends Equatable {
  const ChatEvent();

  @override
  List<Object?> get props => [];
}

/// User typed a message and pressed send.
class ChatMessageSent extends ChatEvent {
  const ChatMessageSent(this.content);
  final String content;

  @override
  List<Object?> get props => [content];
}

/// A token arrived from the backend for the in-flight assistant message.
class _ChatTokenReceived extends ChatEvent {
  const _ChatTokenReceived(this.delta);
  final String delta;

  @override
  List<Object?> get props => [delta];
}

/// The current streaming completion finished cleanly.
class _ChatStreamCompleted extends ChatEvent {
  const _ChatStreamCompleted();
}

/// The current streaming completion errored.
class _ChatStreamFailed extends ChatEvent {
  const _ChatStreamFailed(this.error);
  final String error;

  @override
  List<Object?> get props => [error];
}

/// User cleared the conversation.
class ChatCleared extends ChatEvent {
  const ChatCleared();
}

/// User cancelled the in-flight response.
class ChatStreamCancelled extends ChatEvent {
  const ChatStreamCancelled();
}
