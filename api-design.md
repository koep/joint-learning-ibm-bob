# REST API Design

## Overview

This document defines the RESTful API endpoints for the enterprise kanban board application. The API follows REST principles, uses JSON for data exchange, and implements JWT-based authentication.

## Base URL

```
Production: https://kanban.example.com/api/v1
Development: http://localhost:8080/api/v1
```

## API Conventions

### HTTP Methods

- `GET`: Retrieve resources
- `POST`: Create new resources
- `PUT`: Update entire resources
- `PATCH`: Partial update of resources
- `DELETE`: Delete resources

### Response Format

All responses follow this structure:

**Success Response:**
```json
{
  "success": true,
  "data": { ... },
  "message": "Operation successful"
}
```

**Error Response:**
```json
{
  "success": false,
  "error": {
    "code": "ERROR_CODE",
    "message": "Human-readable error message",
    "details": { ... }
  }
}
```

### HTTP Status Codes

- `200 OK`: Successful GET, PUT, PATCH
- `201 Created`: Successful POST
- `204 No Content`: Successful DELETE
- `400 Bad Request`: Invalid request data
- `401 Unauthorized`: Missing or invalid authentication
- `403 Forbidden`: Insufficient permissions
- `404 Not Found`: Resource not found
- `409 Conflict`: Resource conflict (e.g., duplicate)
- `422 Unprocessable Entity`: Validation errors
- `429 Too Many Requests`: Rate limit exceeded
- `500 Internal Server Error`: Server error

### Pagination

List endpoints support pagination:

**Request:**
```
GET /api/v1/boards?page=1&size=20&sort=created_at:desc
```

**Response:**
```json
{
  "success": true,
  "data": {
    "items": [...],
    "pagination": {
      "page": 1,
      "size": 20,
      "total": 150,
      "totalPages": 8
    }
  }
}
```

### Filtering and Sorting

```
GET /api/v1/cards?board_id=uuid&status=active&assignee=uuid&sort=due_date:asc
```

### Authentication

All endpoints (except auth endpoints) require JWT token in header:

```
Authorization: Bearer <jwt_token>
```

## API Endpoints

## 1. Authentication & Authorization

### 1.1 Register User

```http
POST /api/v1/auth/register
```

**Request Body:**
```json
{
  "email": "user@example.com",
  "password": "SecurePass123!",
  "firstName": "John",
  "lastName": "Doe",
  "organizationName": "Acme Corp"
}
```

**Response (201):**
```json
{
  "success": true,
  "data": {
    "user": {
      "id": "uuid",
      "email": "user@example.com",
      "firstName": "John",
      "lastName": "Doe",
      "role": "org_admin"
    },
    "organization": {
      "id": "uuid",
      "name": "Acme Corp",
      "slug": "acme-corp"
    },
    "token": "jwt_token",
    "refreshToken": "refresh_token"
  }
}
```

### 1.2 Login

```http
POST /api/v1/auth/login
```

**Request Body:**
```json
{
  "email": "user@example.com",
  "password": "SecurePass123!"
}
```

**Response (200):**
```json
{
  "success": true,
  "data": {
    "user": {
      "id": "uuid",
      "email": "user@example.com",
      "firstName": "John",
      "lastName": "Doe",
      "role": "org_admin",
      "organizationId": "uuid"
    },
    "token": "jwt_token",
    "refreshToken": "refresh_token",
    "expiresIn": 3600
  }
}
```

### 1.3 Refresh Token

```http
POST /api/v1/auth/refresh
```

**Request Body:**
```json
{
  "refreshToken": "refresh_token"
}
```

**Response (200):**
```json
{
  "success": true,
  "data": {
    "token": "new_jwt_token",
    "refreshToken": "new_refresh_token",
    "expiresIn": 3600
  }
}
```

### 1.4 Logout

```http
POST /api/v1/auth/logout
```

**Response (200):**
```json
{
  "success": true,
  "message": "Logged out successfully"
}
```

### 1.5 Get Current User

```http
GET /api/v1/auth/me
```

