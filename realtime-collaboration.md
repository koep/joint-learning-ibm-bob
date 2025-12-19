# Real-Time Collaboration Architecture

## Overview

This document outlines the real-time collaboration features for the enterprise kanban board application, enabling multiple users to work simultaneously on boards with live updates, presence awareness, and conflict resolution.

## Real-Time Features

### Core Capabilities

1. **Live Updates**: Instant synchronization of board changes
2. **User Presence**: See who's viewing/editing the board
3. **Cursor Tracking**: View other users' cursor positions
4. **Collaborative Editing**: Multiple users editing simultaneously
5. **Conflict Resolution**: Handle concurrent modifications
6. **Typing Indicators**: Show when users are typing comments
7. **Live Notifications**: Real-time in-app notifications

## Technology Stack

### WebSocket Implementation

**Backend**: Quarkus WebSockets
- Native WebSocket support
- Efficient binary protocol
- Automatic reconnection handling
- Room-based broadcasting

**Frontend**: Socket.io Client
- Automatic reconnection
- Fallback mechanisms
- Event-based communication
- Room management

### Message Broker: Redis Pub/Sub

**Purpose**:
- Coordinate messages across multiple server instances
- Maintain user presence information
- Cache real-time state
- Handle session management

## Architecture Overview

```mermaid
graph TB
    subgraph Client Layer
        C1[User 1 Browser]
        C2[User 2 Browser]
        C3[User 3 Browser]
    end
    
    subgraph Load Balancer
        LB[HAProxy/OpenShift Router]
    end
    
    subgraph WebSocket Servers
        WS1[WebSocket Server 1]
        WS2[WebSocket Server 2]
        WS3[WebSocket Server 3]
    end
    
    subgraph Message Broker
        REDIS[(Redis Pub/Sub)]
    end
    
    subgraph Database
        DB[(PostgreSQL)]
    end
    
    C1 -->|WSS| LB
    C2 -->|WSS| LB
    C3 -->|WSS| LB
    
    LB -->|Sticky Session| WS1
    LB -->|Sticky Session| WS2
    LB -->|Sticky Session| WS3
    
    WS1 <-->|Pub/Sub| REDIS
    WS2 <-->|Pub/Sub| REDIS
    WS3 <-->|Pub/Sub| REDIS
    
    WS1 -->|Persist| DB
    WS2 -->|Persist| DB
    WS3 -->|Persist| DB
```

## WebSocket Protocol

### Connection Establishment

```javascript
// Client-side connection
const socket = io('wss://kanban.example.com', {
  auth: {
    token: jwtToken
  },
  transports: ['websocket', 'polling'],
  reconnection: true,
  reconnectionDelay: 1000,
  reconnectionAttempts: 5
});

// Server-side authentication
@ServerEndpoint(
  value = "/ws",
  configurator = WebSocketAuthConfigurator.class
)
public class KanbanWebSocket {
    
    @OnOpen
    public void onOpen(Session session, @PathParam("token") String token) {
        // Validate JWT token
        Claims claims = jwtService.validateToken(token);
        UUID userId = UUID.fromString(claims.getSubject());
        
        // Store user session
        sessionManager.addSession(userId, session);
        
        // Send connection confirmation
        sendMessage(session, new ConnectionMessage("connected", userId));
    }
}
```

### Message Format

All WebSocket messages follow this structure:

```json
{
  "type": "event_type",
  "boardId": "uuid",
  "userId": "uuid",
  "timestamp": "2024-01-15T10:30:00Z",
  "data": {
    // Event-specific data
  }
}
```

## Event Types

### 1. Board Events

#### board.joined
User joins a board room

```json
{
  "type": "board.joined",
  "boardId": "uuid",
  "userId": "uuid",
  "timestamp": "2024-01-15T10:30:00Z",
  "data": {
    "user": {
      "id": "uuid",
      "name": "John Doe",
      "avatarUrl": "https://..."
    }
  }
}
```

#### board.left
User leaves a board room

```json
{
  "type": "board.left",
  "boardId": "uuid",
  "userId": "uuid",
  "timestamp": "2024-01-15T10:35:00Z",
  "data": {}
}
```

### 2. Card Events

#### card.created
New card created

