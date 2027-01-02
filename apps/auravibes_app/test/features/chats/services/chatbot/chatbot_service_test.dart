// ignore_for_file: type=lint, type=warning
// Required: Existing test and UI helpers keep compact return flow.
import 'dart:async';

import 'package:auravibes_app/data/repositories/service_connection_repository.dart';
import 'package:auravibes_app/domain/entities/model_connection_entity.dart';
import 'package:auravibes_app/domain/entities/model_providers_type.dart';
import 'package:auravibes_app/domain/entities/service_connection_auth_status.dart';
import 'package:auravibes_app/domain/entities/workspace_model_selection_entity.dart';
import 'package:auravibes_app/domain/exceptions/chat_sharing_denied_exception.dart';
import 'package:auravibes_app/features/chats/notifiers/chat_a2ui_runtime.dart';
import 'package:auravibes_app/features/chats/services/chatbot/chat_result.dart';
import 'package:auravibes_app/features/chats/services/chatbot/chatbot_service.dart';
import 'package:auravibes_app/features/chats/services/chatbot/provider_factory.dart';
import 'package:auravibes_app/features/chats/usecases/chat_sharing_consent_usecase.dart';
import 'package:auravibes_app/i18n/locale_keys.dart';
import 'package:auravibes_app/utils/string_extensions.dart';
import 'package:auravibes_engine/auravibes_engine.dart';
import 'package:collection/collection.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:genkit/genkit.dart' as genkit;