**Response (200):**
```json
{
  "success": true,
  "data": {
    "id": "uuid",
    "email": "user@example.com",
    "firstName": "John",
    "lastName": "Doe",
    "avatarUrl": "https://...",
    "role": "org_admin",
    "organizationId": "uuid",
    "isActive": true,
    "lastLogin": "2024-01-15T10:30:00Z"
  }
}
```

## 2. Organizations

### 2.1 Get Organization

```http
GET /api/v1/organizations/{organizationId}
```

**Response (200):**
```json
{
  "success": true,
  "data": {
    "id": "uuid",
    "name": "Acme Corp",
    "slug": "acme-corp",
    "settings": {
      "allowPublicBoards": false,
      "defaultBoardVisibility": "private"
    },
    "createdAt": "2024-01-01T00:00:00Z",
    "updatedAt": "2024-01-15T10:30:00Z"
  }
}
```

### 2.2 Update Organization

```http
PUT /api/v1/organizations/{organizationId}
```

**Request Body:**
```json
{
  "name": "Acme Corporation",
  "settings": {
    "allowPublicBoards": true
  }
}
```

**Response (200):** Same as Get Organization

## 3. Users

### 3.1 List Users

```http
GET /api/v1/users?page=1&size=20&search=john
```

**Response (200):**
```json
{
  "success": true,
  "data": {
    "items": [
      {
        "id": "uuid",
        "email": "user@example.com",
        "firstName": "John",
        "lastName": "Doe",
        "avatarUrl": "https://...",
        "role": "member",
        "isActive": true,
        "lastLogin": "2024-01-15T10:30:00Z"
      }
    ],
    "pagination": {
      "page": 1,
      "size": 20,
      "total": 45,
      "totalPages": 3
    }
  }
}
```

### 3.2 Get User

```http
GET /api/v1/users/{userId}
```

**Response (200):**
```json
{
  "success": true,
  "data": {
    "id": "uuid",
    "email": "user@example.com",
    "firstName": "John",
    "lastName": "Doe",
    "avatarUrl": "https://...",
    "role": "member",
    "isActive": true,
    "createdAt": "2024-01-01T00:00:00Z",
    "lastLogin": "2024-01-15T10:30:00Z"
  }
}
```

### 3.3 Create User

```http
POST /api/v1/users
```

**Request Body:**
```json
{
  "email": "newuser@example.com",
  "firstName": "Jane",
  "lastName": "Smith",
  "role": "member",
  "password": "TempPass123!"
}
```

**Response (201):** Same as Get User

### 3.4 Update User

```http
PUT /api/v1/users/{userId}
```

**Request Body:**
```json
{
  "firstName": "Jane",
  "lastName": "Smith-Johnson",
  "role": "org_admin"
}
```

**Response (200):** Same as Get User

### 3.5 Delete User

```http
DELETE /api/v1/users/{userId}
```

**Response (204):** No content

## 4. Boards

### 4.1 List Boards

```http
GET /api/v1/boards?page=1&size=20&archived=false
```

**Response (200):**
```json
{
  "success": true,
  "data": {
    "items": [
      {
        "id": "uuid",
        "name": "Product Development",
        "description": "Main product board",
        "visibility": "private",
        "isArchived": false,
        "createdBy": {
          "id": "uuid",
          "name": "John Doe"
        },
        "memberCount": 12,
        "cardCount": 45,
        "createdAt": "2024-01-01T00:00:00Z",
        "updatedAt": "2024-01-15T10:30:00Z"
      }
    ],
    "pagination": {
      "page": 1,
      "size": 20,
      "total": 8,
      "totalPages": 1
    }
  }
}
```

### 4.2 Get Board

```http
GET /api/v1/boards/{boardId}
```

**Response (200):**
```json
{
  "success": true,
  "data": {
    "id": "uuid",
    "name": "Product Development",
    "description": "Main product board",
    "visibility": "private",
    "settings": {
      "enableComments": true,
      "enableAttachments": true,
      "cardNumbering": true
    },
    "isArchived": false,
    "createdBy": {
      "id": "uuid",
      "name": "John Doe",
      "email": "john@example.com"
    },
    "members": [
      {
        "userId": "uuid",
        "name": "Jane Smith",
        "email": "jane@example.com",
        "role": "admin",
        "avatarUrl": "https://..."
      }
    ],
    "createdAt": "2024-01-01T00:00:00Z",
    "updatedAt": "2024-01-15T10:30:00Z"
  }
}
```

