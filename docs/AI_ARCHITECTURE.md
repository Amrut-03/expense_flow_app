# ExpenseFlow — AI Architecture

This document describes the on-device AI stack of ExpenseFlow: chunk
generation, embeddings, hybrid retrieval, the LLM chat pipeline, the
low-memory fallback, and AI safety. Nothing in this pipeline leaves the
phone: embeddings, retrieval and generation all run locally.

**Models in use**

| Role | Model | Runtime |
|---|---|---|
| Embeddings | `sentence-transformers/all-MiniLM-L6-v2` (384-dim), bundled in `assets/models/minilm/` | `tflite_flutter` |
| Generation | `Qwen2.5-0.5B-Instruct` (q8, MediaPipe `.task`, 1280-token KV cache), downloaded from HuggingFace on first use | `flutter_gemma` + `flutter_gemma_mediapipe` |

The generation backend sits behind the `GemmaManager` interface (named after
the `flutter_gemma` runtime). Any MediaPipe `.task` model the runtime supports
(Gemma, Qwen, …) can be swapped in by changing `GemmaModelConfig` in
`lib/core/di/injection_container.dart`. Qwen2.5-0.5B is the default because it
is small enough (~0.5 GB) to download and run on mid-range phones.

---

## 1. Architecture

The AI feature lives under `lib/features/ai/` and follows the project-wide
**feature-first clean architecture**:

```
┌─────────────────────────────────────────────────────────────┐
│  Presentation  ChatScreen · ChatBloc · AnswerChartView       │
├─────────────────────────────────────────────────────────────┤
│  Domain        entities · repository contracts · use cases   │
│                pure services (retrieval, chat, answer,       │
│                safety, chunk generators)                     │
├─────────────────────────────────────────────────────────────┤
│  Data          Hive models · datasources · repository impls  │
│                TFLite MiniLM · flutter_gemma · device_info   │
└─────────────────────────────────────────────────────────────┘
```

Dependencies point **inward**: `data → domain`, `presentation → domain`.
The domain layer has no Flutter, Hive, or TFLite imports.

### Dependency inversion in practice

| Domain abstraction | Data implementation |
|---|---|
| `EmbeddingRepository` | `EmbeddingRepositoryImpl` |
| `EmbeddingChunkRepository` | `EmbeddingChunkRepositoryImpl` |
| `EmbeddingModel` | `TfliteMiniLmEmbeddingModel` |
| `EmbeddingTokenizer` | `MiniLmWordPieceTokenizer` |
| `GemmaManager` | `GemmaManagerImpl` |
| `DeviceCapability` | `DeviceInfoCapability` |
| `AiSafetyPolicy` | `RuleBasedAiSafetyPolicy` |
| `RetrievalService` | `HybridRetrievalService` (→ `VectorRetrievalService` + `LexicalRetrievalService`) |
| `AnswerStrategy` | `AdaptiveAnswerStrategy` (→ `GemmaAnswerStrategy` / `TemplateAnswerStrategy`) |

Everything is wired through **get_it** (`lib/core/di/injection_container.dart`).
Repositories, data sources, use cases, and services are lazy singletons;
Blocs are factories.

### Two independent backends

1. **Embedding backend**: TensorFlow Lite running MiniLM. Produces dense
   vectors for text.
2. **Generation backend**: `flutter_gemma` running a small chat LLM.
   Produces token streams.

Retrieval needs neither: if the embedding model fails, lexical retrieval
carries on alone, and if the LLM can't run, lite mode answers from the
retrieved facts.

---

## 2. Folder structure

```
lib/features/ai/
├── domain/
│   ├── entities/          # EmbeddingChunk, RetrievedChunk, ChatTurn,
│   │                      # AnswerChart, SafetyVerdict, UnsafeTopic, …
│   ├── repositories/      # EmbeddingRepository, EmbeddingChunkRepository
│   ├── services/
│   │   ├── chunk_generators/   # text summaries per entity type
│   │   ├── embedding/          # model + tokenizer contracts, facade
│   │   ├── retrieval/          # cosine, top-k, VectorIndex(+Cache),
│   │   │                       # lexical, vector, hybrid (RRF)
│   │   ├── chat/               # prompt builder contract + RAG impl
│   │   ├── answer/             # AnswerStrategy family, DeviceCapability
│   │   ├── gemma/              # GemmaManager contract
│   │   ├── safety/             # AiSafetyPolicy + rule-based impl
│   │   └── answer_chart_planner.dart
│   └── usecases/          # AskQuestion, EmbedPendingChunks, EmbedQuery,
│                          # GenerateEmbedding, RegenerateTransactionChunks,
│                          # BuildAnswerChart
├── data/
│   ├── models/            # EmbeddingChunkModel (Hive) + minilm/
│   ├── gemma/             # GemmaModelConfig, GemmaManagerImpl
│   ├── device/            # DeviceInfoCapability (RAM via device_info_plus)
│   ├── datasources/local/ # Hive chunk box, model asset loader
│   └── repositories/
└── presentation/          # ChatScreen, ChatBloc, AnswerChartView

assets/models/minilm/      # model.tflite, vocab.txt, tokenizer files
test/features/ai/          # answer strategy, safety, cosine, vector index,
                           # chart planner, summary pruning
```

