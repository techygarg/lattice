# Design-First Methodology Detail

Expanded ref for 5-level progressive design methodology. Use for notation guide, interface patterns, understand good vs poor output each level.

## Good vs Poor Output by Level

### Level 1: Capabilities

**Good** -- scoped, user-facing, no implementation detail:
1. Users receive email notifications when their order ships
2. Users can view notification history in their account
3. Failed deliveries are retried automatically

**Poor** -- leaks implementation detail or scope creeps:
1. A NotificationService class sends emails via SendGrid
2. A Redis-backed queue handles retry with exponential backoff
3. Users can configure notification preferences (SMS, email, push)
4. Analytics dashboard tracks delivery rates

Poor version names tech (Level 2+), describes internal mechanisms (Level 3+), adds features not requested (scope creep).

### Level 2: Components

**Good** -- named building blocks with single responsibilities:
- **NotificationHandler**: Receives notification requests, validates payload, queues for delivery
- **EmailDeliveryWorker**: Processes queued notifications, sends via configured provider, re-enqueues failures
- **DeliveryTracker**: Records delivery status, surfaces history for user queries
- *Integration point*: existing job queue -- wrapped by NotificationHandler's `DeliveryQueue` contract (enqueue, and re-enqueue for retries); EmailDeliveryWorker consumes it

**Poor** -- includes interaction patterns or implementation:
- **NotificationHandler**: Receives requests, validates payload, *calls EmailDeliveryWorker.send()*, *stores result in DeliveryTracker database*

Poor version describes how components talk (Level 3) and how store data (Level 5).

### Level 3: Interactions

**Good** -- what passes between components, not how:
1. Controller → NotificationHandler: `NotificationRequest` (recipient, template, variables)
2. NotificationHandler → Queue: `DeliveryJob` (provider, recipient, rendered content)
3. Queue → EmailDeliveryWorker: `DeliveryJob`
4. EmailDeliveryWorker → DeliveryTracker: `DeliveryResult` (status, timestamp, error if failed)
5. EmailDeliveryWorker → Queue: failed `DeliveryJob` re-enqueued (retry)
6. Controller → DeliveryTracker: history query (recipient) → list of `DeliveryResult`

**Poor** -- includes method signatures or implementation:
1. Controller calls `handler.processNotification(req: NotificationRequest): Promise<void>`
2. Handler calls `queue.add('email', job, { attempts: 3, backoff: { type: 'exponential' } })`

Poor version defines function signatures (Level 4) and config detail (Level 5).

### Level 4: Contracts

**Good** -- typed interfaces, no function bodies; every Level 3 payload gets a type and every Level 3 interaction an interface, nothing more:
```typescript
// Level 3 payloads
interface NotificationRequest {
  recipient: string;
  template: string;
  variables: Record<string, string>;
}

interface DeliveryJob {
  provider: string;
  recipient: string;
  renderedContent: string;
}

interface DeliveryResult {
  status: 'sent' | 'failed' | 'pending';
  timestamp: Date;
  error?: string;
}

// Level 3 interactions
interface NotificationHandler {                          // 1. Controller → NotificationHandler
  handle(request: NotificationRequest): Promise<void>;
}

interface DeliveryQueue {                                // 2–3, 5. owned by NotificationHandler; EmailDeliveryWorker consumes and re-enqueues
  enqueue(job: DeliveryJob): Promise<void>;
  subscribe(consumer: (job: DeliveryJob) => Promise<void>): void;
}

interface DeliveryTracker {                              // 4, 6. owned by DeliveryTracker
  record(result: DeliveryResult): Promise<void>;
  history(recipient: string): Promise<DeliveryResult[]>;
}
```

**Poor** -- includes implementation logic:
```typescript
interface DeliveryTracker {
  record(result: DeliveryResult): Promise<void>;
}

// Implementation
class PostgresDeliveryTracker implements DeliveryTracker {
  async record(result: DeliveryResult): Promise<void> {
    await db.insert('deliveries', { status: result.status, at: result.timestamp });
  }
}
```

Poor version includes class body -- belongs Level 5.

## Sequence Diagram Notation

For Level 3 interactions, use ASCII or Mermaid. Both acceptable; choose whichever clearer for specific design.

**ASCII notation**:
```
Controller  →  Handler  →  Queue  →  Worker  →  Tracker
   |              |           |          |          |
   |--request---->|           |          |          |
   |              |--job----->|          |          |
   |              |           |--job---->|          |
   |              |           |          |--result->|
   |              |           |<--retry--|          |
   |--history query-------------------------------->|
   |<--DeliveryResult[]-----------------------------|
```

**Mermaid notation**:
```mermaid
sequenceDiagram
    Controller->>Handler: NotificationRequest
    Handler->>Queue: DeliveryJob
    Queue->>Worker: DeliveryJob
    Worker->>Tracker: DeliveryResult
    Worker->>Queue: DeliveryJob (retry)
    Controller->>Tracker: history query (recipient)
    Tracker-->>Controller: DeliveryResult[]
```

Label each arrow with data that passes -- not method name, not implementation detail. Focus *what* moves between components.

## Interface Definition Patterns

Level 4, contracts should be:

- **Minimal**: Only interfaces needed formalize agreed interactions. No utility types, no helper interfaces.
- **Self-documenting**: Type names and method names make purpose obvious without comments.
- **Aligned with Level 3**: Every interaction from Level 3 has corresponding interface or type. No new interactions appear Level 4.
- **Language-appropriate**: Use project's language conventions. TypeScript interfaces for TS projects, Python protocols/ABCs for Python, Go interfaces for Go.