### 4.3 Create Board

```http
POST /api/v1/boards
```

**Request Body:**
```json
{
  "name": "Marketing Campaign",
  "description": "Q1 2024 Marketing",
  "visibility": "organization",
  "settings": {
    "enableComments": true,
    "enableAttachments": true
  }
}
```

**Response (201):** Same as Get Board

### 4.4 Update Board

```http
PUT /api/v1/boards/{boardId}
```

**Request Body:**
```json
{
  "name": "Marketing Campaign 2024",
  "description": "Updated description",
  "visibility": "private"
}
```

**Response (200):** Same as Get Board

### 4.5 Delete Board

```http
DELETE /api/v1/boards/{boardId}
```

**Response (204):** No content

### 4.6 Archive Board

```http
POST /api/v1/boards/{boardId}/archive
```

**Response (200):**
```json
{
  "success": true,
  "message": "Board archived successfully"
}
```

### 4.7 Restore Board

```http
POST /api/v1/boards/{boardId}/restore
```

**Response (200):**
```json
{
  "success": true,
  "message": "Board restored successfully"
}
```

## 5. Board Members

### 5.1 Add Board Member

```http
POST /api/v1/boards/{boardId}/members
```

**Request Body:**
```json
{
  "userId": "uuid",
  "role": "member"
}
```

**Response (201):**
```json
{
  "success": true,
  "data": {
    "userId": "uuid",
    "boardId": "uuid",
    "role": "member",
    "addedAt": "2024-01-15T10:30:00Z"
  }
}
```

### 5.2 Update Board Member Role

```http
PUT /api/v1/boards/{boardId}/members/{userId}
```

**Request Body:**
```json
{
  "role": "admin"
}
```

**Response (200):** Same as Add Board Member

### 5.3 Remove Board Member

```http
DELETE /api/v1/boards/{boardId}/members/{userId}
```

**Response (204):** No content

## 6. Columns

### 6.1 List Columns

```http
GET /api/v1/boards/{boardId}/columns
```

**Response (200):**
```json
{
  "success": true,
  "data": [
    {
      "id": "uuid",
      "boardId": "uuid",
      "name": "To Do",
      "position": 0,
      "wipLimit": null,
      "cardCount": 12,
      "settings": {},
      "createdAt": "2024-01-01T00:00:00Z",
      "updatedAt": "2024-01-15T10:30:00Z"
    },
    {
      "id": "uuid",
      "boardId": "uuid",
      "name": "In Progress",
      "position": 1,
      "wipLimit": 5,
      "cardCount": 4,
      "settings": {},
      "createdAt": "2024-01-01T00:00:00Z",
      "updatedAt": "2024-01-15T10:30:00Z"
    }
  ]
}
```

### 6.2 Create Column

```http
POST /api/v1/boards/{boardId}/columns
```

**Request Body:**
```json
{
  "name": "Review",
  "position": 2,
  "wipLimit": 3
}
```

**Response (201):**
```json
{
  "success": true,
  "data": {
    "id": "uuid",
    "boardId": "uuid",
    "name": "Review",
    "position": 2,
    "wipLimit": 3,
    "cardCount": 0,
    "settings": {},
    "createdAt": "2024-01-15T10:30:00Z",
    "updatedAt": "2024-01-15T10:30:00Z"
  }
}
```

### 6.3 Update Column

```http
PUT /api/v1/columns/{columnId}
```

**Request Body:**
```json
{
  "name": "Code Review",
  "wipLimit": 5
}
```

**Response (200):** Same as Create Column

### 6.4 Reorder Columns

```http
PUT /api/v1/boards/{boardId}/columns/reorder
```

**Request Body:**
```json
{
  "columnIds": ["uuid1", "uuid2", "uuid3"]
}
```

**Response (200):**
```json
{
  "success": true,
  "message": "Columns reordered successfully"
}
```

### 6.5 Delete Column

```http
DELETE /api/v1/columns/{columnId}
```

**Response (204):** No content

## 7. Cards

### 7.1 List Cards

```http
GET /api/v1/boards/{boardId}/cards?column_id=uuid&assignee=uuid&label=uuid
```

