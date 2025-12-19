# Database Schema Design

## Overview

This document defines the PostgreSQL database schema for the enterprise kanban board application. The schema is designed to support multi-tenancy, role-based access control, real-time collaboration, and audit logging.

## Entity Relationship Diagram

```mermaid
erDiagram
    ORGANIZATION ||--o{ USER : contains
    ORGANIZATION ||--o{ BOARD : owns
    USER ||--o{ USER_BOARD_ROLE : has
    BOARD ||--o{ USER_BOARD_ROLE : has
    BOARD ||--o{ COLUMN : contains
    COLUMN ||--o{ CARD : contains
    CARD ||--o{ COMMENT : has
    CARD ||--o{ ATTACHMENT : has
    CARD ||--o{ CARD_LABEL : has
    CARD }o--o{ USER : assigned_to
    LABEL ||--o{ CARD_LABEL : used_in
    BOARD ||--o{ LABEL : defines
    USER ||--o{ COMMENT : writes
    USER ||--o{ ATTACHMENT : uploads
    USER ||--o{ NOTIFICATION : receives
    CARD ||--o{ ACTIVITY_LOG : generates
    USER ||--o{ ACTIVITY_LOG : performs
    
    ORGANIZATION {
        uuid id PK
        string name
        string slug
        jsonb settings
        timestamp created_at
        timestamp updated_at
    }
    
    USER {
        uuid id PK
        uuid organization_id FK
        string email
        string password_hash
        string first_name
        string last_name
        string avatar_url
        string role
        boolean is_active
        timestamp last_login
        timestamp created_at
        timestamp updated_at
    }
    
    BOARD {
        uuid id PK
        uuid organization_id FK
        string name
        string description
        string visibility
        jsonb settings
        boolean is_archived
        timestamp created_at
        timestamp updated_at
        uuid created_by FK
    }
    
    USER_BOARD_ROLE {
        uuid id PK
        uuid user_id FK
        uuid board_id FK
        string role
        timestamp created_at
    }
    
    COLUMN {
        uuid id PK
        uuid board_id FK
        string name
        integer position
        integer wip_limit
        jsonb settings
        timestamp created_at
        timestamp updated_at
    }
    
    CARD {
        uuid id PK
        uuid column_id FK
        uuid board_id FK
        string title
        text description
        integer position
        string priority
        date due_date
        jsonb custom_fields
        boolean is_archived
        timestamp created_at
        timestamp updated_at
        uuid created_by FK
    }
    
    CARD_ASSIGNEE {
        uuid id PK
        uuid card_id FK
        uuid user_id FK
        timestamp assigned_at
    }
    
    LABEL {
        uuid id PK
        uuid board_id FK
        string name
        string color
        timestamp created_at
    }
    
    CARD_LABEL {
        uuid id PK
        uuid card_id FK
        uuid label_id FK
        timestamp created_at
    }
    
    COMMENT {
        uuid id PK
        uuid card_id FK
        uuid user_id FK
        text content
        uuid parent_id FK
        timestamp created_at
        timestamp updated_at
        boolean is_edited
    }
    
    ATTACHMENT {
        uuid id PK
        uuid card_id FK
        uuid user_id FK
        string filename
        string file_path
        string mime_type
        bigint file_size
        timestamp created_at
    }
    
    NOTIFICATION {
        uuid id PK
        uuid user_id FK
        string type
        string title
        text message
        jsonb metadata
        boolean is_read
        timestamp created_at
        timestamp read_at
    }
    
    ACTIVITY_LOG {
        uuid id PK
        uuid user_id FK
        uuid board_id FK
        uuid card_id FK
        string action_type
        jsonb old_value
        jsonb new_value
        string ip_address
        timestamp created_at
    }
```

## Table Definitions

### 1. organizations

Stores organization/tenant information for multi-tenancy support.

```sql
CREATE TABLE organizations (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    name VARCHAR(255) NOT NULL,
    slug VARCHAR(100) NOT NULL UNIQUE,
    settings JSONB DEFAULT '{}',
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

CREATE INDEX idx_organizations_slug ON organizations(slug);
```

**Fields:**
- `id`: Unique identifier
- `name`: Organization display name
- `slug`: URL-friendly identifier
- `settings`: Organization-wide settings (JSON)
- `created_at`, `updated_at`: Timestamps

### 2. users

Stores user account information.