```json
{
  "type": "card.created",
  "boardId": "uuid",
  "userId": "uuid",
  "timestamp": "2024-01-15T10:30:00Z",
  "data": {
    "card": {
      "id": "uuid",
      "columnId": "uuid",
      "title": "New task",
      "position": 0,
      "createdBy": {
        "id": "uuid",
        "name": "John Doe"
      }
    }
  }
}
```

#### card.updated
Card details updated

```json
{
  "type": "card.updated",
  "boardId": "uuid",
  "userId": "uuid",
  "timestamp": "2024-01-15T10:31:00Z",
  "data": {
    "cardId": "uuid",
    "changes": {
      "title": "Updated task title",
      "priority": "high"
    }
  }
}
```

#### card.moved
Card moved between columns

```json
{
  "type": "card.moved",
  "boardId": "uuid",
  "userId": "uuid",
  "timestamp": "2024-01-15T10:32:00Z",
  "data": {
    "cardId": "uuid",
    "fromColumnId": "uuid",
    "toColumnId": "uuid",
    "fromPosition": 2,
    "toPosition": 0,
    "movedBy": {
      "id": "uuid",
      "name": "John Doe"
    }
  }
}
```

#### card.deleted
Card deleted

```json
{
  "type": "card.deleted",
  "boardId": "uuid",
  "userId": "uuid",
  "timestamp": "2024-01-15T10:33:00Z",
  "data": {
    "cardId": "uuid"
  }
}
```

### 3. Column Events

#### column.created
New column created

```json
{
  "type": "column.created",
  "boardId": "uuid",
  "userId": "uuid",
  "timestamp": "2024-01-15T10:30:00Z",
  "data": {
    "column": {
      "id": "uuid",
      "name": "Testing",
      "position": 3
    }
  }
}
```

#### column.updated
Column updated

```json
{
  "type": "column.updated",
  "boardId": "uuid",
  "userId": "uuid",
  "timestamp": "2024-01-15T10:31:00Z",
  "data": {
    "columnId": "uuid",
    "changes": {
      "name": "QA Testing",
      "wipLimit": 5
    }
  }
}
```

#### column.reordered
Columns reordered

```json
{
  "type": "column.reordered",
  "boardId": "uuid",
  "userId": "uuid",
  "timestamp": "2024-01-15T10:32:00Z",
  "data": {
    "columnOrder": ["uuid1", "uuid2", "uuid3", "uuid4"]
  }
}
```

### 4. Comment Events

#### comment.created
New comment added

```json
{
  "type": "comment.created",
  "boardId": "uuid",
  "userId": "uuid",
  "timestamp": "2024-01-15T10:30:00Z",
  "data": {
    "cardId": "uuid",
    "comment": {
      "id": "uuid",
      "content": "Great work! @jane",
      "user": {
        "id": "uuid",
        "name": "John Doe",
        "avatarUrl": "https://..."
      },
      "mentions": ["jane-uuid"]
    }
  }
}
```

#### comment.typing
User is typing a comment

```json
{
  "type": "comment.typing",
  "boardId": "uuid",
  "userId": "uuid",
  "timestamp": "2024-01-15T10:30:00Z",
  "data": {
    "cardId": "uuid",
    "isTyping": true
  }
}
```

### 5. Presence Events

#### presence.update
User presence information

```json
{
  "type": "presence.update",
  "boardId": "uuid",
  "userId": "uuid",
  "timestamp": "2024-01-15T10:30:00Z",
  "data": {
    "status": "active",
    "currentCard": "uuid",
    "cursor": {
      "x": 450,
      "y": 300
    }
  }
}
```

#### presence.cursor
Cursor position update

```json
{
  "type": "presence.cursor",
  "boardId": "uuid",
  "userId": "uuid",
  "timestamp": "2024-01-15T10:30:00Z",
  "data": {
    "x": 450,
    "y": 300,
    "cardId": "uuid"
  }
}
```

## Room Management

### Board Rooms

Each board has its own WebSocket room for isolated communication.