**Response (200):**
```json
{
  "success": true,
  "data": [
    {
      "id": "uuid",
      "columnId": "uuid",
      "boardId": "uuid",
      "title": "Implement user authentication",
      "description": "Add JWT-based auth",
      "position": 0,
      "priority": "high",
      "dueDate": "2024-01-20",
      "assignees": [
        {
          "id": "uuid",
          "name": "John Doe",
          "avatarUrl": "https://..."
        }
      ],
      "labels": [
        {
          "id": "uuid",
          "name": "Backend",
          "color": "#FF5733"
        }
      ],
      "commentCount": 5,
      "attachmentCount": 2,
      "isArchived": false,
      "createdBy": {
        "id": "uuid",
        "name": "Jane Smith"
      },
      "createdAt": "2024-01-10T00:00:00Z",
      "updatedAt": "2024-01-15T10:30:00Z"
    }
  ]
}
```

### 7.2 Get Card

```http
GET /api/v1/cards/{cardId}
```

**Response (200):**
```json
{
  "success": true,
  "data": {
    "id": "uuid",
    "columnId": "uuid",
    "boardId": "uuid",
    "title": "Implement user authentication",
    "description": "Add JWT-based authentication with refresh tokens",
    "position": 0,
    "priority": "high",
    "dueDate": "2024-01-20",
    "customFields": {
      "storyPoints": 8,
      "sprint": "Sprint 5"
    },
    "assignees": [
      {
        "id": "uuid",
        "name": "John Doe",
        "email": "john@example.com",
        "avatarUrl": "https://..."
      }
    ],
    "labels": [
      {
        "id": "uuid",
        "name": "Backend",
        "color": "#FF5733"
      }
    ],
    "comments": [
      {
        "id": "uuid",
        "userId": "uuid",
        "userName": "Jane Smith",
        "content": "Started working on this",
        "createdAt": "2024-01-15T09:00:00Z"
      }
    ],
    "attachments": [
      {
        "id": "uuid",
        "filename": "design.pdf",
        "fileSize": 1024000,
        "mimeType": "application/pdf",
        "url": "https://...",
        "uploadedBy": "Jane Smith",
        "createdAt": "2024-01-14T15:00:00Z"
      }
    ],
    "isArchived": false,
    "createdBy": {
      "id": "uuid",
      "name": "Jane Smith"
    },
    "createdAt": "2024-01-10T00:00:00Z",
    "updatedAt": "2024-01-15T10:30:00Z"
  }
}
```

### 7.3 Create Card

```http
POST /api/v1/columns/{columnId}/cards
```

**Request Body:**
```json
{
  "title": "Fix login bug",
  "description": "Users can't login with special characters",
  "priority": "critical",
  "dueDate": "2024-01-18",
  "assigneeIds": ["uuid1", "uuid2"],
  "labelIds": ["uuid1"],
  "customFields": {
    "storyPoints": 3
  }
}
```

**Response (201):** Same as Get Card

### 7.4 Update Card

```http
PUT /api/v1/cards/{cardId}
```

**Request Body:**
```json
{
  "title": "Fix critical login bug",
  "priority": "critical",
  "dueDate": "2024-01-17"
}
```

**Response (200):** Same as Get Card

### 7.5 Move Card

```http
POST /api/v1/cards/{cardId}/move
```

**Request Body:**
```json
{
  "columnId": "uuid",
  "position": 2
}
```

**Response (200):**
```json
{
  "success": true,
  "message": "Card moved successfully"
}
```

### 7.6 Archive Card

```http
POST /api/v1/cards/{cardId}/archive
```

**Response (200):**
```json
{
  "success": true,
  "message": "Card archived successfully"
}
```

### 7.7 Delete Card

```http
DELETE /api/v1/cards/{cardId}
```

**Response (204):** No content

## 8. Card Assignees

### 8.1 Assign User to Card

```http
POST /api/v1/cards/{cardId}/assignees
```

**Request Body:**
```json
{
  "userId": "uuid"
}
```

**Response (201):**
```json
{
  "success": true,
  "message": "User assigned successfully"
}
```

### 8.2 Unassign User from Card

