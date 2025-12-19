# Authentication & Authorization Plan

## Overview

This document outlines the authentication and authorization strategy for the enterprise kanban board application, including JWT-based authentication, role-based access control (RBAC), and security best practices.

## Authentication Strategy

### JWT-Based Authentication

The application uses JSON Web Tokens (JWT) for stateless authentication with a refresh token mechanism for enhanced security.

#### Token Structure

**Access Token (Short-lived: 1 hour)**
```json
{
  "header": {
    "alg": "RS256",
    "typ": "JWT"
  },
  "payload": {
    "sub": "user-uuid",
    "email": "user@example.com",
    "organizationId": "org-uuid",
    "role": "member",
    "iat": 1642252800,
    "exp": 1642256400,
    "type": "access"
  }
}
```

**Refresh Token (Long-lived: 7 days)**
```json
{
  "header": {
    "alg": "RS256",
    "typ": "JWT"
  },
  "payload": {
    "sub": "user-uuid",
    "tokenId": "refresh-token-uuid",
    "iat": 1642252800,
    "exp": 1642857600,
    "type": "refresh"
  }
}
```

#### Token Signing

- **Algorithm**: RS256 (RSA with SHA-256)
- **Key Management**: Private/public key pair stored securely
- **Key Rotation**: Quarterly rotation with grace period

### Authentication Flow

```mermaid
sequenceDiagram
    participant Client
    participant API
    participant DB
    participant Redis

    Client->>API: POST /auth/login (email, password)
    API->>DB: Verify credentials
    DB-->>API: User data
    API->>API: Generate access & refresh tokens
    API->>Redis: Store refresh token
    API-->>Client: Return tokens + user data
    
    Note over Client,API: Subsequent requests
    Client->>API: Request with access token
    API->>API: Verify access token
    API-->>Client: Response
    
    Note over Client,API: Token refresh
    Client->>API: POST /auth/refresh (refresh token)
    API->>Redis: Verify refresh token
    Redis-->>API: Token valid
    API->>API: Generate new tokens
    API->>Redis: Store new refresh token
    API->>Redis: Invalidate old refresh token
    API-->>Client: Return new tokens
```

### Password Security

#### Hashing Algorithm
- **Algorithm**: BCrypt
- **Cost Factor**: 12 (adjustable based on hardware)
- **Salt**: Automatically generated per password

#### Password Requirements
- Minimum 8 characters
- At least one uppercase letter
- At least one lowercase letter
- At least one number
- At least one special character
- Not in common password list

#### Password Reset Flow

```mermaid
sequenceDiagram
    participant User
    participant Client
    participant API
    participant Email
    participant DB

    User->>Client: Request password reset
    Client->>API: POST /auth/forgot-password (email)
    API->>DB: Generate reset token
    API->>Email: Send reset link
    Email-->>User: Reset email
    User->>Client: Click reset link
    Client->>API: POST /auth/reset-password (token, new password)
    API->>DB: Verify token & update password
    API-->>Client: Success response
```

### Session Management

#### Redis-Based Session Store

```javascript
// Session data structure in Redis
{
  "userId": "uuid",
  "organizationId": "uuid",
  "refreshTokenId": "uuid",
  "deviceInfo": {
    "userAgent": "...",
    "ip": "192.168.1.1"
  },
  "createdAt": "2024-01-15T10:30:00Z",
  "lastActivity": "2024-01-15T11:45:00Z"
}
```

#### Session Features
- **Multiple devices**: Users can be logged in on multiple devices
- **Session listing**: Users can view active sessions
- **Remote logout**: Users can terminate specific sessions
- **Automatic cleanup**: Expired sessions removed automatically

### Token Refresh Strategy

1. **Automatic refresh**: Client refreshes token 5 minutes before expiry
2. **Sliding window**: Refresh token extends on use (up to max lifetime)
3. **Token rotation**: New refresh token issued on each refresh
4. **Revocation**: Old refresh tokens invalidated immediately

## Authorization Strategy

### Role-Based Access Control (RBAC)

The application implements a hierarchical RBAC system with organization-level and board-level roles.

### Role Hierarchy

```mermaid
graph TD
    A[Super Admin] --> B[Organization Admin]
    B --> C[Board Admin]
    C --> D[Board Member]
    D --> E[Board Viewer]
```

### Organization-Level Roles

#### 1. Super Admin
**Scope**: System-wide access (for platform administrators)

**Permissions**:
- Manage all organizations
- Access all boards and data
- System configuration
- User management across organizations
- Audit log access

#### 2. Organization Admin
**Scope**: Organization-wide access