```sql
CREATE TABLE users (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    organization_id UUID NOT NULL REFERENCES organizations(id) ON DELETE CASCADE,
    email VARCHAR(255) NOT NULL,
    password_hash VARCHAR(255) NOT NULL,
    first_name VARCHAR(100) NOT NULL,
    last_name VARCHAR(100) NOT NULL,
    avatar_url VARCHAR(500),
    role VARCHAR(50) NOT NULL DEFAULT 'member',
    is_active BOOLEAN DEFAULT true,
    last_login TIMESTAMP WITH TIME ZONE,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    UNIQUE(organization_id, email)
);

CREATE INDEX idx_users_organization ON users(organization_id);
CREATE INDEX idx_users_email ON users(email);
CREATE INDEX idx_users_role ON users(role);
```

**Fields:**
- `id`: Unique identifier
- `organization_id`: Reference to organization
- `email`: User email (unique per organization)
- `password_hash`: BCrypt hashed password
- `first_name`, `last_name`: User name
- `avatar_url`: Profile picture URL
- `role`: Organization-level role (super_admin, org_admin, member)
- `is_active`: Account status
- `last_login`: Last login timestamp

### 3. boards

Stores kanban board information.

```sql
CREATE TABLE boards (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    organization_id UUID NOT NULL REFERENCES organizations(id) ON DELETE CASCADE,
    name VARCHAR(255) NOT NULL,
    description TEXT,
    visibility VARCHAR(50) NOT NULL DEFAULT 'private',
    settings JSONB DEFAULT '{}',
    is_archived BOOLEAN DEFAULT false,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    created_by UUID NOT NULL REFERENCES users(id)
);

CREATE INDEX idx_boards_organization ON boards(organization_id);
CREATE INDEX idx_boards_created_by ON boards(created_by);
CREATE INDEX idx_boards_archived ON boards(is_archived);
```

**Fields:**
- `id`: Unique identifier
- `organization_id`: Reference to organization
- `name`: Board name
- `description`: Board description
- `visibility`: Access level (private, organization, public)
- `settings`: Board-specific settings (JSON)
- `is_archived`: Archive status
- `created_by`: User who created the board

### 4. user_board_roles

Stores board-level permissions for users.

```sql
CREATE TABLE user_board_roles (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    board_id UUID NOT NULL REFERENCES boards(id) ON DELETE CASCADE,
    role VARCHAR(50) NOT NULL,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    UNIQUE(user_id, board_id)
);

CREATE INDEX idx_user_board_roles_user ON user_board_roles(user_id);
CREATE INDEX idx_user_board_roles_board ON user_board_roles(board_id);
```

**Roles:**
- `admin`: Full control over board
- `member`: Can create and edit cards
- `viewer`: Read-only access

### 5. columns

Stores board columns (e.g., To Do, In Progress, Done).

```sql
CREATE TABLE columns (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    board_id UUID NOT NULL REFERENCES boards(id) ON DELETE CASCADE,
    name VARCHAR(255) NOT NULL,
    position INTEGER NOT NULL,
    wip_limit INTEGER,
    settings JSONB DEFAULT '{}',
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

CREATE INDEX idx_columns_board ON columns(board_id);
CREATE INDEX idx_columns_position ON columns(board_id, position);
```

**Fields:**
- `id`: Unique identifier
- `board_id`: Reference to board
- `name`: Column name
- `position`: Display order (0-indexed)
- `wip_limit`: Work-in-progress limit (optional)
- `settings`: Column-specific settings (JSON)

### 6. cards

Stores kanban cards/tasks.

```sql
CREATE TABLE cards (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    column_id UUID NOT NULL REFERENCES columns(id) ON DELETE CASCADE,
    board_id UUID NOT NULL REFERENCES boards(id) ON DELETE CASCADE,
    title VARCHAR(500) NOT NULL,
    description TEXT,
    position INTEGER NOT NULL,
    priority VARCHAR(50) DEFAULT 'medium',
    due_date DATE,
    custom_fields JSONB DEFAULT '{}',
    is_archived BOOLEAN DEFAULT false,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    created_by UUID NOT NULL REFERENCES users(id)
);

CREATE INDEX idx_cards_column ON cards(column_id);
CREATE INDEX idx_cards_board ON cards(board_id);
CREATE INDEX idx_cards_position ON cards(column_id, position);
CREATE INDEX idx_cards_created_by ON cards(created_by);
CREATE INDEX idx_cards_due_date ON cards(due_date);
CREATE INDEX idx_cards_archived ON cards(is_archived);
```

