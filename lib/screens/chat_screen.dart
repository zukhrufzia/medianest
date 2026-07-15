import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../state/app_state.dart';
import '../theme/terra_theme.dart';

class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

void _sendMessage(AppState appState) {
  final text = _messageController.text.trim();
  if (text.isEmpty) return;

  _messageController.clear();

  appState.sendUserMessage(text);

  Future.delayed(const Duration(milliseconds: 300), _scrollToBottom);
  Future.delayed(const Duration(milliseconds: 800), _scrollToBottom);
  Future.delayed(const Duration(milliseconds: 1500), _scrollToBottom);
}

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final appState = Provider.of<AppState>(context);
    final chatHistory = appState.chatHistory;
    final user = appState.currentUser;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Row(
          children: [
            // Botanical Bot Avatar
            const CircleAvatar(
              radius: 18,
              backgroundImage: NetworkImage("https://lh3.googleusercontent.com/aida-public/AB6AXuCsiAxvuGRBkAWZQVT6W_EKQIDNNmkWhVNZbL9yOUtJpv4B7V3eGe4ASyqK8sZiiAmlt9PdFd1ttNckxw6QfVVYJlv9TlfQaWbrE5E6Vumk1uzvzkn7lGEfQm4IbnSodySju8iViIgPZJiYLnoiYpucyc_PSuyayWsLceXx8WU-2accoisP3g3ZmRfOWEuWXUryTeRbvanfQEZVci847Ae7AfdD3ZYXS6abnfXvjmOG9T9oDpjWfHGmuKgJGFrfsacMhxu7CCSjMAZC"),
            ),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "NestBot Assistant",
                  style: GoogleFonts.literata(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: TerraTheme.primaryGreen,
                  ),
                ),
                Row(
                  children: [
                    Container(
                      width: 6,
                      height: 6,
                      decoration: const BoxDecoration(
                        color: TerraTheme.primaryGreen,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      "NestBot Online",
                      style: GoogleFonts.nunitoSans(
                        fontSize: 10,
                        color: TerraTheme.onSurfaceVariant,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
      body: Column(
        children: [
          // 1. Messages Stream List
          Expanded(
            child: ListView.builder(
              controller: _scrollController,
              padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 16.0),
              itemCount: chatHistory.length + 1, // Add 1 for the header welcome card
              itemBuilder: (context, index) {
                if (index == 0) {
                  return _buildWelcomeCard(context);
                }
                
                final msg = chatHistory[index - 1];
                return _buildMessageBubble(context, user, msg);
              },
            ),
          ),

          // 2. Interactive Suggested prompt chips
          _buildSuggestedPrompts(appState),

          // 3. Sticky Input Bar Panel
          _buildInputPanel(context, appState),
        ],
      ),
    );
  }

  Widget _buildWelcomeCard(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 24.0, top: 12.0),
      child: Center(
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: TerraTheme.secondaryContainer.withOpacity(0.5),
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Icon(
                Icons.eco,
                color: TerraTheme.primaryGreen,
                size: 32,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              "Hello, I'm NestBot",
              style: GoogleFonts.literata(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: TerraTheme.onSurfaceDark,
              ),
            ),
            const SizedBox(height: 6),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 32.0),
              child: Text(
                "Your helpful companion for naturally organizing and processing your digital media.",
                style: GoogleFonts.nunitoSans(
                  fontSize: 13,
                  color: TerraTheme.onSurfaceVariant,
                  height: 1.5,
                ),
                textAlign: TextAlign.center,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMessageBubble(BuildContext context, UserProfile user, ChatMessage msg) {
    final isBot = msg.isBot;
    return Padding(
      padding: const EdgeInsets.only(bottom: 16.0),
      child: Row(
        mainAxisAlignment: isBot ? MainAxisAlignment.start : MainAxisAlignment.end,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Bot Avatar (Left side)
          if (isBot) ...[
            const CircleAvatar(
              radius: 16,
              backgroundImage: NetworkImage("https://lh3.googleusercontent.com/aida-public/AB6AXuCsiAxvuGRBkAWZQVT6W_EKQIDNNmkWhVNZbL9yOUtJpv4B7V3eGe4ASyqK8sZiiAmlt9PdFd1ttNckxw6QfVVYJlv9TlfQaWbrE5E6Vumk1uzvzkn7lGEfQm4IbnSodySju8iViIgPZJiYLnoiYpucyc_PSuyayWsLceXx8WU-2accoisP3g3ZmRfOWEuWXUryTeRbvanfQEZVci847Ae7AfdD3ZYXS6abnfXvjmOG9T9oDpjWfHGmuKgJGFrfsacMhxu7CCSjMAZC"),
            ),
            const SizedBox(width: 10),
          ],

          // Bubble Content Block
          Flexible(
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: isBot ? TerraTheme.surfaceVariantCream.withOpacity(0.8) : TerraTheme.primaryGreen,
                borderRadius: BorderRadius.only(
                  topLeft: const Radius.circular(16),
                  topRight: const Radius.circular(16),
                  bottomLeft: isBot ? const Radius.circular(4) : const Radius.circular(16),
                  bottomRight: isBot ? const Radius.circular(16) : const Radius.circular(4),
                ),
                border: isBot ? Border.all(color: TerraTheme.outlineVariant) : null,
                boxShadow: TerraTheme.softShadows,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Text message
                  Text(
                    msg.text,
                    style: GoogleFonts.nunitoSans(
                      color: isBot ? TerraTheme.onSurfaceDark : Colors.white,
                      fontSize: 15,
                      height: 1.5,
                    ),
                  ),

                  // Simulated dynamic intermediate loading state
                  if (msg.isProcessing) ...[
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        const SizedBox(
                          width: 14,
                          height: 14,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            valueColor: AlwaysStoppedAnimation<Color>(TerraTheme.primaryGreen),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Text(
                          "Processing request...",
                          style: GoogleFonts.nunitoSans(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: TerraTheme.primaryGreen,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        value: msg.progress,
                        backgroundColor: TerraTheme.outlineVariant,
                        valueColor: const AlwaysStoppedAnimation<Color>(TerraTheme.primaryGreen),
                        minHeight: 4,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),

          // User Avatar (Right side)
          if (!isBot) ...[
            const SizedBox(width: 10),
            CircleAvatar(
              radius: 16,
              backgroundColor: TerraTheme.primaryGreen,
              child: Text(
                user.name.isNotEmpty ? user.name[0].toUpperCase() : 'U',
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildSuggestedPrompts(AppState appState) {
    return Container(
      height: 48,
      padding: const EdgeInsets.only(bottom: 8.0),
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        children: [
          _buildPromptChip(appState, Icons.picture_as_pdf, "How do I convert to PDF?"),
          const SizedBox(width: 8),
          _buildPromptChip(appState, Icons.document_scanner, "Extract text from photo"),
          const SizedBox(width: 8),
          _buildPromptChip(appState, Icons.auto_fix_high, "Enhance my images"),
        ],
      ),
    );
  }

  Widget _buildPromptChip(AppState appState, IconData icon, String prompt) {
    return ActionChip(
      onPressed: () {
        _messageController.text = prompt;
        _sendMessage(appState);
      },
      avatar: Icon(icon, color: TerraTheme.onSurfaceVariant, size: 16),
      label: Text(
        prompt,
        style: GoogleFonts.nunitoSans(
          fontSize: 12,
          fontWeight: FontWeight.bold,
          color: TerraTheme.onSurfaceVariant,
        ),
      ),
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: TerraTheme.outlineVariant),
      ),
    );
  }

  Widget _buildInputPanel(BuildContext context, AppState appState) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(
          top: BorderSide(color: TerraTheme.outlineVariant.withOpacity(0.5)),
        ),
      ),
      child: SafeArea(
        child: Row(
          children: [
            // Attachment Icon
            IconButton(
              icon: const Icon(Icons.add_circle_outline, color: TerraTheme.onSurfaceVariant),
              onPressed: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text("Mock attachment selector triggered!")),
                );
              },
            ),
            const SizedBox(width: 4),

            // Text Input field
            Expanded(
              child: TextField(
                controller: _messageController,
                maxLines: null,
                keyboardType: TextInputType.multiline,
                onSubmitted: (_) => _sendMessage(appState),
                decoration: const InputDecoration(
                  hintText: "Message NestBot...",
                  filled: true,
                  fillColor: TerraTheme.backgroundCream,
                  contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                ),
              ),
            ),
            const SizedBox(width: 8),

            // Send Button
            Material(
              color: TerraTheme.primaryGreen,
              borderRadius: BorderRadius.circular(12),
              child: InkWell(
                onTap: () => _sendMessage(appState),
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  width: 48,
                  height: 48,
                  alignment: Alignment.center,
                  child: const Icon(Icons.send, color: Colors.white, size: 20),
                ),
              ),
            ).animate(target: _messageController.text.trim().isNotEmpty ? 1.0 : 0.0)
             .scale(duration: 200.ms, begin: const Offset(0.9, 0.9), end: const Offset(1.0, 1.0)),
          ],
        ),
      ),
    );
  }
}