```http
DELETE /api/v1/cards/{cardId}/assignees/{userId}
```

**Response (204):** No content

## 9. Labels

### 9.1 List Labels

```http
GET /api/v1/boards/{boardId}/labels
```

**Response (200):**
```json
{
  "success": true,
  "data": [
    {
      "id": "uuid",
      "boardId": "uuid",
      "name": "Backend",
      "color": "#FF5733",
      "createdAt": "2024-01-01T00:00:00Z"
    }
  ]
}
```

### 9.2 Create Label

```http
POST /api/v1/boards/{boardId}/labels
```

**Request Body:**
```json
{
  "name": "Frontend",
  "color": "#3498DB"
}
```

**Response (201):** Same as list item

### 9.3 Update Label

```http
PUT /api/v1/labels/{labelId}
```

**Request Body:**
```json
{
  "name": "Frontend Development",
  "color": "#2980B9"
}
```

**Response (200):** Same as list item

### 9.4 Delete Label

```http
DELETE /api/v1/labels/{labelId}
```

**Response (204):** No content

## 10. Comments

### 10.1 List Comments

```http
GET /api/v1/cards/{cardId}/comments
```

**Response (200):**
```json
{
  "success": true,
  "data": [
    {
      "id": "uuid",
      "cardId": "uuid",
      "user": {
        "id": "uuid",
        "name": "John Doe",
        "avatarUrl": "https://..."
      },
      "content": "This looks good! @jane please review",
      "parentId": null,
      "isEdited": false,
      "replies": [
        {
          "id": "uuid",
          "content": "Will do!",
          "user": {
            "id": "uuid",
            "name": "Jane Smith"
          },
          "createdAt": "2024-01-15T10:35:00Z"
        }
      ],
      "createdAt": "2024-01-15T10:30:00Z",
      "updatedAt": "2024-01-15T10:30:00Z"
    }
  ]
}
```

### 10.2 Create Comment

```http
POST /api/v1/cards/{cardId}/comments
```

**Request Body:**
```json
{
  "content": "Great work on this! @john",
  "parentId": null
}
```

**Response (201):** Same as list item

### 10.3 Update Comment

```http
PUT /api/v1/comments/{commentId}
```

**Request Body:**
```json
{
  "content": "Updated comment text"
}
```

**Response (200):** Same as list item

### 10.4 Delete Comment

```http
DELETE /api/v1/comments/{commentId}
```

**Response (204):** No content

## 11. Attachments

### 11.1 Upload Attachment

```http
POST /api/v1/cards/{cardId}/attachments
Content-Type: multipart/form-data
```

**Request Body:**
```
file: <binary file data>
```

**Response (201):**
```json
{
  "success": true,
  "data": {
    "id": "uuid",
    "cardId": "uuid",
    "filename": "document.pdf",
    "fileSize": 1024000,
    "mimeType": "application/pdf",
    "url": "https://storage.example.com/...",
    "uploadedBy": {
      "id": "uuid",
      "name": "John Doe"
    },
    "createdAt": "2024-01-15T10:30:00Z"
  }
}
```

### 11.2 Delete Attachment

```http
DELETE /api/v1/attachments/{attachmentId}
```

**Response (204):** No content

## 12. Notifications

### 12.1 List Notifications

```http
GET /api/v1/notifications?unread=true&page=1&size=20
```

**Response (200):**
```json
{
  "success": true,
  "data": {
    "items": [
      {
        "id": "uuid",
        "type": "card_assigned",
        "title": "Card assigned to you",
        "message": "John Doe assigned 'Fix login bug' to you",
        "metadata": {
          "cardId": "uuid",
          "boardId": "uuid",
          "assignedBy": "uuid"
        },
        "isRead": false,
        "createdAt": "2024-01-15T10:30:00Z"
      }
    ],
    "pagination": {
      "page": 1,
      "size": 20,
      "total": 15,
      "totalPages": 1
    }
  }
}
```

### 12.2 Mark Notification as Read

```http
PUT /api/v1/notifications/{notificationId}/read
```

**Response (200):**
```json
{
  "success": true,
  "message": "Notification marked as read"
}
```

### 12.3 Mark All as Read

```http
PUT /api/v1/notifications/read-all
```