```java
@ApplicationScoped
public class BoardRoomManager {
    
    private final Map<UUID, Set<Session>> boardRooms = new ConcurrentHashMap<>();
    
    public void joinBoard(UUID boardId, UUID userId, Session session) {
        // Add session to board room
        boardRooms.computeIfAbsent(boardId, k -> ConcurrentHashMap.newKeySet())
                  .add(session);
        
        // Store user metadata
        session.getUserProperties().put("userId", userId);
        session.getUserProperties().put("boardId", boardId);
        
        // Notify other users
        broadcastToBoard(boardId, new BoardJoinedEvent(userId), userId);
        
        // Send current presence to new user
        sendPresenceSnapshot(boardId, session);
    }
    
    public void leaveBoard(UUID boardId, UUID userId, Session session) {
        Set<Session> sessions = boardRooms.get(boardId);
        if (sessions != null) {
            sessions.remove(session);
            
            // Notify other users
            broadcastToBoard(boardId, new BoardLeftEvent(userId), userId);
        }
    }
    
    public void broadcastToBoard(UUID boardId, Object message, UUID excludeUserId) {
        Set<Session> sessions = boardRooms.get(boardId);
        if (sessions != null) {
            String json = toJson(message);
            sessions.stream()
                   .filter(s -> !excludeUserId.equals(s.getUserProperties().get("userId")))
                   .forEach(s -> sendMessage(s, json));
        }
    }
}
```

### Redis Pub/Sub for Multi-Instance

```java
@ApplicationScoped
public class RedisMessageBroker {
    
    @Inject
    RedisClient redis;
    
    @Inject
    BoardRoomManager roomManager;
    
    public void publishBoardEvent(UUID boardId, Object event) {
        String channel = "board:" + boardId;
        String message = toJson(event);
        redis.publish(channel, message);
    }
    
    @PostConstruct
    public void subscribeToChannels() {
        redis.subscribe("board:*", message -> {
            BoardEvent event = fromJson(message);
            roomManager.broadcastToBoard(event.getBoardId(), event, null);
        });
    }
}
```

## Presence Management

### User Presence Tracking

```java
@ApplicationScoped
public class PresenceManager {
    
    @Inject
    RedisClient redis;
    
    private static final int PRESENCE_TTL = 30; // seconds
    
    public void updatePresence(UUID boardId, UUID userId, PresenceData data) {
        String key = "presence:" + boardId + ":" + userId;
        redis.setex(key, PRESENCE_TTL, toJson(data));
        
        // Broadcast presence update
        broadcastPresenceUpdate(boardId, userId, data);
    }
    
    public List<PresenceData> getBoardPresence(UUID boardId) {
        String pattern = "presence:" + boardId + ":*";
        return redis.keys(pattern).stream()
                    .map(key -> redis.get(key))
                    .map(json -> fromJson(json, PresenceData.class))
                    .collect(Collectors.toList());
    }
    
    public void removePresence(UUID boardId, UUID userId) {
        String key = "presence:" + boardId + ":" + userId;
        redis.del(key);
    }
}
```

### Heartbeat Mechanism

```javascript
// Client-side heartbeat
setInterval(() => {
  socket.emit('presence.heartbeat', {
    boardId: currentBoardId,
    cursor: { x: mouseX, y: mouseY },
    currentCard: activeCardId
  });
}, 5000); // Every 5 seconds

// Server-side heartbeat handler
@OnMessage
public void onHeartbeat(Session session, String message) {
    HeartbeatMessage msg = parseMessage(message);
    UUID userId = (UUID) session.getUserProperties().get("userId");
    
    presenceManager.updatePresence(msg.getBoardId(), userId, msg.getData());
}
```

## Conflict Resolution

### Optimistic Locking

```java
@Entity
public class Card {
    @Id
    private UUID id;
    
    @Version
    private Long version;
    
    private String title;
    // ... other fields
}

@ApplicationScoped
public class CardService {
    
    public Card updateCard(UUID cardId, CardUpdateRequest request) {
        try {
            Card card = cardRepository.findById(cardId);
            card.setTitle(request.getTitle());
            card.setPriority(request.getPriority());
            
            cardRepository.persist(card);
            
            // Broadcast update
            broadcastCardUpdate(card);
            
            return card;
        } catch (OptimisticLockException e) {
            // Conflict detected - notify client
            throw new ConflictException("Card was modified by another user");
        }
    }
}
```

### Client-Side Conflict Handling

```javascript
// Optimistic UI update
function moveCard(cardId, toColumnId, position) {
  // Update UI immediately
  updateCardPositionInUI(cardId, toColumnId, position);
  
  // Send to server
  socket.emit('card.move', {
    cardId,
    toColumnId,
    position,
    version: card.version
  });
}

// Handle conflict
socket.on('card.conflict', (data) => {
  // Revert optimistic update
  revertCardPosition(data.cardId);
  
  // Show notification
  showNotification('Card was modified by another user. Refreshing...');
  
  // Fetch latest state
  fetchCard(data.cardId);
});
```

