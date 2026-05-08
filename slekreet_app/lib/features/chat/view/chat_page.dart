import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/theme/app_theme.dart';
import '../bloc/chat_bloc.dart';
import '../widgets/message_bubble.dart';
import '../widgets/message_input.dart';

class ChatPage extends StatelessWidget {
  const ChatPage({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      backgroundColor: AppColors.parchment,
      body: SafeArea(child: _ChatView()),
    );
  }
}

class _ChatView extends StatefulWidget {
  const _ChatView();

  @override
  State<_ChatView> createState() => _ChatViewState();
}

class _ChatViewState extends State<_ChatView> {
  final _scrollController = ScrollController();

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToEnd() {
    if (!_scrollController.hasClients) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollController.hasClients) return;
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOut,
      );
    });
  }

  void _confirmClear(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.parchmentLight,
        title: const Text('Clear conversation?'),
        content: const Text(
          'This will delete every message in this chat. This cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              context.read<ChatBloc>().add(const ChatCleared());
              Navigator.of(ctx).pop();
            },
            child: const Text(
              'Clear',
              style: TextStyle(color: AppColors.manuscriptRed),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<ChatBloc, ChatState>(
      listenWhen: (prev, curr) =>
          prev.messages.length != curr.messages.length ||
          (prev.messages.isNotEmpty &&
              curr.messages.isNotEmpty &&
              prev.messages.last.content != curr.messages.last.content),
      listener: (context, state) => _scrollToEnd(),
      builder: (context, state) {
        return Column(
          children: [
            _Header(
              hasMessages: state.messages.isNotEmpty,
              onClear: () => _confirmClear(context),
            ),
            if (state.errorMessage != null)
              _ErrorBanner(message: state.errorMessage!),
            Expanded(
              child: state.messages.isEmpty
                  ? const _EmptyState()
                  : ListView.builder(
                      controller: _scrollController,
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      itemCount: state.messages.length,
                      itemBuilder: (context, i) =>
                          MessageBubble(message: state.messages[i]),
                    ),
            ),
            MessageInput(
              isBusy: state.isBusy,
              onSend: (text) =>
                  context.read<ChatBloc>().add(ChatMessageSent(text)),
              onCancel: () =>
                  context.read<ChatBloc>().add(const ChatStreamCancelled()),
            ),
          ],
        );
      },
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.hasMessages, required this.onClear});

  final bool hasMessages;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
      decoration: const BoxDecoration(
        color: AppColors.parchment,
        border: Border(
          bottom: BorderSide(color: AppColors.parchmentDark, width: 0.6),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: AppColors.ochre,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppColors.ochreDeep),
            ),
            alignment: Alignment.center,
            child: const Text(
              'ស',
              style: TextStyle(
                color: AppColors.sepiaDark,
                fontWeight: FontWeight.w700,
                fontSize: 18,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'SlekReet',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.4,
                      ),
                ),
                Text(
                  'Sastra Slëk Rëet',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: AppColors.inkMuted,
                        fontStyle: FontStyle.italic,
                      ),
                ),
              ],
            ),
          ),
          if (hasMessages)
            IconButton(
              tooltip: 'Clear conversation',
              icon: const Icon(Icons.delete_outline_rounded),
              onPressed: onClear,
            ),
        ],
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: AppColors.ochre.withValues(alpha: 0.4),
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.ochreDeep),
              ),
              alignment: Alignment.center,
              child: const Text(
                'ស',
                style: TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.w700,
                  color: AppColors.sepiaDark,
                ),
              ),
            ),
            const SizedBox(height: 18),
            Text(
              'Welcome to SlekReet',
              style: theme.textTheme.headlineSmall,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              'Ask anything — your conversation will be inscribed here, '
              'just as knowledge was once preserved on palm leaves.',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: AppColors.inkSecondary,
                height: 1.5,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

class _ErrorBanner extends StatelessWidget {
  const _ErrorBanner({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      color: AppColors.manuscriptRed.withValues(alpha: 0.08),
      child: Row(
        children: [
          const Icon(Icons.error_outline,
              color: AppColors.manuscriptRed, size: 18),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                color: AppColors.manuscriptRed,
                fontSize: 13,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