**Response (200):**
```json
{
  "success": true,
  "message": "All notifications marked as read"
}
```

## 13. Activity Logs

### 13.1 Get Board Activity

```http
GET /api/v1/boards/{boardId}/activity?page=1&size=50
```

**Response (200):**
```json
{
  "success": true,
  "data": {
    "items": [
      {
        "id": "uuid",
        "user": {
          "id": "uuid",
          "name": "John Doe"
        },
        "actionType": "card_moved",
        "description": "moved 'Fix login bug' from 'To Do' to 'In Progress'",
        "metadata": {
          "cardId": "uuid",
          "fromColumn": "To Do",
          "toColumn": "In Progress"
        },
        "createdAt": "2024-01-15T10:30:00Z"
      }
    ],
    "pagination": {
      "page": 1,
      "size": 50,
      "total": 120,
      "totalPages": 3
    }
  }
}
```

### 13.2 Get Card Activity

```http
GET /api/v1/cards/{cardId}/activity
```

**Response (200):** Same structure as board activity

## 14. Search

### 14.1 Search Cards

```http
GET /api/v1/search/cards?q=authentication&board_id=uuid&assignee=uuid
```

**Response (200):**
```json
{
  "success": true,
  "data": {
    "items": [
      {
        "id": "uuid",
        "title": "Implement user authentication",
        "description": "Add JWT-based auth...",
        "boardId": "uuid",
        "boardName": "Product Development",
        "columnName": "In Progress",
        "priority": "high",
        "assignees": [...],
        "labels": [...],
        "createdAt": "2024-01-10T00:00:00Z"
      }
    ],
    "pagination": {
      "page": 1,
      "size": 20,
      "total": 5,
      "totalPages": 1
    }
  }
}
```

## Error Codes

| Code | Description |
|------|-------------|
| `INVALID_CREDENTIALS` | Invalid email or password |
| `TOKEN_EXPIRED` | JWT token has expired |
| `TOKEN_INVALID` | JWT token is invalid |
| `UNAUTHORIZED` | User not authenticated |
| `FORBIDDEN` | Insufficient permissions |
| `NOT_FOUND` | Resource not found |
| `DUPLICATE_EMAIL` | Email already exists |
| `DUPLICATE_BOARD_NAME` | Board name already exists |
| `VALIDATION_ERROR` | Request validation failed |
| `WIP_LIMIT_EXCEEDED` | Column WIP limit exceeded |
| `INVALID_POSITION` | Invalid position value |
| `FILE_TOO_LARGE` | Uploaded file exceeds size limit |
| `UNSUPPORTED_FILE_TYPE` | File type not supported |
| `RATE_LIMIT_EXCEEDED` | Too many requests |

## Rate Limiting

API endpoints are rate-limited to prevent abuse:

- **Authentication endpoints**: 5 requests per minute
- **Read operations**: 100 requests per minute
- **Write operations**: 50 requests per minute
- **File uploads**: 10 requests per minute

Rate limit headers:
```
X-RateLimit-Limit: 100
X-RateLimit-Remaining: 95
X-RateLimit-Reset: 1642252800
```

## Versioning

The API uses URL versioning (`/api/v1/`). Breaking changes will result in a new version (`/api/v2/`).

## CORS

CORS is configured to allow requests from:
- Production frontend domain
- Development localhost (port 3000, 5173)

## Security Headers

All responses include security headers:
```
X-Content-Type-Options: nosniff
X-Frame-Options: DENY
X-XSS-Protection: 1; mode=block
Strict-Transport-Security: max-age=31536000; includeSubDomains
```

## Webhooks (Future Enhancement)

Planned webhook support for external integrations:

```http
POST /api/v1/webhooks
```

**Request Body:**
```json
{
  "url": "https://external-service.com/webhook",
  "events": ["card.created", "card.updated", "card.moved"],
  "boardId": "uuid"
}
```

## Conclusion

This API design provides a comprehensive RESTful interface for the kanban board application with:
- Clear resource hierarchy
- Consistent response formats
- Proper HTTP status codes
- Authentication and authorization
- Rate limiting and security
- Pagination and filtering
- Error handling

The API is designed to be intuitive, scalable, and maintainable for long-term use.