**Permissions**:
- Manage organization settings
- Create/delete boards
- Manage organization users
- Assign board roles
- View organization analytics
- Access all organization boards

#### 3. Member
**Scope**: Limited to assigned boards

**Permissions**:
- Access assigned boards
- Create personal boards
- Update own profile
- Receive notifications

### Board-Level Roles

#### 1. Board Admin
**Permissions**:
- Full board control
- Manage board settings
- Add/remove board members
- Assign board roles
- Create/edit/delete columns
- Create/edit/delete cards
- Archive/restore board
- View board analytics

#### 2. Board Member
**Permissions**:
- View board
- Create cards
- Edit own cards
- Comment on cards
- Upload attachments
- Assign self to cards
- Move cards between columns

#### 3. Board Viewer
**Permissions**:
- View board (read-only)
- View cards and comments
- Export board data
- No edit permissions

### Permission Matrix

| Action | Super Admin | Org Admin | Board Admin | Board Member | Board Viewer |
|--------|-------------|-----------|-------------|--------------|--------------|
| Create organization | ✓ | ✗ | ✗ | ✗ | ✗ |
| Manage organization | ✓ | ✓ | ✗ | ✗ | ✗ |
| Create board | ✓ | ✓ | ✗ | ✗ | ✗ |
| Delete board | ✓ | ✓ | ✓ | ✗ | ✗ |
| Manage board settings | ✓ | ✓ | ✓ | ✗ | ✗ |
| Add board members | ✓ | ✓ | ✓ | ✗ | ✗ |
| Create columns | ✓ | ✓ | ✓ | ✗ | ✗ |
| Create cards | ✓ | ✓ | ✓ | ✓ | ✗ |
| Edit any card | ✓ | ✓ | ✓ | ✗ | ✗ |
| Edit own card | ✓ | ✓ | ✓ | ✓ | ✗ |
| Comment on cards | ✓ | ✓ | ✓ | ✓ | ✗ |
| View board | ✓ | ✓ | ✓ | ✓ | ✓ |

### Authorization Implementation

#### Quarkus Security Annotations

```java
@Path("/api/v1/boards")
@Authenticated
public class BoardResource {
    
    @GET
    @Path("/{boardId}")
    @RolesAllowed({"BOARD_VIEWER", "BOARD_MEMBER", "BOARD_ADMIN", "ORG_ADMIN", "SUPER_ADMIN"})
    public Response getBoard(@PathParam("boardId") UUID boardId) {
        // Implementation
    }
    
    @POST
    @RolesAllowed({"ORG_ADMIN", "SUPER_ADMIN"})
    public Response createBoard(BoardCreateRequest request) {
        // Implementation
    }
    
    @DELETE
    @Path("/{boardId}")
    @RolesAllowed({"BOARD_ADMIN", "ORG_ADMIN", "SUPER_ADMIN"})
    public Response deleteBoard(@PathParam("boardId") UUID boardId) {
        // Implementation
    }
}
```

#### Custom Authorization Logic

```java
public class BoardAuthorizationService {
    
    public boolean canAccessBoard(UUID userId, UUID boardId) {
        // Check organization membership
        if (!isOrganizationMember(userId, boardId)) {
            return false;
        }
        
        // Check board visibility
        Board board = boardRepository.findById(boardId);
        if (board.getVisibility() == Visibility.PUBLIC) {
            return true;
        }
        
        // Check board membership
        return hasBoardRole(userId, boardId);
    }
    
    public boolean canEditCard(UUID userId, UUID cardId) {
        Card card = cardRepository.findById(cardId);
        UserBoardRole role = getUserBoardRole(userId, card.getBoardId());
        
        // Board admins can edit any card
        if (role == UserBoardRole.ADMIN) {
            return true;
        }
        
        // Members can edit their own cards
        if (role == UserBoardRole.MEMBER && card.getCreatedBy().equals(userId)) {
            return true;
        }
        
        return false;
    }
}
```

### Resource-Level Permissions

#### Board Visibility Levels

1. **Private**: Only invited members can access
2. **Organization**: All organization members can view
3. **Public**: Anyone with the link can view (read-only)

#### Card-Level Permissions

- **Creator**: Can always edit/delete their own cards
- **Assignees**: Can update card status and add comments
- **Board members**: Can view and comment
- **Board admins**: Full control over all cards

## Security Best Practices

### 1. Input Validation

```java
@Valid
public class CardCreateRequest {
    @NotBlank(message = "Title is required")
    @Size(max = 500, message = "Title must not exceed 500 characters")
    private String title;
    
    @Size(max = 10000, message = "Description must not exceed 10000 characters")
    private String description;
    
    @Pattern(regexp = "^(low|medium|high|critical)$", message = "Invalid priority")
    private String priority;
}
```

