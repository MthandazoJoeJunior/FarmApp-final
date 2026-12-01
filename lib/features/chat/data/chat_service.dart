import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/device_auth.dart';
import '../domain/chat_models.dart';

/// Easy Farm backend endpoints (Prompt 8; mocked until then). See docs/CHAT.md.
const chatPath = '/v1/chat';
const chatFeedbackPath = '/v1/chat/feedback';

class ChatRequest {
  const ChatRequest({required this.messages, required this.context});

  /// The last 10 turns at most (see [messagesForServer]).
  final List<Map<String, String>> messages;

  /// Region, district, water source, plantings, weather, latest scan, language.
  final Map<String, Object?> context;

  Map<String, dynamic> toJson() => {'messages': messages, 'context': context};
}

/// No connection: the chat falls back to the offline search.
class ChatOffline implements Exception {
  const ChatOffline([this.cause]);
  final Object? cause;
}

class ChatFailed implements Exception {
  const ChatFailed([this.cause]);
  final Object? cause;
}

abstract class ChatService {
  /// Reply tokens as they arrive, then one [FinalEvent].
  Stream<ChatEvent> send(ChatRequest request);
  Future<void> rate({required String messageId, required int rating, required String text});
}

bool _offline(Object e) =>
    e is SocketException ||
    (e is DioException &&
        (e.error is SocketException ||
            const {
              DioExceptionType.connectionError,
              DioExceptionType.connectionTimeout,
              DioExceptionType.sendTimeout,
              DioExceptionType.receiveTimeout,
            }.contains(e.type)));

/// A streamed request's error body arrives as bytes: read the server's message.
Future<ApiError?> _apiError(Object e) async {
  if (e is! DioException) return null;
  final data = e.response?.data;
  if (data is ResponseBody) {
    try {
      final text = await utf8.decodeStream(data.stream.cast<List<int>>());
      final err = (jsonDecode(text) as Map)['error'] as Map;
      return ApiError(status: e.response!.statusCode ?? 0, code: '${err['code']}', message: '${err['message']}');
    } catch (_) {
      return null;
    }
  }
  return ApiError.from(e);
}

class ApiChatService implements ChatService {
  ApiChatService(this.api);

  final ApiClient api;

  @override
  Stream<ChatEvent> send(ChatRequest request) async* {
    final Response<ResponseBody> res;
    try {
      res = await api.postStream(chatPath, data: request.toJson());
    } catch (e) {
      if (_offline(e)) throw ChatOffline(e);
      throw ChatFailed(await _apiError(e) ?? e);
    }
    final body = res.data;
    if (body == null) throw const ChatFailed('Empty response');
    var gotFinal = false;
    try {
      await for (final e in parseSse(body.stream.cast<List<int>>().transform(utf8.decoder))) {
        final data = e.data.isEmpty ? const <String, dynamic>{} : jsonDecode(e.data) as Map<String, dynamic>;
        switch (e.event) {
          case 'token':
            yield TokenEvent(data['text'] as String? ?? '');
          case 'final':
            gotFinal = true;
            yield FinalEvent.fromJson(data);
          case 'error':
            throw ChatFailed(data['message']);
        }
      }
    } on ChatFailed {
      rethrow;
    } catch (e) {
      throw _offline(e) ? ChatOffline(e) : ChatFailed(e);
    }
    if (!gotFinal) yield const FinalEvent();
  }

  @override
  Future<void> rate({required String messageId, required int rating, required String text}) async {
    // Only the id and rating: the message text stays on the phone.
    await api.post<Object?>(chatFeedbackPath, data: {'message_id': messageId, 'rating': rating});
  }
}