### Last-Write-Wins Strategy

For non-critical updates (e.g., cursor position), use last-write-wins:

```java
public void updateCursorPosition(UUID userId, UUID boardId, CursorPosition position) {
    // No version check - always accept latest position
    String key = "cursor:" + boardId + ":" + userId;
    redis.setex(key, 10, toJson(position));
    
    // Broadcast immediately
    broadcastCursorUpdate(boardId, userId, position);
}
```

## Performance Optimization

### Message Batching

```javascript
// Client-side batching
class MessageBatcher {
  constructor(socket, interval = 100) {
    this.socket = socket;
    this.interval = interval;
    this.queue = [];
    this.timer = null;
  }
  
  add(message) {
    this.queue.push(message);
    
    if (!this.timer) {
      this.timer = setTimeout(() => {
        this.flush();
      }, this.interval);
    }
  }
  
  flush() {
    if (this.queue.length > 0) {
      this.socket.emit('batch', this.queue);
      this.queue = [];
    }
    this.timer = null;
  }
}

// Batch cursor updates
const batcher = new MessageBatcher(socket);
document.addEventListener('mousemove', (e) => {
  batcher.add({
    type: 'presence.cursor',
    x: e.clientX,
    y: e.clientY
  });
});
```

### Selective Broadcasting

```java
public void broadcastCardUpdate(Card card, UUID excludeUserId) {
    // Only broadcast to users viewing this board
    Set<Session> sessions = boardRooms.get(card.getBoardId());
    
    if (sessions != null) {
        CardUpdateEvent event = new CardUpdateEvent(card);
        String json = toJson(event);
        
        sessions.stream()
               .filter(s -> !excludeUserId.equals(s.getUserProperties().get("userId")))
               .filter(s -> isUserInterestedInCard(s, card.getId()))
               .forEach(s -> sendMessage(s, json));
    }
}

private boolean isUserInterestedInCard(Session session, UUID cardId) {
    // Check if user has card open or is assigned to it
    UUID currentCard = (UUID) session.getUserProperties().get("currentCard");
    return cardId.equals(currentCard);
}
```

### Connection Pooling

```java
@ApplicationScoped
public class WebSocketConnectionPool {
    
    private static final int MAX_CONNECTIONS_PER_USER = 5;
    
    private final Map<UUID, List<Session>> userSessions = new ConcurrentHashMap<>();
    
    public void addSession(UUID userId, Session session) {
        List<Session> sessions = userSessions.computeIfAbsent(userId, k -> new ArrayList<>());
        
        // Limit connections per user
        if (sessions.size() >= MAX_CONNECTIONS_PER_USER) {
            // Close oldest session
            Session oldest = sessions.remove(0);
            closeSession(oldest, "Connection limit exceeded");
        }
        
        sessions.add(session);
    }
}
```

## Error Handling

### Connection Errors

```javascript
// Client-side error handling
socket.on('connect_error', (error) => {
  console.error('Connection error:', error);
  showNotification('Connection lost. Reconnecting...');
});

socket.on('reconnect', (attemptNumber) => {
  console.log('Reconnected after', attemptNumber, 'attempts');
  showNotification('Connection restored');
  
  // Rejoin board room
  socket.emit('board.join', { boardId: currentBoardId });
});

socket.on('reconnect_failed', () => {
  showNotification('Unable to reconnect. Please refresh the page.');
});
```

### Server-Side Error Handling

```java
@OnError
public void onError(Session session, Throwable error) {
    logger.error("WebSocket error", error);
    
    try {
        ErrorMessage msg = new ErrorMessage(
            "An error occurred",
            error.getMessage()
        );
        sendMessage(session, msg);
    } catch (Exception e) {
        logger.error("Failed to send error message", e);
    }
}

@OnClose
public void onClose(Session session, CloseReason reason) {
    UUID userId = (UUID) session.getUserProperties().get("userId");
    UUID boardId = (UUID) session.getUserProperties().get("boardId");
    
    if (userId != null && boardId != null) {
        boardRoomManager.leaveBoard(boardId, userId, session);
        presenceManager.removePresence(boardId, userId);
    }
    
    logger.info("WebSocket closed: {} - {}", userId, reason);
}
```

