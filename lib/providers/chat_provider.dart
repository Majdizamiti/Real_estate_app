import 'dart:async';
import 'package:flutter/material.dart';
import '../models/chat_model.dart';
import '../models/property_model.dart';
import '../models/user_model.dart';
import '../services/database_service.dart';

class ChatProvider with ChangeNotifier {
  final DatabaseService _db = DatabaseService();

  List<ChatThread> _threads = [];
  final Map<String, List<ChatMessage>> _messagesByChat = {};
  final Map<String, StreamSubscription<List<ChatMessage>>> _subscriptions = {};
  bool _isLoading = false;

  List<ChatThread> get threads => _threads;
  bool get isLoading => _isLoading;

  List<ChatMessage> messagesFor(String chatId) {
    return _messagesByChat[chatId] ?? const [];
  }

  Future<void> loadChats(String uid) async {
    if (uid.isEmpty) return;
    _isLoading = true;
    notifyListeners();

    _threads = await _db.getUserChats(uid);
    _isLoading = false;
    notifyListeners();
  }

  Future<ChatThread> openChat({
    required UserModel currentUser,
    required UserModel otherUser,
    PropertyModel? property,
  }) async {
    final thread = await _db.ensureChatThread(
      currentUser: currentUser,
      otherUser: otherUser,
      property: property,
    );
    await loadChats(currentUser.uid);
    await loadMessages(thread.chatId);
    return thread;
  }

  Future<void> loadMessages(String chatId) async {
    final initial = await _db.getChatMessages(chatId);
    _messagesByChat[chatId] = initial;
    notifyListeners();

    _subscriptions[chatId]?.cancel();
    _subscriptions[chatId] = _db.streamChatMessages(chatId).listen((msgs) {
      if (msgs.isNotEmpty || (_messagesByChat[chatId]?.isEmpty ?? true)) {
        _messagesByChat[chatId] = msgs;
        notifyListeners();
      }
    }, onError: (_) {});
  }

  Future<void> sendMessage({
    required String chatId,
    required UserModel sender,
    required UserModel recipient,
    required String text,
    String type = 'text',
    PropertyModel? property,
  }) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return;

    final sent = await _db.sendChatMessage(
      chatId: chatId,
      sender: sender,
      recipient: recipient,
      text: trimmed,
      type: type,
      property: property,
    );

    final currentList = List<ChatMessage>.from(_messagesByChat[chatId] ?? []);
    if (!currentList.any((m) => m.id == sent.id)) {
      currentList.add(sent);
      currentList.sort((a, b) => a.timestamp.compareTo(b.timestamp));
      _messagesByChat[chatId] = currentList;
    }

    await loadChats(sender.uid);
    notifyListeners();
  }

  @override
  void dispose() {
    for (final sub in _subscriptions.values) {
      sub.cancel();
    }
    _subscriptions.clear();
    super.dispose();
  }
}