**Fields:**
- `id`: Unique identifier
- `column_id`: Current column
- `board_id`: Reference to board (for easier querying)
- `title`: Card title
- `description`: Detailed description (supports markdown)
- `position`: Position within column
- `priority`: Priority level (low, medium, high, critical)
- `due_date`: Due date (optional)
- `custom_fields`: Extensible custom fields (JSON)
- `is_archived`: Archive status
- `created_by`: User who created the card

### 7. card_assignees

Many-to-many relationship between cards and users.

```sql
CREATE TABLE card_assignees (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    card_id UUID NOT NULL REFERENCES cards(id) ON DELETE CASCADE,
    user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    assigned_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    UNIQUE(card_id, user_id)
);

CREATE INDEX idx_card_assignees_card ON card_assignees(card_id);
CREATE INDEX idx_card_assignees_user ON card_assignees(user_id);
```

### 8. labels

Stores board-specific labels/tags.

```sql
CREATE TABLE labels (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    board_id UUID NOT NULL REFERENCES boards(id) ON DELETE CASCADE,
    name VARCHAR(100) NOT NULL,
    color VARCHAR(7) NOT NULL,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    UNIQUE(board_id, name)
);

CREATE INDEX idx_labels_board ON labels(board_id);
```

**Fields:**
- `id`: Unique identifier
- `board_id`: Reference to board
- `name`: Label name
- `color`: Hex color code (e.g., #FF5733)

### 9. card_labels

Many-to-many relationship between cards and labels.

```sql
CREATE TABLE card_labels (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    card_id UUID NOT NULL REFERENCES cards(id) ON DELETE CASCADE,
    label_id UUID NOT NULL REFERENCES labels(id) ON DELETE CASCADE,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    UNIQUE(card_id, label_id)
);

CREATE INDEX idx_card_labels_card ON card_labels(card_id);
CREATE INDEX idx_card_labels_label ON card_labels(label_id);
```

### 10. comments

Stores comments on cards with threading support.

```sql
CREATE TABLE comments (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    card_id UUID NOT NULL REFERENCES cards(id) ON DELETE CASCADE,
    user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    content TEXT NOT NULL,
    parent_id UUID REFERENCES comments(id) ON DELETE CASCADE,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    is_edited BOOLEAN DEFAULT false
);

CREATE INDEX idx_comments_card ON comments(card_id);
CREATE INDEX idx_comments_user ON comments(user_id);
CREATE INDEX idx_comments_parent ON comments(parent_id);
CREATE INDEX idx_comments_created ON comments(created_at DESC);
```

**Fields:**
- `id`: Unique identifier
- `card_id`: Reference to card
- `user_id`: Comment author
- `content`: Comment text (supports markdown and @mentions)
- `parent_id`: Parent comment for threading (optional)
- `is_edited`: Whether comment has been edited

### 11. attachments

Stores file attachments on cards.

```sql
CREATE TABLE attachments (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    card_id UUID NOT NULL REFERENCES cards(id) ON DELETE CASCADE,
    user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    filename VARCHAR(500) NOT NULL,
    file_path VARCHAR(1000) NOT NULL,
    mime_type VARCHAR(100) NOT NULL,
    file_size BIGINT NOT NULL,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

CREATE INDEX idx_attachments_card ON attachments(card_id);
CREATE INDEX idx_attachments_user ON attachments(user_id);
```

**Fields:**
- `id`: Unique identifier
- `card_id`: Reference to card
- `user_id`: User who uploaded the file
- `filename`: Original filename
- `file_path`: Storage path (S3 key or file path)
- `mime_type`: File MIME type
- `file_size`: File size in bytes

### 12. notifications

Stores user notifications.

```sql
CREATE TABLE notifications (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    type VARCHAR(100) NOT NULL,
    title VARCHAR(255) NOT NULL,
    message TEXT NOT NULL,
    metadata JSONB DEFAULT '{}',
    is_read BOOLEAN DEFAULT false,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    read_at TIMESTAMP WITH TIME ZONE
);

CREATE INDEX idx_notifications_user ON notifications(user_id);
CREATE INDEX idx_notifications_read ON notifications(user_id, is_read);
CREATE INDEX idx_notifications_created ON notifications(created_at DESC);
```

**Notification Types:**
- `card_assigned`: Card assigned to user
- `card_mentioned`: User mentioned in card/comment
- `card_moved`: Card moved to specific column
- `card_due_soon`: Card due date approaching
- `comment_added`: New comment on watched card
- `card_updated`: Card updated

### 13. activity_logs

Stores audit trail of all actions.

```sql
CREATE TABLE activity_logs (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID REFERENCES users(id) ON DELETE SET NULL,
    board_id UUID REFERENCES boards(id) ON DELETE CASCADE,
    card_id UUID REFERENCES cards(id) ON DELETE CASCADE,
    action_type VARCHAR(100) NOT NULL,
    old_value JSONB,
    new_value JSONB,
    ip_address VARCHAR(45),
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

CREATE INDEX idx_activity_logs_user ON activity_logs(user_id);
CREATE INDEX idx_activity_logs_board ON activity_logs(board_id);
CREATE INDEX idx_activity_logs_card ON activity_logs(card_id);
CREATE INDEX idx_activity_logs_created ON activity_logs(created_at DESC);
CREATE INDEX idx_activity_logs_action ON activity_logs(action_type);
```

**Action Types:**
- `board_created`, `board_updated`, `board_deleted`
- `column_created`, `column_updated`, `column_deleted`, `column_reordered`
- `card_created`, `card_updated`, `card_deleted`, `card_moved`, `card_archived`
- `comment_created`, `comment_updated`, `comment_deleted`
- `attachment_uploaded`, `attachment_deleted`
- `user_assigned`, `user_unassigned`
- `label_added`, `label_removed`

## Database Functions and Triggers

### 1. Update Timestamp Trigger

Automatically update `updated_at` timestamp on record modification.

```sql
CREATE OR REPLACE FUNCTION update_updated_at_column()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = CURRENT_TIMESTAMP;
    RETURN NEW;
END;
$$ language 'plpgsql';

-- Apply to relevant tables
CREATE TRIGGER update_organizations_updated_at BEFORE UPDATE ON organizations
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_users_updated_at BEFORE UPDATE ON users
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_boards_updated_at BEFORE UPDATE ON boards
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_columns_updated_at BEFORE UPDATE ON columns
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_cards_updated_at BEFORE UPDATE ON cards
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_comments_updated_at BEFORE UPDATE ON comments
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();
```

### 2. Activity Log Trigger

Automatically log changes to cards.

```sql
CREATE OR REPLACE FUNCTION log_card_changes()
RETURNS TRIGGER AS $$
BEGIN
    IF TG_OP = 'UPDATE' THEN
        INSERT INTO activity_logs (user_id, board_id, card_id, action_type, old_value, new_value)
        VALUES (
            NEW.created_by,
            NEW.board_id,
            NEW.id,
            'card_updated',
            row_to_json(OLD),
            row_to_json(NEW)
        );
    ELSIF TG_OP = 'INSERT' THEN
        INSERT INTO activity_logs (user_id, board_id, card_id, action_type, new_value)
        VALUES (
            NEW.created_by,
            NEW.board_id,
            NEW.id,
            'card_created',
            row_to_json(NEW)
        );
    END IF;
    RETURN NEW;
END;
$$ language 'plpgsql';

CREATE TRIGGER log_card_changes_trigger
AFTER INSERT OR UPDATE ON cards
FOR EACH ROW EXECUTE FUNCTION log_card_changes();
```

## Indexes for Performance

Key indexes for common query patterns:

```sql
-- Full-text search on cards
CREATE INDEX idx_cards_title_search ON cards USING gin(to_tsvector('english', title));
CREATE INDEX idx_cards_description_search ON cards USING gin(to_tsvector('english', description));

-- Composite indexes for common queries
CREATE INDEX idx_cards_board_column ON cards(board_id, column_id);
CREATE INDEX idx_cards_board_archived ON cards(board_id, is_archived);

-- User activity queries
CREATE INDEX idx_activity_logs_user_created ON activity_logs(user_id, created_at DESC);
CREATE INDEX idx_notifications_user_unread ON notifications(user_id, is_read, created_at DESC);
```

## Data Retention and Archiving

### Soft Delete Strategy

Most entities use soft deletes (is_archived flag) rather than hard deletes to maintain data integrity and audit trails.

### Archive Policy

```sql
-- Archive old activity logs (older than 1 year)
CREATE TABLE activity_logs_archive (LIKE activity_logs INCLUDING ALL);

-- Periodic archiving function
CREATE OR REPLACE FUNCTION archive_old_activity_logs()
RETURNS void AS $$
BEGIN
    INSERT INTO activity_logs_archive
    SELECT * FROM activity_logs
    WHERE created_at < CURRENT_TIMESTAMP - INTERVAL '1 year';
    
    DELETE FROM activity_logs
    WHERE created_at < CURRENT_TIMESTAMP - INTERVAL '1 year';
END;
$$ LANGUAGE plpgsql;
```

## Security Considerations

### Row-Level Security (RLS)

Enable RLS for multi-tenancy isolation:

```sql
ALTER TABLE boards ENABLE ROW LEVEL SECURITY;
ALTER TABLE cards ENABLE ROW LEVEL SECURITY;
ALTER TABLE columns ENABLE ROW LEVEL SECURITY;

-- Example policy: Users can only see boards in their organization
CREATE POLICY board_organization_isolation ON boards
    FOR ALL
    USING (organization_id = current_setting('app.current_organization_id')::uuid);
```

### Sensitive Data

- Passwords are hashed using BCrypt (never stored in plain text)
- Consider encrypting sensitive custom fields
- Implement audit logging for all data access

## Migration Strategy

### Initial Setup

1. Create database and enable UUID extension
2. Create tables in dependency order
3. Create indexes
4. Create functions and triggers
5. Enable RLS policies
6. Seed initial data (default roles, etc.)

### Version Control

Use a migration tool like Flyway or Liquibase to manage schema changes:

```
migrations/
├── V1__initial_schema.sql
├── V2__add_custom_fields.sql
├── V3__add_activity_logs.sql
└── ...
```

## Sample Queries

### Get all cards for a board with assignees and labels

```sql
SELECT 
    c.*,
    json_agg(DISTINCT jsonb_build_object(
        'id', u.id,
        'name', u.first_name || ' ' || u.last_name,
        'email', u.email
    )) FILTER (WHERE u.id IS NOT NULL) as assignees,
    json_agg(DISTINCT jsonb_build_object(
        'id', l.id,
        'name', l.name,
        'color', l.color
    )) FILTER (WHERE l.id IS NOT NULL) as labels
FROM cards c
LEFT JOIN card_assignees ca ON c.id = ca.card_id
LEFT JOIN users u ON ca.user_id = u.id
LEFT JOIN card_labels cl ON c.id = cl.card_id
LEFT JOIN labels l ON cl.label_id = l.id
WHERE c.board_id = $1 AND c.is_archived = false
GROUP BY c.id
ORDER BY c.column_id, c.position;
```

### Get user's unread notifications

```sql
SELECT *
FROM notifications
WHERE user_id = $1 AND is_read = false
ORDER BY created_at DESC
LIMIT 50;
```

### Get board activity feed

```sql
SELECT 
    al.*,
    u.first_name || ' ' || u.last_name as user_name,
    c.title as card_title
FROM activity_logs al
LEFT JOIN users u ON al.user_id = u.id
LEFT JOIN cards c ON al.card_id = c.id
WHERE al.board_id = $1
ORDER BY al.created_at DESC
LIMIT 100;
```

## Backup and Recovery

### Backup Strategy

- **Daily full backups**: Automated PostgreSQL dumps
- **Continuous archiving**: WAL archiving for point-in-time recovery
- **Retention**: Keep 30 days of daily backups, 12 months of monthly backups

### Recovery Procedures

1. Restore from latest backup
2. Apply WAL logs for point-in-time recovery
3. Verify data integrity
4. Update application configuration

## Performance Optimization

### Connection Pooling

Configure appropriate connection pool size in Quarkus:
- Min: 5 connections
- Max: 20 connections per instance

### Query Optimization

- Use prepared statements
- Implement pagination for large result sets
- Use appropriate indexes
- Monitor slow queries with pg_stat_statements

### Caching Strategy

- Cache frequently accessed data (boards, columns) in Redis
- Invalidate cache on updates
- Use cache-aside pattern

## Conclusion

This database schema provides a solid foundation for the enterprise kanban board application with support for:
- Multi-tenancy
- Role-based access control
- Real-time collaboration
- Audit logging
- Scalability
- Data integrity

The schema can be extended with additional features as requirements evolve.