### 2. SQL Injection Prevention

- Use parameterized queries (Panache handles this)
- Never concatenate user input into SQL
- Use ORM features for dynamic queries

```java
// Good
List<Card> cards = Card.find("board.id = ?1 and title like ?2", boardId, "%" + search + "%").list();

// Bad - Never do this
String query = "SELECT * FROM cards WHERE title = '" + userInput + "'";
```

### 3. XSS Prevention

- Sanitize user input on backend
- Use Content Security Policy headers
- Escape output in frontend

```java
public class SecurityUtils {
    public static String sanitizeHtml(String input) {
        return Jsoup.clean(input, Safelist.basic());
    }
}
```

### 4. CSRF Protection

- Use CSRF tokens for state-changing operations
- Validate Origin/Referer headers
- SameSite cookie attribute

```java
@ApplicationScoped
public class CsrfFilter implements ContainerRequestFilter {
    @Override
    public void filter(ContainerRequestContext requestContext) {
        if (isStateChangingMethod(requestContext.getMethod())) {
            validateCsrfToken(requestContext);
        }
    }
}
```

### 5. Rate Limiting

```java
@ApplicationScoped
public class RateLimitFilter implements ContainerRequestFilter {
    
    @Inject
    RedisClient redis;
    
    @Override
    public void filter(ContainerRequestContext ctx) {
        String userId = getUserId(ctx);
        String key = "rate_limit:" + userId + ":" + getEndpoint(ctx);
        
        Long requests = redis.incr(key);
        if (requests == 1) {
            redis.expire(key, 60); // 1 minute window
        }
        
        if (requests > getLimit(ctx)) {
            throw new RateLimitException("Too many requests");
        }
        
        // Add rate limit headers
        ctx.getHeaders().add("X-RateLimit-Limit", getLimit(ctx));
        ctx.getHeaders().add("X-RateLimit-Remaining", getLimit(ctx) - requests);
    }
}
```

### 6. Secure Headers

```java
@ApplicationScoped
public class SecurityHeadersFilter implements ContainerResponseFilter {
    @Override
    public void filter(ContainerRequestContext req, ContainerResponseContext res) {
        res.getHeaders().add("X-Content-Type-Options", "nosniff");
        res.getHeaders().add("X-Frame-Options", "DENY");
        res.getHeaders().add("X-XSS-Protection", "1; mode=block");
        res.getHeaders().add("Strict-Transport-Security", "max-age=31536000; includeSubDomains");
        res.getHeaders().add("Content-Security-Policy", "default-src 'self'");
    }
}
```

### 7. Audit Logging

```java
@ApplicationScoped
public class AuditLogger {
    
    @Inject
    ActivityLogRepository activityLogRepository;
    
    public void logAction(UUID userId, String action, UUID resourceId, Object oldValue, Object newValue) {
        ActivityLog log = new ActivityLog();
        log.setUserId(userId);
        log.setActionType(action);
        log.setResourceId(resourceId);
        log.setOldValue(toJson(oldValue));
        log.setNewValue(toJson(newValue));
        log.setIpAddress(getClientIp());
        log.setCreatedAt(Instant.now());
        
        activityLogRepository.persist(log);
    }
}
```

## Multi-Tenancy Isolation

### Organization Isolation

```java
@ApplicationScoped
public class TenantFilter implements ContainerRequestFilter {
    
    @Override
    public void filter(ContainerRequestContext ctx) {
        String token = extractToken(ctx);
        Claims claims = validateToken(token);
        
        UUID organizationId = UUID.fromString(claims.get("organizationId", String.class));
        
        // Set organization context for request
        TenantContext.setOrganizationId(organizationId);
    }
}

// Use in queries
@ApplicationScoped
public class BoardRepository {
    public List<Board> findAll() {
        UUID orgId = TenantContext.getOrganizationId();
        return Board.find("organizationId", orgId).list();
    }
}
```

### Database Row-Level Security

```sql
-- Enable RLS on boards table
ALTER TABLE boards ENABLE ROW LEVEL SECURITY;

-- Policy: Users can only access boards in their organization
CREATE POLICY board_organization_isolation ON boards
    FOR ALL
    USING (organization_id = current_setting('app.current_organization_id')::uuid);

-- Set organization context in connection
SET app.current_organization_id = 'org-uuid';
```

## OAuth2/OIDC Integration (Future)

### Planned Support

