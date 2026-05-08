import 'package:equatable/equatable.dart';

enum ChatRole { user, assistant, system }

extension ChatRoleX on ChatRole {
  String get wire => name; // user / assistant / system

  static ChatRole fromWire(String s) {
    switch (s) {
      case 'assistant':
        return ChatRole.assistant;
      case 'system':
        return ChatRole.system;
      case 'user':
      default:
        return ChatRole.user;
    }
  }
}

/// A single chat message.
class ChatMessage extends Equatable {
  const ChatMessage({
    required this.id,
    required this.role,
    required this.content,
    required this.createdAt,
    this.isStreaming = false,
    this.hasError = false,
  });

  final String id;
  final ChatRole role;
  final String content;
  final DateTime createdAt;

  /// True while the assistant is still streaming tokens into [content].
  final bool isStreaming;

  /// True if generation failed for this message.
  final bool hasError;

  ChatMessage copyWith({
    String? id,
    ChatRole? role,
    String? content,
    DateTime? createdAt,
    bool? isStreaming,
    bool? hasError,
  }) {
    return ChatMessage(
      id: id ?? this.id,
      role: role ?? this.role,
      content: content ?? this.content,
      createdAt: createdAt ?? this.createdAt,
      isStreaming: isStreaming ?? this.isStreaming,
      hasError: hasError ?? this.hasError,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'role': role.wire,
        'content': content,
        'createdAt': createdAt.toIso8601String(),
        'isStreaming': isStreaming,
        'hasError': hasError,
      };

  factory ChatMessage.fromJson(Map<String, dynamic> json) {
    return ChatMessage(
      id: json['id'] as String,
      role: ChatRoleX.fromWire(json['role'] as String),
      content: json['content'] as String,
      createdAt: DateTime.parse(json['createdAt'] as String),
      isStreaming: json['isStreaming'] as bool? ?? false,
      hasError: json['hasError'] as bool? ?? false,
    );
  }

  @override
  List<Object?> get props =>
      [id, role, content, createdAt, isStreaming, hasError];
}
