import 'dart:convert';
import 'dart:typed_data';

import 'package:auravibes_app/domain/entities/conversation_entity.dart';
import 'package:auravibes_app/domain/entities/message_tool_call_entity.dart';
import 'package:auravibes_app/features/chats/agent_adapters/agent_transcript_context_codec.dart';
import 'package:auravibes_app/features/chats/models/conversation_archive.dart';
import 'package:auravibes_engine/auravibes_engine.dart';
import 'package:collection/collection.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('ConversationArchiveCodec', () {
    test(
      'streamed archives match the buffered JSON for singles and bundles',
      () {
        final archive = ConversationArchive(
          title: 'Quotes " and emoji 🌍',
          createdAt: DateTime.utc(2026),
          updatedAt: DateTime.utc(2026),
          messages: [
            ConversationArchiveMessage(
              content: 'Line\nwith Unicode: café',
              messageType: .text,
              isUser: true,
              status: .sent,
              createdAt: DateTime.utc(2026),
              metadata: const ConversationArchiveMetadata(),
              attachments: const [],
            ),
          ],
        );
        expect(
          utf8.decode(
            ConversationArchiveCodec.encodeChunks(archive)
                .expand((e) => e)
                .toList(),
          ),
          ConversationArchiveCodec.encode(archive),
        );
        expect(
          utf8.decode(
            ConversationArchiveCodec.encodeManyChunks([archive, archive])
                .expand((e) => e)
                .toList(),
          ),
          ConversationArchiveCodec.encodeMany([archive, archive]),
        );
      },
    );

    test('streaming rejects oversized archives before returning chunks', () {
      final message = ConversationArchiveMessage(
        content: 'a' * 950000,
        messageType: .text,
        isUser: true,
        status: .sent,
        createdAt: DateTime.utc(2026),
        metadata: const ConversationArchiveMetadata(),
        attachments: const [],
      );
      final archive = ConversationArchive(
        title: 'Large',
        createdAt: DateTime.utc(2026),
        updatedAt: DateTime.utc(2026),
        messages: List.filled(9, message),
      );
      expect(
        () => ConversationArchiveCodec.encodeChunks(archive),
        throwsA(isA<MalformedConversationArchiveException>()),
      );
    });

    test(
      'streaming accepts the exact byte limit and rejects one byte more',
      () {
        final time = DateTime.utc(2026);
        final message = ConversationArchiveMessage(
          content: 'a' * 930000,
          messageType: .text,
          isUser: true,
          status: .sent,
          createdAt: time,
          metadata: const ConversationArchiveMetadata(),
          attachments: const [],
        );
        final base = ConversationArchive(
          title: 'Boundary',
          createdAt: time,
          updatedAt: time,
          messages: List.filled(9, message),
        );
        final baseLength = utf8
            .encode(ConversationArchiveCodec.encode(base))
            .length;
        final padding = ConversationArchiveCodec.maxArchiveBytes - baseLength;
        expect(padding, greaterThan(0));
        final messages = List<ConversationArchiveMessage>.of(base.messages);
        messages[messages.length - 1] = message.copyWith(
          content: '${message.content}${'b' * padding}',
        );
        final exact = base.copyWith(messages: messages);
        expect(
          ConversationArchiveCodec.encodeChunks(exact)
              .fold<int>(0, (sum, chunk) => sum + chunk.length),
          ConversationArchiveCodec.maxArchiveBytes,
        );
        messages[messages.length - 1] = message.copyWith(
          content: '${message.content}${'b' * (padding + 1)}',
        );
        expect(
          () => ConversationArchiveCodec.encodeChunks(
            base.copyWith(messages: messages),
          ),
          throwsA(isA<MalformedConversationArchiveException>()),
        );
      },
    );

    test(
      'streaming bounds chunks for attachments and split surrogate pairs',
      () {
        final archive = ConversationArchive(
          title: 'a' * 8191 + '🌍',
          createdAt: DateTime.utc(2026),
          updatedAt: DateTime.utc(2026),
          messages: [
            ConversationArchiveMessage(
              content: 'Document',
              messageType: .text,
              isUser: true,
              status: .sent,
              createdAt: DateTime.utc(2026),
              metadata: const ConversationArchiveMetadata(),
              attachments: [
                ConversationArchiveAttachment(
                  fileName: 'file.pdf',
                  displayName: 'file.pdf',
                  mimeType: 'application/pdf',
                  modality: .file,
                  bytes: Uint8List(1024 * 1024),
                ),
              ],
            ),
          ],
        );
        final chunks = ConversationArchiveCodec.encodeChunks(archive).toList();
        expect(chunks.length, greaterThan(1));
        expect(chunks.every((chunk) => chunk.length <= 64 * 1024), isTrue);
        expect(
          utf8.decode(chunks.expand((chunk) => chunk).toList()),
          ConversationArchiveCodec.encode(archive),
        );
      },
    );
    test('mode round-trips and reads legacy or unknown values safely', () {
      final archive = ConversationArchive(
        title: 'Mode',
        createdAt: .utc(2026),
        updatedAt: .utc(2026),
        messages: const [],
        toolAccessMode: .allowAll,
      );
      final encoded = ConversationArchiveCodec.encode(archive);
      final json = jsonDecode(encoded) as Map<String, dynamic>;
      final conversation = json['conversation'] as Map<String, dynamic>;
      expect(conversation['toolAccessMode'], 'allow_all');
      expect(conversation.containsKey('autoApproveTools'), isFalse);
      expect(
        ConversationArchiveCodec.decode(encoded).toolAccessMode,
        ConversationToolAccessMode.allowAll,
      );
      conversation['toolAccessMode'] = 'default';
      expect(
        ConversationArchiveCodec.decode(jsonEncode(json)).toolAccessMode,
        ConversationToolAccessMode.defaultMode,
      );
      for (final invalid in [null, true, 1]) {
        conversation['toolAccessMode'] = invalid;
        expect(
          () => ConversationArchiveCodec.decode(jsonEncode(json)),
          throwsA(isA<MalformedConversationArchiveException>()),
        );
      }
      conversation['toolAccessMode'] = 'future_mode';
      conversation['autoApproveTools'] = true;
      expect(
        ConversationArchiveCodec.decode(jsonEncode(json)).toolAccessMode,
        ConversationToolAccessMode.defaultMode,
      );
      final _ = conversation.remove('toolAccessMode');
      for (final legacy in [true, false, null]) {
        final _ = conversation.remove('autoApproveTools');
        if (legacy != null) conversation['autoApproveTools'] = legacy;
        expect(
          ConversationArchiveCodec.decode(jsonEncode(json)).toolAccessMode,
          legacy == true
              ? ConversationToolAccessMode.allowAll
              : ConversationToolAccessMode.defaultMode,
        );
      }
      for (final invalid in [null, 'true', 1]) {
        conversation['autoApproveTools'] = invalid;
        expect(
          () => ConversationArchiveCodec.decode(jsonEncode(json)),
          throwsA(isA<MalformedConversationArchiveException>()),
        );
      }
    });

    test(
      'round-trips safe transcript fields without exporting private data',
      () async {
        final createdAt = DateTime.utc(2025, 1, 2);
        final conversation = ConversationEntity(
          id: 'conversation-private-id',
          title: 'Archive test',
          workspaceId: 'workspace-private-id',
          isPinned: false,
          createdAt: createdAt,
          updatedAt: createdAt,
          modelId: 'model-private-id',
          agentId: 'agent-private-id',
        );
        final messages = [
          MessageEntity(
            id: 'message-private-id',
            conversationId: conversation.id,
            content: 'User message',
            messageType: .text,
            isUser: true,
            status: .sent,
            createdAt: createdAt,
            updatedAt: createdAt,
          ),
          MessageEntity(
            id: 'summary-private-id',
            conversationId: conversation.id,
            content: 'Assistant summary',
            messageType: .text,
            isUser: false,
            status: .sent,
            createdAt: createdAt,
            updatedAt: createdAt,
            metadata: .new(
              toolCalls: const [
                MessageToolCallEntity(
                  id: 'tool-call-private-id',
                  name: 'mcp__private-server-id__search_docs',
                  argumentsRaw: '{"authorization":"MCP_SECRET"}',
                  userFacingDescription: 'Search documents',
                  responseRaw: 'tool-response-secret',
                  resultStatus: .success,
                ),
              ],
              promptTokens: 4,
              completionTokens: 3,
              totalTokens: 7,
              thinking: 'private-thinking',
              modelMetadata: const {
                'apiKey': 'workspace-secret',
                'providerError': true,
              },
              a2uiMessages: const ['{"text":"Visible card"}'],
              isCompactionSummary: true,
              compactionKind: .manual,
              compactedFromMessageId: 'message-private-id',
              compactedThroughMessageId: 'message-private-id',
              compactedMessageIds: const ['message-private-id'],
              compactionCreatedAt: createdAt,
            ),
            attachments: [
              MessageAttachmentEntity(
                id: 'attachment-private-id',
                messageId: 'summary-private-id',
                localPath: 'file:///private/attachment/report.pdf',
                fileName: 'report.pdf',
                displayName: '/private/attachment/Report',
                mimeType: 'application/pdf',
                modality: .file,
                sizeBytes: 3,
                createdAt: createdAt,
                updatedAt: createdAt,
                toolCallId: 'tool-call-private-id',
              ),
            ],
          ),
        ];

        final encoded = await ConversationArchiveCodec.exportConversation((
          conversation: conversation,
          messages: messages,
          modelLabel: 'Example model',
          agentContext: null,
          readAttachmentBytes: (path) async {
            expect(path, 'file:///private/attachment/report.pdf');

            return Uint8List.fromList([1, 2, 3]);
          },
        ));
        final decodedJson = jsonDecode(encoded) as Map<String, dynamic>;
        final transcript = decodedJson['conversation'] as Map<String, dynamic>;
        final archivedMessages = decodedJson['messages'] as List<dynamic>;
        final summary = archivedMessages[1] as Map<String, dynamic>;
        final metadata = summary['metadata'] as Map<String, dynamic>;
        final toolCall =
            (metadata['toolCalls'] as List<dynamic>).single
                as Map<String, dynamic>;
        final attachment =
            (summary['attachments'] as List<dynamic>).single
                as Map<String, dynamic>;

        expect(decodedJson['format'], ConversationArchiveCodec.format);
        expect(decodedJson['version'], ConversationArchiveCodec.version);
        expect(transcript['title'], 'Archive test');
        expect(transcript['modelLabel'], 'Example model');
        expect(metadata['totalTokens'], 7);
        expect(metadata['a2uiMessages'], ['{"text":"Visible card"}']);
        expect(metadata['compactedMessageIndexes'], [0]);
        expect(toolCall, {
          'id': 'tool-call-0',
          'displayName': 'Search documents',
          'resultStatus': 'success',
        });
        expect(attachment['toolCallId'], 'tool-call-0');
        expect(attachment['fileName'], 'report.pdf');
        expect(attachment['mimeType'], 'application/pdf');
        expect(attachment['sizeBytes'], 3);
        expect(attachment['dataBase64'], 'AQID');
        expect(attachment['displayName'], 'Report');
        expect(attachment, isNot(contains('localPath')));
        expect(
          ConversationArchiveCodec.encode(
            ConversationArchiveCodec.decode(encoded),
          ),
          encoded,
        );

        for (final privateValue in [
          'conversation-private-id',
          'workspace-private-id',
          'model-private-id',
          'agent-private-id',
          'message-private-id',
          'summary-private-id',
          'tool-call-private-id',
          'attachment-private-id',
          'MCP_SECRET',
          'mcp__private-server-id__search_docs',
          'tool-response-secret',
          'workspace-secret',
          'private-thinking',
          'file:///private/attachment/report.pdf',
          '/private/attachment/Report',
        ]) {
          expect(encoded, isNot(contains(privateValue)));
        }
      },
    );

    test('excludes files and preserves transcript text and order', () async {
      final createdAt = DateTime.utc(2025, 1, 2);
      final conversation = ConversationEntity(
        id: 'conversation-id',
        title: 'Archive test',
        workspaceId: 'workspace-id',
        isPinned: false,
        createdAt: createdAt,
        updatedAt: createdAt,
        modelId: 'model-id',
        agentId: 'agent-id',
      );
      var readCount = 0;
      final messages = [
        MessageEntity(
          id: 'first-message-id',
          conversationId: conversation.id,
          content: 'First visible message',
          messageType: .text,
          isUser: true,
          status: .sent,
          createdAt: createdAt,
          updatedAt: createdAt,
        ),
        MessageEntity(
          id: 'second-message-id',
          conversationId: conversation.id,
          content: 'Second visible message',
          messageType: .text,
          isUser: false,
          status: .sent,
          createdAt: createdAt,
          updatedAt: createdAt,
          metadata: const .new(
            toolCalls: [
              MessageToolCallEntity(
                id: 'tool-call-id',
                name: 'private-server-tool',
                argumentsRaw: '{"secret":"tool-secret"}',
                userFacingDescription: 'Summarize attachment',
                responseRaw: 'tool-response-secret',
                resultStatus: .success,
              ),
            ],
          ),
          attachments: [
            MessageAttachmentEntity(
              id: 'attachment-id',
              messageId: 'second-message-id',
              localPath: '/private/path/secret-report.pdf',
              fileName: 'secret-report.pdf',
              displayName: 'Secret report',
              mimeType: 'application/x-private',
              modality: .file,
              sizeBytes: 3,
              createdAt: createdAt,
              updatedAt: createdAt,
              toolCallId: 'tool-call-id',
            ),
          ],
        ),
        MessageEntity(
          id: 'attachment-only-message-id',
          conversationId: conversation.id,
          content: '',
          messageType: .text,
          isUser: true,
          status: .sent,
          createdAt: createdAt,
          updatedAt: createdAt,
          attachments: [
            MessageAttachmentEntity(
              id: 'attachment-only-id',
              messageId: 'attachment-only-message-id',
              localPath: '/private/path/only-file.png',
              fileName: 'only-file.png',
              displayName: 'Only file',
              mimeType: 'image/png',
              modality: .image,
              sizeBytes: 3,
              createdAt: createdAt,
              updatedAt: createdAt,
            ),
          ],
        ),
      ];

      final input = (
        conversation: conversation,
        messages: messages,
        modelLabel: null,
        agentContext: null,
        readAttachmentBytes: (String path) {
          readCount++;
          fail('Excluded attachments must not read bytes from $path.');
        },
      );
      final encoded = await ConversationArchiveCodec.exportConversation(
        input,
        includeAttachments: false,
      );
      final root = jsonDecode(encoded) as Map<String, dynamic>;
      final archivedMessages = root['messages'] as List<dynamic>;

      expect(root['format'], ConversationArchiveCodec.format);
      expect(root['version'], 2);
      expect(readCount, 0);
      expect(
        archivedMessages
            .map((message) => (message as Map<String, dynamic>)['content'])
            .toList(),
        [
          'First visible message',
          'Second visible message',
          '[Attachment omitted]',
        ],
      );
      expect(
        archivedMessages
            .map((message) => (message as Map<String, dynamic>)['attachments'])
            .toList(),
        [<Object?>[], <Object?>[], <Object?>[]],
      );

      final second = archivedMessages[1] as Map<String, dynamic>;
      final metadata = second['metadata'] as Map<String, dynamic>;
      expect(metadata['toolCalls'], [
        {
          'id': 'tool-call-0',
          'displayName': 'Summarize attachment',
          'resultStatus': 'success',
        },
      ]);
      expect(
        ConversationArchiveCodec.decode(encoded).messages[1].attachments,
        isEmpty,
      );
      expect(
        ConversationArchiveCodec.decode(encoded).messages[2].content,
        '[Attachment omitted]',
      );
      for (final privateValue in [
        'secret-report.pdf',
        'Secret report',
        'application/x-private',
        'secret-report.pdf',
        '/private/path/',
        'tool-secret',
        'tool-response-secret',
        'only-file.png',
        'Only file',
        'AQID',
      ]) {
        expect(encoded, isNot(contains(privateValue)));
      }
    });

    test('keeps attachment size validation when files are included', () async {
      final createdAt = DateTime.utc(2025, 1, 2);
      final conversation = ConversationEntity(
        id: 'conversation-id',
        title: 'Archive test',
        workspaceId: 'workspace-id',
        isPinned: false,
        createdAt: createdAt,
        updatedAt: createdAt,
        modelId: 'model-id',
        agentId: 'agent-id',
      );
      final messages = [
        MessageEntity(
          id: 'message-id',
          conversationId: conversation.id,
          content: 'Message with a large file',
          messageType: .text,
          isUser: true,
          status: .sent,
          createdAt: createdAt,
          updatedAt: createdAt,
          attachments: [
            MessageAttachmentEntity(
              id: 'attachment-id',
              messageId: 'message-id',
              localPath: '/private/large.bin',
              fileName: 'large.bin',
              displayName: 'large.bin',
              mimeType: 'application/octet-stream',
              modality: .file,
              sizeBytes: ConversationArchiveCodec.maxAttachmentBytes + 1,
              createdAt: createdAt,
              updatedAt: createdAt,
            ),
          ],
        ),
      ];
      var readCount = 0;
      final input = (
        conversation: conversation,
        messages: messages,
        modelLabel: null,
        agentContext: null,
        readAttachmentBytes: (String _) async {
          readCount++;

          return Uint8List(ConversationArchiveCodec.maxAttachmentBytes + 1);
        },
      );

      await expectLater(
        ConversationArchiveCodec.exportConversation(input),
        throwsA(isA<MalformedConversationArchiveException>()),
      );
      expect(readCount, 1);

      final excluded = await ConversationArchiveCodec.exportConversation(
        input,
        includeAttachments: false,
      );
      expect(readCount, 1);
      expect(
        (jsonDecode(excluded) as Map<String, dynamic>)['version'],
        ConversationArchiveCodec.version,
      );
    });

    test('rejects Windows separators in attachment file names', () {
      const archiveJson = r'''
{
  "format": "auravibes.conversation",
  "version": 1,
  "conversation": {
    "title": "Archive",
    "createdAt": "2025-01-02T00:00:00.000Z",
    "updatedAt": "2025-01-02T00:00:00.000Z",
    "modelLabel": null
  },
  "messages": [
    {
      "content": "Message",
      "messageType": "text",
      "isUser": true,
      "status": "sent",
      "createdAt": "2025-01-02T00:00:00.000Z",
      "metadata": {
        "promptTokens": null,
        "completionTokens": null,
        "totalTokens": null,
        "providerError": null,
        "a2uiRequiresUserAction": null,
        "a2uiMessages": [],
        "isCompactionSummary": false,
        "compactionKind": null,
        "compactedFromMessageIndex": null,
        "compactedThroughMessageIndex": null,
        "compactedMessageIndexes": [],
        "compactionCreatedAt": null,
        "toolCalls": []
      },
      "attachments": [
        {
          "fileName": "..\\private.txt",
          "displayName": "Private file",
          "mimeType": "text/plain",
          "modality": "file",
          "sizeBytes": 1,
          "dataBase64": "AQ=="
        }
      ]
    }
  ]
}
''';

      expect(
        () => ConversationArchiveCodec.decode(archiveJson),
        throwsA(isA<MalformedConversationArchiveException>()),
      );
    });
    test('rejects malformed archives and unknown versions', () {
      expect(
        () => ConversationArchiveCodec.decode(
          '{"format":"auravibes.conversation","version":1,"messages":{}}',
        ),
        throwsA(isA<MalformedConversationArchiveException>()),
      );
      expect(
        () => ConversationArchiveCodec.decode(
          '{"format":"auravibes.conversation","version":999}',
        ),
        throwsA(isA<UnsupportedArchiveVersionException>()),
      );
    });

    test('archive exceptions expose keys from the app locale catalog', () {
      expect(
        const MalformedConversationArchiveException().localizationKey,
        'chats_screens.chat_conversation.archive_invalid',
      );
      expect(
        const UnsupportedArchiveVersionException(999).localizationKey,
        'chats_screens.chat_conversation.archive_unsupported_version',
      );
    });

    test('rejects input that exceeds resource limits before decoding', () {
      final oversized = '"${'a' * ConversationArchiveCodec.maxArchiveBytes}"';
      final tooManyMessages = jsonEncode({
        'format': ConversationArchiveCodec.format,
        'version': ConversationArchiveCodec.version,
        'conversation': null,
        'messages': List<Object?>.filled(
          ConversationArchiveCodec.maxMessages + 1,
          null,
        ),
      });
      final tooDeep =
          '${'[' * (ConversationArchiveCodec.maxJsonDepth + 1)}'
          '${']' * (ConversationArchiveCodec.maxJsonDepth + 1)}';

      for (final archiveJson in [oversized, tooManyMessages, tooDeep]) {
        expect(
          () => ConversationArchiveCodec.decode(archiveJson),
          throwsA(isA<MalformedConversationArchiveException>()),
        );
      }
    });

    test('rejects aggregate attachment bytes before base64 decoding', () {
      final archiveJson = jsonEncode({
        'format': ConversationArchiveCodec.format,
        'version': ConversationArchiveCodec.version,
        'conversation': null,
        'messages': [
          {
            'metadata': {'toolCalls': <Object?>[], 'a2uiMessages': <Object?>[]},
            'attachments': [
              {'sizeBytes': ConversationArchiveCodec.maxAttachmentBytes},
              {'sizeBytes': ConversationArchiveCodec.maxAttachmentBytes},
            ],
          },
        ],
      });

      expect(
        () => ConversationArchiveCodec.decode(archiveJson),
        throwsA(isA<MalformedConversationArchiveException>()),
      );
    });

    test('round-trips versioned bundles with safe agent context', () {
      final createdAt = DateTime.utc(2025, 1, 2);
      final update = jsonEncode({
        'version': 1,
        'toolsAdded': [
          {
            'name': 'mcp_search',
            'description': 'Search documents',
            'inputJsonSchema': <String, Object?>{},
            'requiresCredential': false,
          },
        ],
        'toolsRemoved': <String>[],
        'contextMessages': [
          {'role': 'system', 'content': 'Trusted prompt'},
        ],
        'toolOrder': ['mcp_search'],
        'approvalStates': {'mcp_search': 'granted'},
      });
      final message = ConversationArchiveMessage(
        content: 'Transcript message',
        messageType: .text,
        isUser: true,
        status: .sent,
        createdAt: createdAt,
        metadata: const .new(),
        attachments: [],
      );
      final first = ConversationArchive(
        title: 'First',
        createdAt: createdAt,
        updatedAt: createdAt,
        messages: [message],
        agentContext: .new(
          isComplete: true,
          entriesInput: [
            ConversationArchiveAgentContextEntry(
              afterMessageIndex: 0,
              createdAt: createdAt,
              updateJson: update,
            ),
          ],
          toolSelectionsInput: [
            const ConversationArchiveToolSelection(
              groupName: null,
              toolName: 'calculator',
              isEnabled: false,
              permissionMode: .alwaysAsk,
            ),
          ],
        ),
      );
      final second = ConversationArchive(
        title: 'Second',
        createdAt: createdAt,
        updatedAt: createdAt,
        messages: [],
      );

      final encoded = ConversationArchiveCodec.encodeMany([first, second]);
      final decoded = ConversationArchiveCodec.decodeMany(encoded);
      final bundle = jsonDecode(encoded) as Map<String, dynamic>;
      final firstContext =
          decoded.firstOrNull?.agentContext ?? fail('Missing context');
      final contextUpdate = jsonDecode(
        firstContext.entries.single.updateJson,
      ) as Map<String, dynamic>;

      expect(bundle['format'], ConversationArchiveCodec.bundleFormat);
      expect(bundle['version'], ConversationArchiveCodec.bundleVersion);
      expect(decoded.map((archive) => archive.title), ['First', 'Second']);
      expect(firstContext.entries.single.afterMessageIndex, 0);
      expect(firstContext.toolSelections.single.toolName, 'calculator');
      expect(contextUpdate['toolOrder'], ['mcp_search']);
      expect(contextUpdate['approvalStates'], {'mcp_search': 'granted'});
    });

    test('accepts nested transcript-context v1 and v2', () {
      final createdAt = DateTime.utc(2025, 1, 2);

      ConversationArchive archiveWithUpdate(String updateJson) =>
          ConversationArchive(
            title: 'Context version',
            createdAt: createdAt,
            updatedAt: createdAt,
            messages: const [],
            agentContext: .new(
              isComplete: true,
              entriesInput: [
                ConversationArchiveAgentContextEntry(
                  afterMessageIndex: null,
                  createdAt: createdAt,
                  updateJson: updateJson,
                ),
              ],
              toolSelectionsInput: const [],
            ),
          );

      final updates = [
        jsonEncode({
          'version': 1,
          'toolsAdded': <Object?>[],
          'toolsRemoved': <String>[],
          'contextMessages': [
            {
              'role': 'system',
              'content': 'Legacy context',
              'provenance': {
                'origin': 'applicationPrompt',
                'trust': 'appControlled',
              },
            },
          ],
        }),
        jsonEncode({
          'version': 2,
          'toolsAdded': <Object?>[],
          'toolsRemoved': <String>[],
          'contextMessages': [
            {
              'role': 'system',
              'content': 'V2 context',
              'kind': 'archive-context',
              'provenance': {
                'origin': 'applicationPrompt',
                'trust': 'appControlled',
              },
            },
          ],
        }),
      ];

      for (var index = 0; index < updates.length; index++) {
        final update = updates[index];
        final encoded = ConversationArchiveCodec.encode(
          archiveWithUpdate(update),
        );
        final decoded = ConversationArchiveCodec.decode(encoded);
        final decodedAgentContext =
            decoded.agentContext ?? fail('Missing agent context');
        final envelope = jsonDecode(encoded) as Map<String, dynamic>;
        final agentContext = envelope['agentContext'] as Map<String, dynamic>;
        final restoredUpdate = jsonDecode(
          decodedAgentContext.entries.single.updateJson,
        ) as Map<String, dynamic>;
        final decodedContext = AgentTranscriptContextCodec.decodeUpdate(
          decodedAgentContext.entries.single.updateJson,
        );

        expect(envelope['version'], ConversationArchiveCodec.version);
        expect(
          agentContext['version'],
          ConversationArchiveCodec.agentContextVersion,
        );
        expect(
          restoredUpdate['version'],
          (jsonDecode(update) as Map)['version'],
        );
        expect(
          decodedContext.contextMessages?.single.provenance,
          index == 0
              ? AgentContextProvenance.unknown
              : AgentContextProvenance.applicationPrompt,
        );
      }

      expect(
        () => ConversationArchiveCodec.encode(
          archiveWithUpdate(
            jsonEncode({
              'version': 3,
              'toolsAdded': <Object?>[],
              'toolsRemoved': <String>[],
            }),
          ),
        ),
        throwsA(isA<UnsupportedArchiveVersionException>()),
      );
    });

    test('decodes legacy single archives inside the multi-import API', () {
      final createdAt = DateTime.utc(2025, 1, 2);
      final current = jsonDecode(
        ConversationArchiveCodec.encode(
          .new(
            title: 'Legacy',
            createdAt: createdAt,
            updatedAt: createdAt,
            messages: [],
          ),
        ),
      ) as Map<String, dynamic>;
      current['version'] = ConversationArchiveCodec.legacyVersion;
      final _ = current.remove('agentContext');

      final decoded = ConversationArchiveCodec.decodeMany(jsonEncode(current));

      expect(decoded.single.title, 'Legacy');
      expect(decoded.single.agentContext, isNull);
    });

    test('encoding rejects archives beyond supported JSON depth', () {
      final createdAt = DateTime.utc(2025, 1, 2);
      var schema = <String, Object?>{};
      for (
        var index = 0;
        index < ConversationArchiveCodec.maxJsonDepth;
        index++
      ) {
        schema = {'nested': schema};
      }
      final archive = ConversationArchive(
        title: 'Deep archive',
        createdAt: createdAt,
        updatedAt: createdAt,
        messages: [],
        agentContext: .new(
          isComplete: true,
          entriesInput: [
            ConversationArchiveAgentContextEntry(
              afterMessageIndex: null,
              createdAt: createdAt,
              updateJson: jsonEncode({
                'version': 1,
                'toolsAdded': [
                  {
                    'name': 'nested_tool',
                    'description': 'Nested schema',
                    'inputJsonSchema': schema,
                    'requiresCredential': false,
                  },
                ],
                'toolsRemoved': <String>[],
              }),
            ),
          ],
          toolSelectionsInput: const [],
        ),
      );

      expect(
        () => ConversationArchiveCodec.encode(archive),
        throwsA(isA<MalformedConversationArchiveException>()),
      );
      expect(
        () => ConversationArchiveCodec.encodeMany([archive]),
        throwsA(isA<MalformedConversationArchiveException>()),
      );
      expect(
        () => ConversationArchiveCodec.encodeChunks(archive),
        throwsA(isA<MalformedConversationArchiveException>()),
      );
      expect(
        () => ConversationArchiveCodec.encodeManyChunks([archive]),
        throwsA(isA<MalformedConversationArchiveException>()),
      );
    });

    test('stream and buffered depth limits agree at the boundary', () {
      ConversationArchive archiveAtDepth(int depth) {
        var schema = <String, Object?>{};
        for (var index = 0; index < depth; index++) {
          schema = {'nested': schema};
        }
        final time = DateTime.utc(2026);
        return ConversationArchive(
          title: 'Depth',
          createdAt: time,
          updatedAt: time,
          messages: const [],
          agentContext: .new(
            isComplete: true,
            entriesInput: [
              ConversationArchiveAgentContextEntry(
                afterMessageIndex: null,
                createdAt: time,
                updateJson: jsonEncode({
                  'version': 1,
                  'toolsAdded': [
                    {
                      'name': 'tool',
                      'description': 'Depth',
                      'inputJsonSchema': schema,
                      'requiresCredential': false,
                    },
                  ],
                  'toolsRemoved': <String>[],
                }),
              ),
            ],
            toolSelectionsInput: const [],
          ),
        );
      }

      var sawAllowed = false;
      var sawRejected = false;
      for (var depth = 15; depth <= 32; depth++) {
        final archive = archiveAtDepth(depth);
        String? buffered;
        try {
          buffered = ConversationArchiveCodec.encode(archive);
        } on MalformedConversationArchiveException {
          buffered = null;
        }
        if (buffered == null) {
          sawRejected = true;
          expect(
            () => ConversationArchiveCodec.encodeChunks(archive),
            throwsA(isA<MalformedConversationArchiveException>()),
          );
        } else {
          sawAllowed = true;
          final streamed = ConversationArchiveCodec.encodeChunks(archive);
          expect(utf8.decode(streamed.expand((e) => e).toList()), buffered);
        }
      }
      expect(sawAllowed, isTrue);
      expect(sawRejected, isTrue);
    });
  });
}