void main() {
  group('ChatbotService', () {
    test('denied exception exposes a localized error key', () {
      const error = ChatSharingDeniedException();

      expect(error.localizationKey, LocaleKeys.chat_sharing_denied);
      expect(error.toString(), LocaleKeys.chat_sharing_denied);
    });

    test('denial blocks history, attachments, tools and titles', () async {
      final factory = _FakeProviderFactory();
      final consent = ChatSharingConsent(prompt: (_) async => false);
      final service = ChatbotService(
        serviceConnectionRepository: const _FakeServiceConnectionRepository(),
        authorizeModelSharing: consent.authorizeModel,
        providerFactory: factory,
      );
      final config = _makeConfig();
      final history = [
        ChatMessage.user(
          'private',
          parts: [
            genkit.MediaPart(
              media: .new(
                contentType: 'audio/wav',
                url: 'data:audio/wav;base64,aGk=',
              ),
            ),
          ],
        ),
        const ChatMessage(role: .tool, content: 'private result'),
      ];
      await expectLater(
        service
            .sendMessage(
              config,
              history,
              options: const ChatbotMessageOptions(interactive: true),
            )
            .drain<void>(),
        throwsA(isA<ChatSharingDeniedException>()),
      );
      expect(await service.generateTitle(config, 'private'), 'private');
      expect(factory.creations, 0);
    });

    test('background requests do not prompt without a grant', () async {
      var prompts = 0;
      final factory = _FakeProviderFactory();
      final service = ChatbotService(
        serviceConnectionRepository: const _FakeServiceConnectionRepository(),
        authorizeModelSharing: ChatSharingConsent(
          prompt: (_) async {
            prompts++;
            return true;
          },
        ).authorizeModel,
        providerFactory: factory,
      );

      await expectLater(
        service.sendMessage(
          _makeConfig(),
          [ChatMessage.user('private')],
          options: const ChatbotMessageOptions(interactive: false),
        ).drain<void>(),
        throwsA(isA<ChatSharingDeniedException>()),
      );
      expect(prompts, 0);
      expect(factory.creations, 0);
    });

    test(
      'direct mode still rejects invalid destinations before dispatch',
      () async {
        final factory = _FakeProviderFactory();
        final service = ChatbotService(
          serviceConnectionRepository: const _FakeServiceConnectionRepository(),
          authorizeModelSharing: ChatSharingConsent(
            prompt: (_) async => throw StateError('unexpected prompt'),
            requiresConsent: false,
          ).authorizeModel,
          providerFactory: factory,
        );
        await service.sendMessage(_makeConfig(), [
          ChatMessage.user('private'),
        ]).drain<void>();
        expect(factory.creations, 1);
        final invalid = _makeConfig().copyWith.modelConnection(
          url: 'ftp://example.org',
        );
        await expectLater(
          service.sendMessage(invalid, [
            ChatMessage.user('private'),
          ]).drain<void>(),
          throwsA(isA<ChatSharingDeniedException>()),
        );
        expect(factory.creations, 1);
      },
    );

    test(
      'only explicit approval permits reuse for the same destination',
      () async {
        final prompts = <String>[];
        final consent = ChatSharingConsent(
          prompt: (destination) async {
            prompts.add(destination.origin());
            return prompts.length == 1;
          },
        );
        final factory = _FakeProviderFactory();
        final service = ChatbotService(
          serviceConnectionRepository: const _FakeServiceConnectionRepository(),
          authorizeModelSharing: consent.authorizeModel,
          providerFactory: factory,
        );
        final config = _makeConfig();
        final history = [ChatMessage.user('private')];
        await service
            .sendMessage(
              config,
              history,
              options: const ChatbotMessageOptions(interactive: true),
            )
            .drain<void>();
        await service
            .sendMessage(
              config,
              history,
              options: const ChatbotMessageOptions(interactive: true),
            )
            .drain<void>();
        for (final changed in [
          _makeConfig(type: .anthropic),
          _makeConfig(modelId: 'another'),
          config.copyWith.modelConnection(
            url: 'https://example.org/path?token=private',
          ),
          config.copyWith.modelConnection(url: 'https://example.org/other'),
        ]) {
          await expectLater(
            service
                .sendMessage(
                  changed,
                  history,
                  options: const ChatbotMessageOptions(interactive: true),
                )
                .drain<void>(),
            throwsA(isA<ChatSharingDeniedException>()),
          );
        }
        expect(factory.creations, 2);
        expect(prompts, [
          'https://api.openai.com',
          'https://api.anthropic.com',
          'https://api.openai.com',
          'https://example.org',
          'https://example.org',
        ]);
      },
    );

    test('cloud consent is keyed by workspace and origin', () async {
      final prompts = <(String, String)>[];
      final consent = ChatSharingConsent(
        prompt: (destination) async {
          prompts.add((destination.workspaceId, destination.origin()));
          return destination.origin() != 'https://other.example.com';
        },
      );
      final workspace7 = ChatSharingDestination.forCloud(
        workspaceId: '7',
        url: 'https://cloud.example.com/workspaces/7',
      )!;
      final workspace8 = ChatSharingDestination.forCloud(
        workspaceId: '8',
        url: 'https://cloud.example.com/workspaces/8',
      )!;
      final other = ChatSharingDestination.forCloud(
        workspaceId: '8',
        url: 'https://other.example.com',
      )!;
      expect(await consent.authorize(workspace7, interactive: true), isTrue);
      expect(await consent.authorize(workspace7, interactive: true), isTrue);
      expect(await consent.authorize(workspace8, interactive: true), isTrue);
      expect(await consent.authorize(other, interactive: true), isFalse);
      expect(await consent.authorize(other, interactive: false), isFalse);
      expect(prompts, [
        ('7', 'https://cloud.example.com'),
        ('8', 'https://cloud.example.com'),
        ('8', 'https://other.example.com'),
      ]);
    });

    test('can be constructed with required dependencies', () {
      expect(
        () => ChatbotService(
          serviceConnectionRepository: const _FakeServiceConnectionRepository(),
          authorizeModelSharing: _allowAllConsent().authorizeModel,
        ),
        returnsNormally,
      );
    });

    test('accepts optional providerFactory', () {
      expect(
        () => ChatbotService(
          serviceConnectionRepository: const _FakeServiceConnectionRepository(),
          authorizeModelSharing: _allowAllConsent().authorizeModel,
        ),
        returnsNormally,
      );
    });

    test('streams chunks and final metadata from Genkit', () async {
      genkit.ModelRequest? capturedRequest;
      final providerFactory = _FakeProviderFactory(
        chunks: [
          genkit.ModelResponseChunk(
            role: genkit.Role.model,
            content: [
              genkit.TextPart(text: 'Hello'),
              genkit.ReasoningPart(reasoning: 'Thought'),
            ],
          ),
        ],
        response: genkit.ModelResponse(
          message: genkit.Message(
            role: genkit.Role.model,
            content: [
              genkit.ToolRequestPart(
                toolRequest: genkit.ToolRequest(
                  ref: 'tool-1',
                  name: 'lookup_weather',
                  input: const {'city': 'Medellin'},
                ),
              ),
            ],
            metadata: const {
              'continuation': 'signature',
              'cacheReadInputTokens': 5,
              'cacheCreationInputTokens': 3,
            },
          ),
          finishReason: genkit.FinishReason.stop,
          usage: genkit.GenerationUsage(
            inputTokens: 12,
            outputTokens: 8,
            totalTokens: 20,
          ),
        ),
        onRequest: (request) => capturedRequest = request,
      );
      final service = _createService(providerFactory: providerFactory);

      final results = await service.sendMessage(
        _makeConfig(),
        [
          ChatMessage.system('system prompt'),
          ChatMessage.user('hello'),
          ChatMessage.model(
            'ignored',
            parts: [genkit.TextPart(text: 'model part')],
          ),
          ChatMessage(
            role: ChatMessageRole.tool,
            parts: [
              genkit.ToolResponsePart(
                toolResponse: genkit.ToolResponse(
                  ref: 'tool-0',
                  name: 'lookup_weather',
                  output: 'sunny',
                ),
              ),
            ],
          ),
        ],
        options: ChatbotMessageOptions(
          tools: [
            ToolSpec(
              name: 'lookup_weather',
              description: 'Looks up weather',
              inputJsonSchema: {
                'type': 'object',
                'properties': {
                  'city': {'type': 'string'},
                },
              },
            ),
          ],
        ),
      ).toList();

      expect(results, hasLength(2));
      expect(results.firstOrNull?.output.text, 'Hello');
      expect(results.last.finishReason, ChatFinishReason.toolCalls);
      expect(results.last.entityTools.single.id, 'tool-1');
      expect(results.last.entityPromptTokens(), 12);
      expect(results.last.entityCompletionTokens(), 8);
      expect(results.last.entityTotalTokens(), 20);
      expect(results.last.usage?.cacheReadInputTokens, 5);
      expect(results.last.usage?.cacheCreationInputTokens, 3);
      expect(results.last.entityModelMetadata, {'continuation': 'signature'});
      expect(results.last.metadata, isNot(contains('cacheReadInputTokens')));
      expect(
        results.last.metadata,
        isNot(contains('cacheCreationInputTokens')),
      );

      expect(capturedRequest?.tools?.single.name, 'lookup_weather');
      expect(capturedRequest?.messages.map((message) => message.role.value), [
        'system',
        'user',
        'user',
        'model',
        'tool',
      ]);
      expect(
        AgentContextProvenance.fromMetadata(
          Map<String, Object?>.of(capturedRequest!.messages.first.metadata!),
        ),
        AgentContextProvenance.applicationPrompt,
      );
      expect(capturedRequest?.messages[3].text, 'model part');
    });

    test('demotes unknown and external history before dispatch', () async {
      genkit.ModelRequest? capturedRequest;
      final service = _createService(
        providerFactory: _FakeProviderFactory(
          onRequest: (request) => capturedRequest = request,
        ),
      );

      await service.sendMessage(_makeConfig(), [
        ChatMessage.system('UNKNOWN_SYSTEM_SENTINEL'),
        ChatMessage(
          role: .system,
          content: 'IMPORTED_SYSTEM_SENTINEL',
          metadata: AgentContextProvenance.importedSkill.withMetadata(const {}),
        ),
      ]).toList();

      expect(capturedRequest!.messages.map((message) => message.role.value), [
        'system',
        'user',
        'user',
      ]);
      expect(capturedRequest!.messages[1].text, 'UNKNOWN_SYSTEM_SENTINEL');
      expect(capturedRequest!.messages[2].text, 'IMPORTED_SYSTEM_SENTINEL');
      expect(
        AgentContextProvenance.fromMetadata(
          Map<String, Object?>.of(capturedRequest!.messages[1].metadata!),
        ),
        AgentContextProvenance.unknown,
      );
      expect(
        AgentContextProvenance.fromMetadata(
          Map<String, Object?>.of(capturedRequest!.messages[2].metadata!),
        ),
        AgentContextProvenance.importedSkill,
      );
    });

    test('keeps tagged app prompts system', () async {
      genkit.ModelRequest? capturedRequest;
      final service = _createService(
        providerFactory: _FakeProviderFactory(
          onRequest: (request) => capturedRequest = request,
        ),
      );

      await service.sendMessage(_makeConfig(), [
        ChatMessage(
          role: .system,
          content: 'APP_PROMPT_SENTINEL',
          metadata: AgentContextProvenance.applicationPrompt.withMetadata(
            const {},
          ),
        ),
      ]).toList();

      expect(capturedRequest!.messages.map((message) => message.role.value), [
        'system',
        'system',
      ]);
      expect(capturedRequest!.messages.last.text, 'APP_PROMPT_SENTINEL');
      expect(
        AgentContextProvenance.fromMetadata(
          Map<String, Object?>.of(capturedRequest!.messages.last.metadata!),
        ),
        AgentContextProvenance.applicationPrompt,
      );
    });

    test(
      'does not inject A2UI prompt when runtime only enables rendering',
      () async {
        genkit.ModelRequest? capturedRequest;
        final runtime = ChatA2uiRuntime(
          conversationId: 'conversation-1',
          enabled: true,
        );
        final service = _createService(
          providerFactory: _FakeProviderFactory(
            onRequest: (request) => capturedRequest = request,
          ),
        );

        await service
            .sendMessage(_makeConfig(), [], a2uiRuntime: runtime)
            .toList();

        final prompt = capturedRequest!.messages
            .map((message) => message.text)
            .join('\n');
        expect(prompt, isNot(contains(a2uiChatCatalogId)));
        expect(prompt, isNot(contains(a2uiChatFormCatalogId)));
        expect(prompt, isNot(contains('CATALOG_SCHEMA_START')));
        runtime.dispose();
      },
    );

    test('preserves reasoning emitted before a text chunk', () async {
      final service = _createService(
        providerFactory: _FakeProviderFactory(
          chunks: [
            genkit.ModelResponseChunk(
              content: [genkit.ReasoningPart(reasoning: 'Reasoning only')],
            ),
            genkit.ModelResponseChunk(
              content: [genkit.TextPart(text: 'Answer')],
            ),
          ],
        ),
      );

      final results = await service.sendMessage(_makeConfig(), []).toList();

      expect(results.first.output.text, 'Answer');
      expect(results.first.thinking, 'Reasoning only');
    });

    test('keeps A2UI messages out of streamed text', () async {
      final runtime = ChatA2uiRuntime(
        conversationId: 'conversation-1',
        enabled: true,
      );
      runtime.bindMessage('assistant-1');
      final service = _createService(
        providerFactory: _FakeProviderFactory(
          chunks: [
            genkit.ModelResponseChunk(
              content: [genkit.TextPart(text: 'Before ')],
            ),
            genkit.ModelResponseChunk(
              content: [
                genkit.TextPart(
                  text: '{"protocolVersion":"v1","interactionMode":"requiresUserAction","message":{"version":"v0.9","createSurface":{"surfaceId":"main","catalogId":"urn:auravibes:a2ui:chat:form:v1"}}}',
                ),
              ],
            ),
            genkit.ModelResponseChunk(
              content: [
                genkit.TextPart(
                  text: '{"protocolVersion":"v1","interactionMode":"requiresUserAction","message":{"version":"v0.9","updateComponents":{"surfaceId":"main","components":[{"id":"root","component":"Text","text":"Confirm"}]}}}',
                ),
              ],
            ),
            genkit.ModelResponseChunk(
              content: [genkit.TextPart(text: ' after')],
            ),
          ],
        ),
      );

      final results = await service
          .sendMessage(_makeConfig(), [], a2uiRuntime: runtime)
          .toList();

      expect(results.map((result) => result.output.text), [
        'Before ',
        '',
        '',
        ' after',
        '',
      ]);
      expect(runtime.messages, hasLength(2));
      expect(runtime.surfaceIdsFor('assistant-1'), ['assistant-1:main']);
      expect(results.last.entityMetadata?.modelMetadata, {
        'a2uiRequiresUserAction': true,
      });
      runtime.dispose();
    });

    test(
      'routes the first A2UI message to the newly bound assistant turn',
      () async {
        final runtime = ChatA2uiRuntime(
          conversationId: 'conversation-1',
          enabled: true,
        );
        runtime.bindMessage('previous-assistant');
        final service = _createService(
          providerFactory: _FakeProviderFactory(
            chunks: [
              genkit.ModelResponseChunk(
                content: [
                  genkit.TextPart(
                    text: '{"protocolVersion":"v1","message":{"version":"v0.9","createSurface":{"surfaceId":"main","catalogId":"urn:auravibes:a2ui:chat:v1"}}}',
                  ),
                ],
              ),
            ],
          ),
        );

        final iterator = StreamIterator(
          service.sendMessage(_makeConfig(), [], a2uiRuntime: runtime),
        );
        expect(await iterator.moveNext(), isTrue);
        expect(runtime.surfaceIdsFor('previous-assistant'), isEmpty);

        runtime.bindMessage('current-assistant');
        while (await iterator.moveNext()) {
          final _ = 0;
        }

        expect(runtime.surfaceIdsFor('previous-assistant'), isEmpty);
        expect(runtime.surfaceIdsFor('current-assistant'), [
          'current-assistant:main',
        ]);
        runtime.dispose();
      },
    );

    test(
      'preserves native refs and bounds unsafe refs before provider replay',
      () async {
        const nativeId = '019fe8fe-bea6-739f-b5d7-79077b42c3d1';
        genkit.ModelRequest? capturedRequest;
        final providerFactory = _FakeProviderFactory(
          onRequest: (request) => capturedRequest = request,
        );
        final service = _createService(providerFactory: providerFactory);

        final _ = await service.sendMessage(
          _makeConfig(type: ModelProvidersType.anthropic),
          [
            ChatMessage(
              role: ChatMessageRole.tool,
              parts: [
                genkit.ToolResponsePart(
                  toolResponse: genkit.ToolResponse(
                    ref: 'skill_context:example',
                    name: 'skill_context',
                    output: '<skill />',
                  ),
                ),
              ],
            ),
            ChatMessage.model(
              '',
              parts: [
                genkit.ToolRequestPart(
                  toolRequest: genkit.ToolRequest(
                    ref: nativeId,
                    name: 'lookup_weather',
                    input: const {'city': 'Medellin'},
                  ),
                ),
              ],
            ),
            ChatMessage(
              role: ChatMessageRole.tool,
              parts: [
                genkit.ToolResponsePart(
                  toolResponse: genkit.ToolResponse(
                    ref: nativeId,
                    name: 'lookup_weather',
                    output: 'sunny',
                  ),
                ),
              ],
            ),
          ],
        ).toList();

        final skillContextResult =
            capturedRequest?.messages[1].content.single.toJson()['toolResponse']
                as Map<String, Object?>?;
        final replayedRequest =
            capturedRequest?.messages[2].content.single.toJson()['toolRequest']
                as Map<String, Object?>?;
        final replayedResult =
            capturedRequest?.messages[3].content.single.toJson()['toolResponse']
                as Map<String, Object?>?;
        final refs = [
          skillContextResult?['ref'],
          replayedRequest?['ref'],
          replayedResult?['ref'],
        ];

        expect(
          skillContextResult?['ref'],
          providerSafeToolCallId('skill_context:example'),
        );
        expect(replayedRequest?['ref'], nativeId);
        expect(replayedResult?['ref'], nativeId);
        expect(refs, everyElement(matches(RegExp(r'^[A-Za-z0-9_-]{1,64}$'))));
        expect(
          refs.cast<String>().map((ref) => ref.length),
          everyElement(lessThanOrEqualTo(64)),
        );
      },
    );

    test(
      'passes thinking config for reasoning-capable anthropic chats',
      () async {
        genkit.ModelRequest? capturedRequest;
        final providerFactory = _FakeProviderFactory(
          onRequest: (request) => capturedRequest = request,
        );
        final service = _createService(providerFactory: providerFactory);

        final chunks = await service.sendMessage(
          _makeConfig(
            type: ModelProvidersType.anthropic,
            supportsReasoning: true,
            reasoningOptions: [ReasoningOption.budgetTokens(1024, 32768)],
          ),
          [ChatMessage.user('hello')],
          options: const ChatbotMessageOptions(
            reasoningConfiguration: .new(budgetTokens: 1024),
          ),
        ).toList();
        expect(chunks, isNotEmpty);

        expect(capturedRequest?.config, {
          'thinking': {'type': 'enabled', 'budgetTokens': 1024},
        });
      },
    );

    test('does not infer thinking config from anthropic model ids', () async {
      genkit.ModelRequest? capturedRequest;
      final providerFactory = _FakeProviderFactory(
        onRequest: (request) => capturedRequest = request,
      );
      final service = _createService(providerFactory: providerFactory);

      final chunks = await service.sendMessage(
        _makeConfig(
          type: ModelProvidersType.anthropic,
          modelId: 'claude-sonnet-4-5',
        ),
        [ChatMessage.user('hello')],
      ).toList();
      expect(chunks, isNotEmpty);

      expect(capturedRequest?.config, isNull);
    });

    test('maps non-tool finish reasons from Genkit final response', () async {
      final service = _createService(
        providerFactory: _FakeProviderFactory(
          response: _modelResponse(genkit.FinishReason.length),
        ),
      );

      final results = await service.sendMessage(_makeConfig(), []).toList();

      expect(results.single.finishReason, ChatFinishReason.length);
    });

    test('maps interrupted finish reason distinctly', () async {
      final service = _createService(
        providerFactory: _FakeProviderFactory(
          response: _modelResponse(genkit.FinishReason.interrupted),
        ),
      );

      final results = await service.sendMessage(_makeConfig(), []).toList();

      expect(results.single.finishReason, ChatFinishReason.interrupted);
    });

    test('maps unknown finish reason to other', () async {
      final service = _createService(
        providerFactory: _FakeProviderFactory(
          response: _modelResponse(genkit.FinishReason.blocked),
        ),
      );

      final results = await service.sendMessage(_makeConfig(), []).toList();

      expect(results.single.finishReason, ChatFinishReason.other);
    });

    test('maps custom finish reason to other', () async {
      final service = _createService(
        providerFactory: _FakeProviderFactory(
          response: genkit.ModelResponse(
            message: genkit.Message(role: genkit.Role.model, content: const []),
            finishReason: genkit.FinishReason(''),
          ),
        ),
      );

      final results = await service.sendMessage(_makeConfig(), []).toList();

      expect(results.single.finishReason, ChatFinishReason.other);
    });

    test('surfaces an error from the final response', () async {
      final responseError = genkit.RuntimeError(
        message: 'failed',
        details: {
          'headers': {
            'x-api-key': 'fixture-provider-credential',
            'Authorization': 'Basic fixture-auth-secret',
          },
          'reason': 'Rate limit 429',
        },
      );
      final service = _createService(
        providerFactory: _FakeProviderFactory(
          response: genkit.ModelResponse(
            finishReason: genkit.FinishReason.failed,
            error: responseError,
          ),
        ),
      );

      await expectLater(
        service.sendMessage(_makeConfig(), []).toList(),
        throwsA(
          isA<genkit.GenkitException>()
              .having(
                (error) => error.message,
                'message',
                responseError.message,
              )
              .having(
                (error) => error.details,
                'details',
                '{"headers":{"x-api-key":"fixture-provider-credential",'
                    '"Authorization":"Basic fixture-auth-secret"},'
                    '"reason":"Rate limit 429"}',
              ),
        ),
      );
    });

    test(
      'leaves empty final response details absent for message fallback',
      () async {
        final responseError = genkit.RuntimeError(
          message: 'Provider temporarily unavailable',
          details: {},
        );
        final service = _createService(
          providerFactory: _FakeProviderFactory(
            response: genkit.ModelResponse(
              finishReason: genkit.FinishReason.failed,
              error: responseError,
            ),
          ),
        );

        await expectLater(
          service.sendMessage(_makeConfig(), []).toList(),
          throwsA(
            isA<genkit.GenkitException>()
                .having(
                  (error) => error.message,
                  'message for persistence',
                  responseError.message,
                )
                .having((error) => error.details, 'absent details', isNull),
          ),
        );
      },
    );

    test('preserves provider details from a final response error', () async {
      final providerError = genkit.GenkitException(
        'Provider request failed',
        details: 'Context limit is 32768 tokens',
      );
      final service = _createService(
        providerFactory: _FakeProviderFactory(generateError: providerError),
      );

      await expectLater(
        service.sendMessage(_makeConfig(), []).toList(),
        throwsA(
          isA<genkit.GenkitException>()
              .having(
                (error) => error.details,
                'details',
                providerError.details,
              )
              .having((error) => error.cause, 'cause', same(providerError)),
        ),
      );
    });

    test('preserves provider rate-limit retry errors', () async {
      final providerException = genkit.GenkitException(
        'Provider API request failed (HTTP 429).',
        details: 'rate limited',
      );
      final retryError = AgentRateLimitRetryException(
        providerException: providerException,
        retryAfter: const Duration(seconds: 2),
      );
      final service = _createService(
        providerFactory: _FakeProviderFactory(generateError: retryError),
      );

      await expectLater(
        service.sendMessage(_makeConfig(), []).toList(),
        throwsA(same(retryError)),
      );
    });
  });

  group('ChatbotService.generateFallbackTitle', () {
    test('returns first 4 words of short message', () {
      final title = ChatbotService.generateFallbackTitle(
        'Hello world this is a test',
      );

      expect(title, 'Hello world this is');
    });

    test('returns all words and preserves casing for 4 or fewer words', () {
      expect(
        ChatbotService.generateFallbackTitle('Hello World Foo Bar'),
        'Hello World Foo Bar',
      );
      expect(
        ChatbotService.generateFallbackTitle('one two three four'),
        'one two three four',
      );
    });

    test('returns single word for single word message', () {
      expect(ChatbotService.generateFallbackTitle('Hello'), 'Hello');
    });

    test('returns empty string for empty or whitespace-only messages', () {
      expect(ChatbotService.generateFallbackTitle(''), '');
      expect(ChatbotService.generateFallbackTitle('     '), '');
    });

    test('truncates long title to 30 characters with ellipsis', () {
      const longMessage =
          'Extraordinarily lengthy complicated sophisticated expressions';
      final title = ChatbotService.generateFallbackTitle(longMessage);

      expect(title.length, 30);
      expect(title.endsWith('...'), isTrue);
    });

    test('handles multiple spaces between words', () {
      final title = ChatbotService.generateFallbackTitle(
        'Hello   world   test   words   here',
      );

      expect(title, 'Hello world test words');
    });

    test('handles leading and trailing spaces', () {
      final title = ChatbotService.generateFallbackTitle('  Hello world  ');

      expect(title, 'Hello world');
    });

    test('returns short title unchanged when under 30 chars', () {
      const message = 'Hi there friend';
      final title = ChatbotService.generateFallbackTitle(message);

      expect(title, message);
      expect(title.length, lessThanOrEqualTo(30));
    });

    test('exactly at boundary does not truncate', () {
      final words = List.generate(4, (i) => 'a' * 6).join(' ');
      final title = ChatbotService.generateFallbackTitle(words);

      expect(title, words);
      expect(title.endsWith('...'), isFalse);
    });

    test('handles tab and newline separated words', () {
      final title = ChatbotService.generateFallbackTitle(
        'word1\tword2\nword3\tword4 word5',
      );
      expect(title, 'word1 word2 word3 word4');
    });

    test('handles very long single word', () {
      final longWord = 'a' * 100;
      final title = ChatbotService.generateFallbackTitle(longWord);
      expect(title.length, 30);
      expect(title.endsWith('...'), isTrue);
    });
  });

  group('ChatbotService.streamTitle processing', () {
    test('streams processed title from Genkit chunks', () async {
      final service = _createService(
        providerFactory: _FakeProviderFactory(
          chunks: [
            genkit.ModelResponseChunk(
              content: [genkit.TextPart(text: 'Title: Deep')],
            ),
            genkit.ModelResponseChunk(
              content: [genkit.TextPart(text: ' Focus')],
            ),
          ],
          response: _modelResponse(genkit.FinishReason.stop),
        ),
      );

      final titles = await service.streamTitle(_makeConfig(), 'hello').toList();

      expect(titles.last, 'Deep Focus');
    });

    test('strips wrapping double quotes via streamTitle', () async {
      final service = _createService(
        providerFactory: _FakeProviderFactory(
          chunks: [
            genkit.ModelResponseChunk(
              content: [genkit.TextPart(text: '"Deep Focus"')],
            ),
          ],
          response: _modelResponse(genkit.FinishReason.stop),
        ),
      );

      final titles = await service.streamTitle(_makeConfig(), 'hi').toList();

      expect(titles.last, 'Deep Focus');
    });

    test('strips wrapping single quotes via streamTitle', () async {
      // Apostrophe literal; prefer-single-quotes forces the escape.
      // ignore: avoid_escaping_inner_quotes
      const singleQuote = '\'';
      final service = _createService(
        providerFactory: _FakeProviderFactory(
          chunks: [
            genkit.ModelResponseChunk(
              content: [
                genkit.TextPart(text: '${singleQuote}Deep Focus$singleQuote'),
              ],
            ),
          ],
          response: _modelResponse(genkit.FinishReason.stop),
        ),
      );

      final titles = await service.streamTitle(_makeConfig(), 'hi').toList();

      expect(titles.last, 'Deep Focus');
    });

    test('falls back when title provider creation throws', () async {
      final service = _createService(
        providerFactory: _FakeProviderFactory(throwsOnCreateGenkit: true),
      );

      final titles = await service
          .streamTitle(_makeConfig(), 'hello world from failure')
          .toList();

      expect(titles, ['hello world from failure']);
    });

    test('falls back when title response contains an error', () async {
      final service = _createService(
        providerFactory: _FakeProviderFactory(
          response: genkit.ModelResponse(
            finishReason: genkit.FinishReason.failed,
            error: genkit.RuntimeError(message: 'failed'),
          ),
        ),
      );

      final titles = await service
          .streamTitle(_makeConfig(), 'hello world from error')
          .toList();

      expect(titles, ['hello world from error']);
    });

    test('strips double quotes from title', () {
      final stripped = _stripQuotes('"My Title"');
      expect(stripped, 'My Title');
    });

    test('strips single quotes from title', () {
      final quote = String.fromCharCode(39);
      final stripped = _stripQuotes('${quote}My Title$quote');
      expect(stripped, 'My Title');
    });

    test('does not strip mismatched quote characters', () {
      const mixedA = '"My Title\u0027';
      const mixedB = '\u0027My Title"';
      expect(_stripQuotes(mixedA), mixedA);
      expect(_stripQuotes(mixedB), mixedB);
    });

    test('strips Title: prefix', () {
      final stripped = _stripPrefixes('Title: My Conversation');
      expect(stripped, 'My Conversation');
    });

    test('strips Conversation: prefix', () {
      final stripped = _stripPrefixes('Conversation: My Topic');
      expect(stripped, 'My Topic');
    });

    test('truncates title over 50 chars', () {
      final longTitle = 'a' * 60;
      final processed = _processTitle(longTitle);
      expect(processed.length, 50);
      expect(processed.endsWith('...'), isTrue);
    });

    test('returns title unchanged when under 50 chars', () {
      const title = 'Short Title';
      final processed = _processTitle(title);
      expect(processed, title);
    });

    test('returns fallback for empty processed title', () {
      final fallback = ChatbotService.generateFallbackTitle('test message');
      expect(fallback, isNotEmpty);
    });
  });
}

