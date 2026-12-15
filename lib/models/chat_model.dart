class ChatMessage {
  final String id;
  final String senderId;
  final String text;
  final int timestamp;
  final String type; // 'text', 'schedule', 'call'
  final String? propertyTitle;

  ChatMessage({
    required this.id,
    required this.senderId,
    required this.text,
    required this.timestamp,
    this.type = 'text',
    this.propertyTitle,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'senderId': senderId,
      'text': text,
      'timestamp': timestamp,
      'type': type,
      'propertyTitle': propertyTitle,
    };
  }

  factory ChatMessage.fromMap(Map<String, dynamic> map, String docId) {
    return ChatMessage(
      id: docId,
      senderId: map['senderId'] ?? '',
      text: map['text'] ?? '',
      timestamp: (map['timestamp'] as num?)?.toInt() ??
          DateTime.now().millisecondsSinceEpoch,
      type: map['type'] ?? 'text',
      propertyTitle: map['propertyTitle'],
    );
  }
}

class ChatThread {
  final String chatId;
  final String otherUserId;
  final String otherUserName;
  final String otherUserEmail;
  final String? otherUserPhotoUrl;
  final String otherUserRole;
  final String lastMessage;
  final int lastTimestamp;
  final String? propertyId;
  final String? propertyTitle;
  final bool isOnline;

  ChatThread({
    required this.chatId,
    required this.otherUserId,
    required this.otherUserName,
    required this.otherUserEmail,
    this.otherUserPhotoUrl,
    this.otherUserRole = 'property_owner',
    required this.lastMessage,
    required this.lastTimestamp,
    this.propertyId,
    this.propertyTitle,
    this.isOnline = true,
  });

  Map<String, dynamic> toMap() {
    return {
      'chatId': chatId,
      'otherUserId': otherUserId,
      'otherUserName': otherUserName,
      'otherUserEmail': otherUserEmail,
      'otherUserPhotoUrl': otherUserPhotoUrl,
      'otherUserRole': otherUserRole,
      'lastMessage': lastMessage,
      'lastTimestamp': lastTimestamp,
      'propertyId': propertyId,
      'propertyTitle': propertyTitle,
      'isOnline': isOnline,
    };
  }

  factory ChatThread.fromMap(Map<String, dynamic> map, String key) {
    return ChatThread(
      chatId: map['chatId'] ?? key,
      otherUserId: map['otherUserId'] ?? '',
      otherUserName: map['otherUserName'] ?? 'Property Owner',
      otherUserEmail: map['otherUserEmail'] ?? '',
      otherUserPhotoUrl: map['otherUserPhotoUrl'],
      otherUserRole: map['otherUserRole'] ?? 'property_owner',
      lastMessage: map['lastMessage'] ?? '',
      lastTimestamp: (map['lastTimestamp'] as num?)?.toInt() ?? 0,
      propertyId: map['propertyId'],
      propertyTitle: map['propertyTitle'],
      isOnline: map['isOnline'] ?? true,
    );
  }

  ChatThread copyWith({
    String? lastMessage,
    int? lastTimestamp,
    String? propertyId,
    String? propertyTitle,
  }) {
    return ChatThread(
      chatId: chatId,
      otherUserId: otherUserId,
      otherUserName: otherUserName,
      otherUserEmail: otherUserEmail,
      otherUserPhotoUrl: otherUserPhotoUrl,
      otherUserRole: otherUserRole,
      lastMessage: lastMessage ?? this.lastMessage,
      lastTimestamp: lastTimestamp ?? this.lastTimestamp,
      propertyId: propertyId ?? this.propertyId,
      propertyTitle: propertyTitle ?? this.propertyTitle,
      isOnline: isOnline,
    );
  }
}