## Monitoring and Metrics

### Key Metrics

```java
@ApplicationScoped
public class WebSocketMetrics {
    
    @Inject
    MeterRegistry registry;
    
    private Counter messagesReceived;
    private Counter messagesSent;
    private Gauge activeConnections;
    private Timer messageProcessingTime;
    
    @PostConstruct
    public void init() {
        messagesReceived = registry.counter("websocket.messages.received");
        messagesSent = registry.counter("websocket.messages.sent");
        activeConnections = registry.gauge("websocket.connections.active", 
                                          connectionPool.getActiveCount());
        messageProcessingTime = registry.timer("websocket.message.processing");
    }
    
    public void recordMessageReceived() {
        messagesReceived.increment();
    }
    
    public void recordMessageSent() {
        messagesSent.increment();
    }
}
```

### Health Checks

```java
@ApplicationScoped
@Liveness
public class WebSocketHealthCheck implements HealthCheck {
    
    @Inject
    WebSocketConnectionPool connectionPool;
    
    @Override
    public HealthCheckResponse call() {
        int activeConnections = connectionPool.getActiveCount();
        boolean healthy = activeConnections < MAX_CONNECTIONS;
        
        return HealthCheckResponse.named("websocket")
                .status(healthy)
                .withData("activeConnections", activeConnections)
                .withData("maxConnections", MAX_CONNECTIONS)
                .build();
    }
}
```

## Testing Strategy

### Unit Tests

```java
@QuarkusTest
public class BoardRoomManagerTest {
    
    @Inject
    BoardRoomManager roomManager;
    
    @Test
    public void testJoinBoard() {
        UUID boardId = UUID.randomUUID();
        UUID userId = UUID.randomUUID();
        Session session = mock(Session.class);
        
        roomManager.joinBoard(boardId, userId, session);
        
        assertTrue(roomManager.isUserInBoard(boardId, userId));
    }
    
    @Test
    public void testBroadcastToBoard() {
        UUID boardId = UUID.randomUUID();
        Session session1 = mock(Session.class);
        Session session2 = mock(Session.class);
        
        roomManager.joinBoard(boardId, UUID.randomUUID(), session1);
        roomManager.joinBoard(boardId, UUID.randomUUID(), session2);
        
        TestMessage message = new TestMessage("test");
        roomManager.broadcastToBoard(boardId, message, null);
        
        verify(session1).getAsyncRemote();
        verify(session2).getAsyncRemote();
    }
}
```

### Integration Tests

```javascript
describe('WebSocket Integration', () => {
  let socket1, socket2;
  
  beforeEach(() => {
    socket1 = io('ws://localhost:8080', { auth: { token: token1 } });
    socket2 = io('ws://localhost:8080', { auth: { token: token2 } });
  });
  
  it('should broadcast card updates to other users', (done) => {
    const boardId = 'test-board-id';
    
    socket1.emit('board.join', { boardId });
    socket2.emit('board.join', { boardId });
    
    socket2.on('card.created', (data) => {
      expect(data.card.title).toBe('Test Card');
      done();
    });
    
    socket1.emit('card.create', {
      boardId,
      columnId: 'column-id',
      title: 'Test Card'
    });
  });
});
```

## Scalability Considerations

### Horizontal Scaling

- **Sticky sessions**: Route users to same server instance
- **Redis Pub/Sub**: Coordinate messages across instances
- **Stateless design**: No server-side session state
- **Load balancing**: Distribute connections evenly

### Vertical Scaling

- **Connection limits**: Set per-instance connection limits
- **Resource monitoring**: Track CPU, memory, network usage
- **Auto-scaling**: Scale based on connection count

### Performance Targets

- **Connection time**: < 500ms
- **Message latency**: < 100ms
- **Concurrent users per board**: 100+
- **Messages per second**: 1000+
- **Reconnection time**: < 2s

## Conclusion

This real-time collaboration architecture provides:
- Low-latency WebSocket communication
- Scalable multi-instance support
- Comprehensive presence tracking
- Robust conflict resolution
- Efficient message broadcasting
- Reliable error handling

The implementation ensures smooth real-time collaboration for enterprise teams while maintaining performance and reliability.