---

## 3. Data flow

### 3.1 Indexing flow (writing)

```
Expense / Budget / Goal / Subscription changes
        │
        ▼
RegenerateTransactionChunksUseCase / RefreshSummariesUseCase
        │  (feature entities → neutral ChunkInput DTOs)
        ▼
ChunkGenerators ──► EmbeddingChunk(text, chunkType, sourceId,
                        needsEmbedding = true)
        │
        ▼
EmbeddingChunkRepository.saveChunk ──► encrypted Hive box (ai_embeddings)
        │
        ▼
EmbedPendingChunksUseCase (background, BackgroundSummaryRefreshService)
        │  for each needsEmbedding chunk:
        ▼
WordPiece tokenize (128 tokens) → MiniLM TFLite → mean-pool → L2-normalise
        │
        ▼
EmbeddingChunkRepository.saveEmbedding(id, vector)  (needsEmbedding → false)
```

Per-chunk failures are recorded and retried on the next pass.

### 3.2 Query flow (reading)

```
User question  (ChatBloc → AskQuestionUseCase)
   │
   ├─ 1. AiSafetyPolicy.assess()      rejected? → canned template, stop
   ├─ 2. directAnswer (affordability) "Can I afford X?" → computed from
   │                                  budgets/goals, no LLM, stop
   ├─ 3. HybridRetrievalService.retrieve()
   │        ├─ VectorRetrievalService  (embed query → VectorIndexCache)
   │        ├─ LexicalRetrievalService (IDF coverage + recency boost)
   │        └─ weighted Reciprocal Rank Fusion → top 8
   └─ 4. AdaptiveAnswerStrategy
            ├─ RAM ≥ 3000 MB → GemmaAnswerStrategy
            │     RagChatPromptBuilder → GemmaManager → Stream<String>
            └─ low RAM, or LLM fails before first token
                  → TemplateAnswerStrategy ("lite mode")
```

Tokens stream back to `ChatBloc`; `BuildAnswerChartUseCase` can attach a
chart to the answer when the question is numeric.

---

## 4. Embeddings

1. **Tokenization**: `MiniLmWordPieceTokenizer` (pure Dart), vocabulary
   from `vocab.txt`, `[CLS] … [SEP]`, unknown → `[UNK]`, padded with `[PAD]`
   to `maxSequenceLength = 128`. Output: `EncodedSequence`
   (`inputIds`, `attentionMask`, `tokenTypeIds`).
2. **Inference**: `TfliteMiniLmEmbeddingModel` loads the graph with
   `Interpreter.fromBuffer` and runs `runForMultipleInputs` with
   `input_ids` and `attention_mask` (`[1, 128]` INT32).
3. **Post-processing**: if the graph outputs hidden states
   (`[1, 128, 384]`) they are mean-pooled over non-padded positions; the
   vector is then L2-normalised (standard sentence-transformers
   post-processing). Output: 384 floats.

Initialisation is lazy and idempotent.

---

## 5. Retrieval

### Hybrid retrieval (`HybridRetrievalService`)

Weighted **Reciprocal Rank Fusion**:

```
score(chunk) = Σ weightᵢ / (k + rankᵢ(chunk)),   k = 60
```

* Rank fusion sidesteps incompatible score scales (cosine vs IDF coverage).
* Vectors catch paraphrases ("eating out" → Food); lexical matching nails
  exact names the small MiniLM blurs ("Zepto", "Rapido", "80C").
* Each side returns `topK × 3` candidates so a chunk ranked moderately by
  both can still surface.
* Results are keyed by `chunkType | sourceId` (dedup); ties broken by
  `updatedAt`.
* **Graceful degradation**: if the vector side throws (model missing,
  chunks not embedded yet) the lexical ranking is used alone; if neither
  side matches, the most recent chunks are returned.

### Vector index (`VectorIndex`, `VectorIndexCache`)

* Vectors are **int8 scalar-quantised** (4× smaller than float32).
* < 512 chunks: exact brute force. ≥ 2,000 chunks: **IVF** with spherical
  k-means (k = √n, 16–1024 lists), probing 15% of lists (min 4).