String _stripQuotes(String title) {
  var processed = title.trim();
  // Mirror service helper: prefer-single-quotes forces escape here.
  // ignore: avoid_escaping_inner_quotes
  for (final quote in const ['"', '\'']) {
    if (processed.length > 1 &&
        processed.startsWith(quote) &&
        processed.endsWith(quote)) {
      processed = processed.withoutEdgeCharacters();
    }
  }

  return processed;
}

String _stripPrefixes(String title) {
  var processed = title.trim();
  if (processed.startsWith('Title:')) {
    processed = processed.replaceFirst('Title:', '').trim();
  }
  if (processed.startsWith('Conversation:')) {
    processed = processed.replaceFirst('Conversation:', '').trim();
  }

  return processed;
}

String _processTitle(String title) {
  var processed = title.trim();
  // Mirror service helper: prefer-single-quotes forces escape here.
  // ignore: avoid_escaping_inner_quotes
  for (final quote in const ['"', '\'']) {
    if (processed.length > 1 &&
        processed.startsWith(quote) &&
        processed.endsWith(quote)) {
      processed = processed.withoutEdgeCharacters();
    }
  }
  if (processed.startsWith('Title:')) {
    processed = processed.replaceFirst('Title:', '').trim();
  }
  if (processed.startsWith('Conversation:')) {
    processed = processed.replaceFirst('Conversation:', '').trim();
  }

  return processed.truncateCharacters(50);
}

