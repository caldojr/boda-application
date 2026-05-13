import 'package:boda/services/ai_service.dart';
import 'package:boda/ui/modern_app_ui.dart';
import 'package:flutter/material.dart';

class AiAssistantScreen extends StatefulWidget {
  const AiAssistantScreen({super.key});

  @override
  State<AiAssistantScreen> createState() => _AiAssistantScreenState();
}

class _AiAssistantScreenState extends State<AiAssistantScreen> {
  final AiService _aiService = AiService();
  static const String _assistantRole = 'model';

  AiWorkspaceContext? _workspace;
  bool _loadingContext = true;
  bool _sending = false;
  String? _error;

  final List<AiChatMessage> _messages = [];
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _loadContext();
  }

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _loadContext() async {
    setState(() {
      _loadingContext = true;
      _error = null;
    });

    try {
      final workspace = await _aiService.loadWorkspaceContext();
      if (!mounted) {
        return;
      }
      setState(() {
        _workspace = workspace;
        if (_messages.isEmpty) {
          _messages.add(
            AiChatMessage(
              role: _assistantRole,
              text:
                  'Habari ${workspace.displayName}. Mimi ni Boda AI Copilot, niko hapa kukusaidia na maswali ya biashara, mikopo, marejesho, au jambo lolote unalotaka kuuliza.',
            ),
          );
        }
      });
      _scheduleScrollToBottom();
    } catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _error = _friendlyErrorMessage(error);
      });
    } finally {
      if (mounted) {
        setState(() {
          _loadingContext = false;
        });
      }
    }
  }

  Future<void> _sendPrompt(String prompt) async {
    final workspace = _workspace;
    if (workspace == null || prompt.isEmpty || _sending) {
      return;
    }

    setState(() {
      _sending = true;
      _error = null;
      _messages.add(AiChatMessage(role: 'user', text: prompt));
    });
    _scheduleScrollToBottom();

    try {
      final reply = await _aiService.generateAssistantReply(
        workspace: workspace,
        history: List<AiChatMessage>.from(_messages),
      );
      if (!mounted) return;
      setState(() {
        _messages.add(AiChatMessage(role: _assistantRole, text: reply));
      });
      _scheduleScrollToBottom();
    } catch (error) {
      if (!mounted) return;
      final message = _friendlyErrorMessage(error);
      setState(() {
        _error = message;
        _messages.add(AiChatMessage(role: _assistantRole, text: message));
      });
      _scheduleScrollToBottom();
    } finally {
      if (mounted) {
        setState(() {
          _sending = false;
        });
      }
    }
  }

  Future<void> _sendMessage() async {
    final text = _messageController.text.trim();
    if (text.isEmpty) return;
    _messageController.clear();
    await _sendPrompt(text);
  }

  void _scheduleScrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollController.hasClients) {
        return;
      }
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return ModernScaffold(
      title: 'AI Copilot',
      body: ModernPageContainer(
        maxWidth: 1120,
        child: _loadingContext
            ? const Center(child: CircularProgressIndicator())
            : _workspace == null
                ? GlassPanel(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _error ??
                              'Could not load the AI workspace right now.',
                          style: const TextStyle(color: kAppSoftText),
                        ),
                        const SizedBox(height: 16),
                        FilledButton.icon(
                          onPressed: _loadContext,
                          icon: const Icon(Icons.refresh_rounded),
                          label: const Text('Try Again'),
                        ),
                      ],
                    ),
                  )
                : Column(
                    children: [
                      AnimatedEntrance(
                        delay: const Duration(milliseconds: 80),
                        child: ModernSectionCard(
                          title: 'Maswali ya Haraka',
                          subtitle: 'Bonyeza swali lililopendekezwa ili liingie moja kwa moja kwenye mazungumzo.',
                          child: Wrap(
                            spacing: 12,
                            runSpacing: 12,
                            children: _workspace!.suggestedPrompts
                                .map(
                                  (prompt) => ActionChip(
                                    label: Text(prompt),
                                    onPressed: _sending
                                        ? null
                                        : () => _sendPrompt(prompt),
                                  ),
                                )
                                .toList(),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      SizedBox(
                        height: MediaQuery.of(context).size.height * 0.6,
                        child: Card(
                          child: Column(
                            children: [
                              Padding(
                                padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    CircleAvatar(
                                      backgroundColor: Theme.of(context).colorScheme.primaryContainer,
                                      child: Icon(
                                        Icons.auto_awesome_rounded,
                                        color: Theme.of(context).colorScheme.primary,
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            'Chat with Boda AI',
                                            style: Theme.of(context).textTheme.titleMedium,
                                          ),
                                          const SizedBox(height: 4),
                                          Text(
                                            _workspace!.summary,
                                            style: const TextStyle(
                                              color: kAppSoftText,
                                              height: 1.4,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Expanded(
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                  child: _messages.isEmpty
                                      ? const Center(
                                          child: Text(
                                            'Anza mazungumzo kwa kuandika swali au kubonyeza moja ya mapendekezo hapo juu.',
                                            style: TextStyle(color: kAppSoftText),
                                            textAlign: TextAlign.center,
                                          ),
                                        )
                                      : ListView.builder(
                                          controller: _scrollController,
                                          itemCount: _messages.length,
                                          itemBuilder: (context, index) {
                                            final msg = _messages[index];
                                            final isUser = msg.role == 'user';
                                            return Container(
                                              margin: const EdgeInsets.symmetric(vertical: 6),
                                              child: Row(
                                                mainAxisAlignment: isUser ? MainAxisAlignment.end : MainAxisAlignment.start,
                                                crossAxisAlignment: CrossAxisAlignment.start,
                                                children: [
                                                  if (!isUser) ...[
                                                    Padding(
                                                      padding: const EdgeInsets.only(right: 8, top: 2),
                                                      child: CircleAvatar(
                                                        radius: 14,
                                                        backgroundColor: Theme.of(context).colorScheme.primaryContainer,
                                                        child: Icon(
                                                          Icons.smart_toy_rounded,
                                                          size: 16,
                                                          color: Theme.of(context).colorScheme.primary,
                                                        ),
                                                      ),
                                                    ),
                                                  ],
                                                  Flexible(
                                                    child: Container(
                                                      padding: const EdgeInsets.all(12),
                                                      decoration: BoxDecoration(
                                                        color: isUser
                                                            ? Theme.of(context).colorScheme.primary
                                                            : Colors.grey.shade200,
                                                        borderRadius: BorderRadius.circular(16),
                                                      ),
                                                      child: Text(
                                                        msg.text,
                                                        style: TextStyle(
                                                          color: isUser ? Colors.white : Colors.black87,
                                                          height: 1.45,
                                                        ),
                                                      ),
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            );
                                          },
                                        ),
                                ),
                              ),
                              if (_sending) const LinearProgressIndicator(),
                              if (_error != null)
                                Padding(
                                  padding: const EdgeInsets.fromLTRB(12, 10, 12, 0),
                                  child: Align(
                                    alignment: Alignment.centerLeft,
                                    child: Text(
                                      _error!,
                                      style: TextStyle(
                                        color: Theme.of(context).colorScheme.error,
                                      ),
                                    ),
                                  ),
                                ),
                              Padding(
                                padding: const EdgeInsets.all(8.0),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: TextField(
                                        controller: _messageController,
                                        minLines: 1,
                                        maxLines: 6,
                                        textInputAction: TextInputAction.send,
                                        decoration: const InputDecoration(
                                          hintText: 'Andika ujumbe wako hapa...',
                                          border: OutlineInputBorder(),
                                        ),
                                        onSubmitted: (_) => _sendMessage(),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    ElevatedButton(
                                      onPressed: _sending ? null : _sendMessage,
                                      child: const Icon(Icons.send_rounded),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
      ),
    );
  }
}

String _friendlyErrorMessage(Object error) {
  if (error is AiAssistantException) {
    return error.userMessage;
  }
  return 'The AI request could not be completed right now. Please try again shortly.';
}