* The top 64 approximate candidates are **re-scored exactly** against the
  float embeddings, so final similarities are exact
  (recall@5 ≥ 0.95 in `vector_index_test.dart`).
* `VectorIndexCache` keeps a per-chunk stamp. Unchanged store → search the
  index. Changed chunks → search the stale index, drop changed/removed hits
  and score changed chunks exactly; large rebuilds run in a background
  isolate and are swapped in when ready.

### Cosine similarity

`a·b / (‖a‖‖b‖)`, single pass with no allocation; `0.0` for empty or zero
vectors; throws on length mismatch.

---

## 6. Generation

### Prompt (`RagChatPromptBuilder`)

* System instruction passed as the model's **system message**: answer only
  from the context, say "I don't know" otherwise, always address the user
  in the second person ("you spent"), with few-shot examples.
* Context capped at `maxContextLength = 6000` characters, plus the last
  6 chat turns for follow-up questions.

### Runtime (`GemmaManagerImpl`)

* `FlutterGemma.initialize(inferenceEngines: [MediaPipeEngine()])`.
* If no model is installed, the default model URL is downloaded on first
  use (`installModel(...).fromNetwork(url).install()`).
* `createChat(systemInstruction)` → `addQueryChunk` →
  `generateChatResponseAsync()`, mapping `TextResponse` tokens to a stream.
* A **generation lock** serialises calls: the engine runs one session at a
  time, so the chat and the weekly digest never generate concurrently. The
  lock is released when the stream completes or is cancelled.

### Low-memory fallback (`AdaptiveAnswerStrategy`, Strategy pattern)

* `DeviceInfoCapability` reads physical RAM via `device_info_plus`.
* < 3000 MB → `TemplateAnswerStrategy` ("lite mode"): bullet list of the
  most relevant retrieved facts, instant and zero RAM cost.
* Unknown RAM → try the LLM.
* If the LLM fails **before emitting a token** (model missing, OOM, engine
  error) → fall back to lite mode. If it fails mid-answer the error is
  surfaced, since the user has already seen part of the answer.

### Safety (gate before everything)

`RuleBasedAiSafetyPolicy` rejects investment, tax, loan and medical advice
via case-insensitive keyword matching and returns a canned template, so
unsafe questions never reach retrieval or the LLM.

---

## 7. Performance considerations

**Already in place**

* Lazy, idempotent model/tokenizer init; singleton services.
* Token streaming, so the UI renders progressively.
* Pure, synchronous domain services (generators, cosine, ranking).
* Bounded inputs: 128 tokens per embedding, 6000-char context, 6 history turns.
* Quantised + IVF vector index with isolate rebuilds.
* Chunk regeneration and embedding run off the UI path
  (`BackgroundSummaryRefreshService`).

**Known costs / next steps**

* **Embedding inference runs on the calling isolate**: move
  `EmbedPendingChunksUseCase` to a background isolate.
* **Context vs KV cache**: the 6000-char context (~1.5k tokens) can exceed
  the model's 1280-token KV cache; cap by tokens rather than characters.
* **Cold start**: the first embedding loads the model (1–2 s on low-end
  devices); the first chat may trigger a ~0.5 GB model download, so add an
  explicit download/progress UI.
* **Hive reads**: `getAllChunks()` materialises the whole box per query.
* **Storage**: vectors are stored as `List<double>` in Hive; quantisation
  happens in memory.

---

## 8. Future improvements

* Background-isolate embedding and a scheduled refresh (`workmanager`).
* Token-aware context packing; cross-encoder reranking.
* Settings UI to choose or download the model (e.g. a larger Gemma model on
  high-RAM devices).
* Localise safety templates and lite-mode copy (ARB).
* Per-stage latency metrics.

---

## Appendix — Key references

| Concern | File |
|---|---|
| Pipeline entry point | `lib/features/ai/domain/usecases/ask_question_usecase.dart` |
| Answer strategies | `lib/features/ai/domain/services/answer/answer_strategy.dart` |
| Hybrid retrieval | `lib/features/ai/domain/services/retrieval/hybrid_retrieval_service.dart` |
| Vector index | `lib/features/ai/domain/services/retrieval/vector_index.dart` |
| LLM runtime | `lib/features/ai/data/gemma/gemma_manager_impl.dart` |
| Indexing trigger | `lib/features/expense/domain/usecases/summary_refresh/*.dart` |
| Background refresh | `lib/core/background/background_summary_refresh_service.dart` |
| DI registration / model config | `lib/core/di/injection_container.dart` |
| Tests | `test/features/ai/` |