- **Google Workspace**: SSO for enterprise customers
- **Microsoft Azure AD**: Active Directory integration
- **SAML 2.0**: Enterprise SSO
- **LDAP**: On-premises directory integration

### OAuth2 Flow

```mermaid
sequenceDiagram
    participant User
    participant Client
    participant API
    participant OAuth Provider
    participant DB

    User->>Client: Click "Login with Google"
    Client->>API: GET /auth/oauth/google
    API-->>Client: Redirect to Google
    Client->>OAuth Provider: Authorization request
    OAuth Provider-->>User: Login prompt
    User->>OAuth Provider: Authenticate
    OAuth Provider-->>Client: Authorization code
    Client->>API: POST /auth/oauth/callback (code)
    API->>OAuth Provider: Exchange code for token
    OAuth Provider-->>API: Access token + user info
    API->>DB: Create/update user
    API->>API: Generate JWT tokens
    API-->>Client: Return tokens + user data
```

## API Key Authentication (Future)

For programmatic access and integrations:

```http
GET /api/v1/boards
Authorization: ApiKey sk_live_abc123...
```

**Features**:
- Scoped permissions
- Rate limiting per key
- Usage tracking
- Key rotation
- Expiration dates

## Security Monitoring

### Metrics to Track

1. **Failed login attempts**: Detect brute force attacks
2. **Token refresh rate**: Identify suspicious activity
3. **Permission denials**: Monitor authorization failures
4. **API usage patterns**: Detect anomalies
5. **Session duration**: Track unusual session lengths

### Alerting Rules

```yaml
alerts:
  - name: HighFailedLoginRate
    condition: failed_logins > 10 in 5 minutes
    action: Lock account temporarily
    
  - name: SuspiciousTokenRefresh
    condition: token_refresh > 100 in 1 hour
    action: Invalidate all tokens
    
  - name: UnauthorizedAccessAttempt
    condition: 403_errors > 50 in 10 minutes
    action: Alert security team
```

## Compliance Considerations

### GDPR Compliance

- **Right to access**: Users can export their data
- **Right to deletion**: Users can delete their accounts
- **Data portability**: Export in standard formats
- **Consent management**: Track user consents
- **Data minimization**: Collect only necessary data

### SOC 2 Compliance

- **Access controls**: RBAC implementation
- **Audit logging**: Comprehensive activity logs
- **Encryption**: Data in transit and at rest
- **Incident response**: Security incident procedures
- **Vendor management**: Third-party security reviews

## Security Checklist

### Development Phase
- [ ] Implement JWT authentication
- [ ] Set up BCrypt password hashing
- [ ] Create RBAC system
- [ ] Add input validation
- [ ] Implement rate limiting
- [ ] Add security headers
- [ ] Set up audit logging
- [ ] Implement CSRF protection
- [ ] Add XSS prevention
- [ ] Configure CORS properly

### Testing Phase
- [ ] Penetration testing
- [ ] Security code review
- [ ] Dependency vulnerability scan
- [ ] Authentication flow testing
- [ ] Authorization testing
- [ ] SQL injection testing
- [ ] XSS testing
- [ ] CSRF testing
- [ ] Rate limit testing
- [ ] Session management testing

### Deployment Phase
- [ ] Enable HTTPS/TLS
- [ ] Configure secure headers
- [ ] Set up WAF (Web Application Firewall)
- [ ] Enable DDoS protection
- [ ] Configure secrets management
- [ ] Set up security monitoring
- [ ] Enable audit logging
- [ ] Configure backup encryption
- [ ] Set up intrusion detection
- [ ] Document security procedures

## Incident Response Plan

### Security Incident Types

1. **Data breach**: Unauthorized access to data
2. **Account compromise**: User account taken over
3. **DDoS attack**: Service availability impact
4. **Vulnerability exploit**: Known vulnerability exploited
5. **Insider threat**: Malicious internal activity

### Response Procedure

1. **Detection**: Identify security incident
2. **Containment**: Limit damage and prevent spread
3. **Investigation**: Determine scope and impact
4. **Eradication**: Remove threat and vulnerabilities
5. **Recovery**: Restore normal operations
6. **Lessons learned**: Document and improve

### Contact Information

- **Security Team**: security@example.com
- **On-call Engineer**: +1-XXX-XXX-XXXX
- **Incident Commander**: [Name]
- **Legal Team**: legal@example.com

## Conclusion

This authentication and authorization plan provides:
- Secure JWT-based authentication
- Comprehensive RBAC system
- Multi-tenancy isolation
- Security best practices
- Compliance considerations
- Incident response procedures

The implementation ensures enterprise-grade security while maintaining usability and scalability.