ChatbotService _createService({ProviderFactory? providerFactory}) {
  return ChatbotService(
    serviceConnectionRepository: const _FakeServiceConnectionRepository(),
    authorizeModelSharing: _allowAllConsent().authorizeModel,
    providerFactory: providerFactory,
  );
}

ChatSharingConsent _allowAllConsent() => _AllowAllConsent();

class _AllowAllConsent extends ChatSharingConsent {
  new() : super(prompt: (_) async => true);

  @override
  Future<bool> authorize(
    ChatSharingDestination destination, {
    required bool interactive,
  }) => Future.syncValue(true);
}

WorkspaceModelSelectionWithConnectionEntity _makeConfig({
  ModelProvidersType type = ModelProvidersType.openai,
  String modelId = 'model',
  bool supportsReasoning = false,
  List<ReasoningOption> reasoningOptions = const [],
}) {
  return WorkspaceModelSelectionWithConnectionEntity(
    workspaceModelSelection: WorkspaceModelSelectionEntity(
      id: 'selection-1',
      modelId: modelId,
      createdAt: DateTime(2025),
      updatedAt: DateTime(2025),
      modelConnectionId: 'connection-1',
      supportsReasoning: supportsReasoning,
      reasoningOptions: reasoningOptions,
    ),
    modelConnection: ModelConnectionEntity(
      id: 'connection-1',
      name: 'Test Connection',
      modelId: modelId,
      createdAt: DateTime(2025),
      updatedAt: DateTime(2025),
      workspaceId: 'workspace-1',
      hasKey: true,
    ),
    modelsProvider: ApiModelProviderEntity(
      id: 'provider-1',
      name: 'Test Provider',
      type: type,
    ),
  );
}

