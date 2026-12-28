import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vmp_retention_demo/core/services/preferences_service.dart';
import 'package:vmp_retention_demo/features/chat/models/chat_thread.dart';
import 'package:vmp_retention_demo/features/chat/providers/chat_provider.dart';
import 'package:vmp_retention_demo/features/meet/providers/meet_provider.dart';

void main() {
  group('ChatProvider unified threads & JIT notification flow', () {
    test('seeds VMP Support thread using unified model', () {
      final chat = ChatProvider();
      final support = chat.threadById(ChatProvider.supportThreadId);

      expect(support, isNotNull);
      expect(support!.type, ThreadType.support);
      expect(support.isVerified, isTrue);
      expect(support.messages, isNotEmpty);
      expect(chat.shouldShowJitPrompt, isFalse);

      chat.dispose();
    });

    test('sending first match message enables Just-in-Time alert prompt', () async {
      final chat = ChatProvider();
      final meet = MeetProvider();
      final nadia = meet.findById('nadia')!;

      final threadId = chat.openOrCreateThreadForProfile(
        nadia,
        {'coffee', 'travel'},
      );
      expect(chat.shouldShowJitPrompt, isFalse);

      await chat.sendMessage(threadId: threadId, text: 'Best coffee in Uttara?');
      expect(chat.hasSentFirstMatchMessage, isTrue);
      expect(chat.shouldShowJitPrompt, isTrue);
      expect(chat.isTyping(threadId), isTrue);

      await chat.dismissJustInTimeAlerts();
      expect(chat.promptState, NotificationPromptState.dismissed);
      expect(chat.shouldShowJitPrompt, isFalse);

      chat.dispose();
    });

    test('reset cancels timers and restores clean initial state', () async {
      final chat = ChatProvider();
      final meet = MeetProvider();
      final farhan = meet.findById('farhan')!;

      final threadId = chat.openOrCreateThreadForProfile(farhan, {'tech'});
      await chat.sendMessage(threadId: threadId, text: 'Flutter fan too!');
      expect(chat.allThreads.length, 2);

      await chat.reset();
      expect(chat.allThreads.length, 1);
      expect(chat.threadById(ChatProvider.supportThreadId), isNotNull);
      expect(chat.hasSentFirstMatchMessage, isFalse);
      expect(chat.promptState, NotificationPromptState.notAsked);

      chat.dispose();
    });

    test('unmessaged match appears in newMatchThreads and promotes on send', () async {
      final chat = ChatProvider();
      final meet = MeetProvider();
      final tasfia = meet.findById('tasfia')!;

      final threadId = chat.openOrCreateThreadForProfile(tasfia, {'tech'});
      expect(chat.newMatchThreads.map((t) => t.id), contains(threadId));
      expect(chat.conversationThreads(0).map((t) => t.id), isNot(contains(threadId)));

      await chat.sendMessage(threadId: threadId, text: 'Best Banani coffee spot?');
      expect(chat.newMatchThreads.map((t) => t.id), isNot(contains(threadId)));
      expect(chat.conversationThreads(0).map((t) => t.id), contains(threadId));

      chat.dispose();
    });

    test('removeUnmessagedMatchThread removes only empty match threads', () async {
      final chat = ChatProvider();
      final meet = MeetProvider();
      final nadia = meet.findById('nadia')!;
      final tasfia = meet.findById('tasfia')!;

      final emptyId = chat.openOrCreateThreadForProfile(tasfia, {'coffee'});
      final messagedId = chat.openOrCreateThreadForProfile(nadia, {'travel'});
      await chat.sendMessage(threadId: messagedId, text: 'Hey Nadia!');

      chat.removeUnmessagedMatchThread(emptyId);
      expect(chat.threadById(emptyId), isNull);

      chat.removeUnmessagedMatchThread(messagedId);
      expect(chat.threadById(messagedId), isNotNull);

      chat.removeUnmessagedMatchThread(ChatProvider.supportThreadId);
      expect(chat.threadById(ChatProvider.supportThreadId), isNotNull);

      chat.dispose();
    });

    test('shouldShowJitPromptFor gates strictly per messaged match thread', () async {
      final chat = ChatProvider();
      final meet = MeetProvider();
      final nadia = meet.findById('nadia')!;
      final tasfia = meet.findById('tasfia')!;

      final nadiaId = chat.openOrCreateThreadForProfile(nadia, {'coffee'});
      final tasfiaId = chat.openOrCreateThreadForProfile(tasfia, {'tech'});

      expect(chat.shouldShowJitPromptFor(nadiaId), isFalse);
      expect(chat.shouldShowJitPromptFor(tasfiaId), isFalse);
      expect(chat.shouldShowJitPromptFor(ChatProvider.supportThreadId), isFalse);

      await chat.sendMessage(threadId: nadiaId, text: 'Best coffee in Uttara?');
      expect(chat.shouldShowJitPromptFor(nadiaId), isTrue);
      // Unmessaged match must NOT show the reply-alert card prematurely.
      expect(chat.shouldShowJitPromptFor(tasfiaId), isFalse);
      expect(chat.shouldShowJitPromptFor(ChatProvider.supportThreadId), isFalse);

      chat.dispose();
    });

    test('generates distinct multi-turn contextual replies without repeating', () async {
      final chat = ChatProvider();
      final meet = MeetProvider();
      final nadia = meet.findById('nadia')!;
      final threadId = chat.openOrCreateThreadForProfile(nadia, {'coffee', 'travel'});

      await chat.sendMessage(threadId: threadId, text: 'Any good coffee cafe?');
      await Future<void>.delayed(const Duration(milliseconds: 1550));
      await chat.sendMessage(threadId: threadId, text: 'Also love road trip travel plans');
      await Future<void>.delayed(const Duration(milliseconds: 1550));
      await chat.sendMessage(threadId: threadId, text: 'What music song is on repeat?');
      await Future<void>.delayed(const Duration(milliseconds: 1550));

      final incoming = chat
          .threadById(threadId)!
          .messages
          .where((m) => !m.isFromMe)
          .map((m) => m.text)
          .toList();
      expect(incoming.length, 3);
      expect(incoming.toSet().length, 3);

      chat.dispose();
    });

    test('persists chat threads and messages across restarts and clears on reset', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await PreferencesService.create();

      final first = ChatProvider(preferences: prefs);
      final meet = MeetProvider();
      final tasfia = meet.findById('tasfia')!;
      final threadId = first.openOrCreateThreadForProfile(tasfia, {'tech'});
      await first.sendMessage(threadId: threadId, text: 'Hi Tasfia, building anything cool?');
      await Future<void>.delayed(Duration.zero);

      final restored = ChatProvider(preferences: prefs);
      final restoredThread = restored.threadById(threadId);
      expect(restoredThread, isNotNull);
      expect(restoredThread!.messages.length, 1);
      expect(restoredThread.messages.first.text, 'Hi Tasfia, building anything cool?');
      expect(restoredThread.profile?.id, 'tasfia');
      expect(restored.shouldShowJitPromptFor(threadId), isTrue);

      await restored.reset();
      final afterReset = ChatProvider(preferences: prefs);
      expect(afterReset.threadById(threadId), isNull);
      expect(afterReset.allThreads.length, 1);
      expect(afterReset.threadById(ChatProvider.supportThreadId), isNotNull);

      first.dispose();
      restored.dispose();
      afterReset.dispose();
    });
  });
}