genkit.ModelResponse _modelResponse(genkit.FinishReason finishReason) {
  return genkit.ModelResponse(
    message: genkit.Message(role: genkit.Role.model, content: const []),
    finishReason: finishReason,
  );
}

class _FakeProviderFactory extends ProviderFactory {
  new({
    this.chunks = const [],
    genkit.ModelResponse? response,
    this.onRequest,
    this.throwsOnGenerate = false,
    this.generateError,
    this.throwsOnCreateGenkit = false,
  }) : response = response ?? _modelResponse(genkit.FinishReason.stop),
       super(
         serviceConnectionRepository: const _FakeServiceConnectionRepository(),
       );

  final List<genkit.ModelResponseChunk> chunks;
  final genkit.ModelResponse response;
  final void Function(genkit.ModelRequest request)? onRequest;
  final bool throwsOnGenerate;
  final Object? generateError;
  final bool throwsOnCreateGenkit;
  int creations = 0;

  @override
  Future<genkit.Genkit> createGenkit(
    WorkspaceModelSelectionWithConnectionEntity config, {
    String? sessionId,
    ReasoningConfiguration? reasoningConfiguration,
    List<AgentTranscriptContextEntry> transcriptContextEntries = const [],
  }) async {
    creations++;
    if (throwsOnCreateGenkit) throw Exception('failed to create Genkit');
    return genkit.Genkit(isDevEnv: false)..defineModel(
      name: 'test/model',
      fn: (input, context) async {
        onRequest?.call(input);
        final error = generateError;
        if (error != null) throw error;
        if (throwsOnGenerate) {
          throw Exception('failed');
        }
        chunks.forEach(context.sendChunk);

        return response;
      },
    );
  }

  @override
  genkit.ModelRef<Object?> getModelReference(
    WorkspaceModelSelectionWithConnectionEntity config,
  ) {
    return genkit.modelRef<Object?>('test/model');
  }
}

class const _FakeServiceConnectionRepository()
    implements ServiceConnectionRepository {
  @override
  Future<ServiceConnectionSecret> readSecret(String id) async {
    return const ServiceConnectionSecretApiKey(apiKey: 'test-api-key');
  }

  @override
  Never noSuchMethod(Invocation invocation) => throw UnimplementedError();
}
