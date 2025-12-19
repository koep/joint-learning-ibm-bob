-- Sample data for Kanban Board MVP Demo

-- Insert demo organization
INSERT INTO organizations (id, name, slug) VALUES 
('11111111-1111-1111-1111-111111111111', 'Demo Company', 'demo-company');

-- Insert demo users (password: demo123)
-- Password hash for 'demo123' using BCrypt
INSERT INTO users (id, organization_id, email, password_hash, first_name, last_name, role) VALUES 
('22222222-2222-2222-2222-222222222222', '11111111-1111-1111-1111-111111111111', 'john@demo.com', '$2a$10$N9qo8uLOickgx2ZMRZoMyeIjZAgcfl7p92ldGxad68LJZdL17lhWy', 'John', 'Doe', 'org_admin'),
('33333333-3333-3333-3333-333333333333', '11111111-1111-1111-1111-111111111111', 'jane@demo.com', '$2a$10$N9qo8uLOickgx2ZMRZoMyeIjZAgcfl7p92ldGxad68LJZdL17lhWy', 'Jane', 'Smith', 'member'),
('44444444-4444-4444-4444-444444444444', '11111111-1111-1111-1111-111111111111', 'mike@demo.com', '$2a$10$N9qo8uLOickgx2ZMRZoMyeIjZAgcfl7p92ldGxad68LJZdL17lhWy', 'Mike', 'Johnson', 'member');

-- Insert demo board
INSERT INTO boards (id, organization_id, name, description, created_by) VALUES 
('55555555-5555-5555-5555-555555555555', '11111111-1111-1111-1111-111111111111', 'Product Development', 'Main product development board', '22222222-2222-2222-2222-222222222222');

-- Insert columns
INSERT INTO columns (id, board_id, name, position) VALUES 
('66666666-6666-6666-6666-666666666666', '55555555-5555-5555-5555-555555555555', 'To Do', 0),
('77777777-7777-7777-7777-777777777777', '55555555-5555-5555-5555-555555555555', 'In Progress', 1),
('88888888-8888-8888-8888-888888888888', '55555555-5555-5555-5555-555555555555', 'Review', 2),
('99999999-9999-9999-9999-999999999999', '55555555-5555-5555-5555-555555555555', 'Done', 3);

-- Insert labels
INSERT INTO labels (id, board_id, name, color) VALUES 
('aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', '55555555-5555-5555-5555-555555555555', 'Bug', '#DC3545'),
('bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbbb', '55555555-5555-5555-5555-555555555555', 'Feature', '#0066CC'),
('cccccccc-cccc-cccc-cccc-cccccccccccc', '55555555-5555-5555-5555-555555555555', 'Documentation', '#28A745'),
('dddddddd-dddd-dddd-dddd-dddddddddddd', '55555555-5555-5555-5555-555555555555', 'Enhancement', '#FFC107');

-- Insert cards in To Do column
INSERT INTO cards (id, column_id, board_id, title, description, position, priority, created_by) VALUES 
('c0000001-0000-0000-0000-000000000001', '66666666-6666-6666-6666-666666666666', '55555555-5555-5555-5555-555555555555', 
 'Implement user authentication', 'Add JWT-based authentication with login and registration', 0, 'high', '22222222-2222-2222-2222-222222222222'),
('c0000002-0000-0000-0000-000000000002', '66666666-6666-6666-6666-666666666666', '55555555-5555-5555-5555-555555555555', 
 'Design database schema', 'Create comprehensive database schema for all entities', 1, 'high', '22222222-2222-2222-2222-222222222222'),
('c0000003-0000-0000-0000-000000000003', '66666666-6666-6666-6666-666666666666', '55555555-5555-5555-5555-555555555555', 
 'Set up CI/CD pipeline', 'Configure automated testing and deployment', 2, 'medium', '33333333-3333-3333-3333-333333333333');

-- Insert cards in In Progress column
INSERT INTO cards (id, column_id, board_id, title, description, position, priority, created_by) VALUES 
('c0000004-0000-0000-0000-000000000004', '77777777-7777-7777-7777-777777777777', '55555555-5555-5555-5555-555555555555', 
 'Create kanban board UI', 'Build drag-and-drop kanban board interface', 0, 'high', '33333333-3333-3333-3333-333333333333'),
('c0000005-0000-0000-0000-000000000005', '77777777-7777-7777-7777-777777777777', '55555555-5555-5555-5555-555555555555', 
 'Implement real-time updates', 'Add WebSocket support for live collaboration', 1, 'high', '44444444-4444-4444-4444-444444444444');

-- Insert cards in Review column
INSERT INTO cards (id, column_id, board_id, title, description, position, priority, created_by) VALUES 
('c0000006-0000-0000-0000-000000000006', '88888888-8888-8888-8888-888888888888', '55555555-5555-5555-5555-555555555555', 
 'Add card comments feature', 'Allow users to comment on cards', 0, 'medium', '33333333-3333-3333-3333-333333333333'),
('c0000007-0000-0000-0000-000000000007', '88888888-8888-8888-8888-888888888888', '55555555-5555-5555-5555-555555555555', 
 'Implement file attachments', 'Support file uploads on cards', 1, 'medium', '44444444-4444-4444-4444-444444444444');

-- Insert cards in Done column
INSERT INTO cards (id, column_id, board_id, title, description, position, priority, created_by) VALUES 
('c0000008-0000-0000-0000-000000000008', '99999999-9999-9999-9999-999999999999', '55555555-5555-5555-5555-555555555555', 
 'Project setup', 'Initialize Quarkus and React projects', 0, 'high', '22222222-2222-2222-2222-222222222222'),
('c0000009-0000-0000-0000-000000000009', '99999999-9999-9999-9999-999999999999', '55555555-5555-5555-5555-555555555555', 
 'Docker configuration', 'Set up Docker Compose for local development', 1, 'high', '22222222-2222-2222-2222-222222222222'),
('c0000010-0000-0000-0000-000000000010', '99999999-9999-9999-9999-999999999999', '55555555-5555-5555-5555-555555555555', 
 'API documentation', 'Create OpenAPI/Swagger documentation', 2, 'low', '33333333-3333-3333-3333-333333333333');

-- Assign labels to cards
INSERT INTO card_labels (card_id, label_id) VALUES 
('c0000001-0000-0000-0000-000000000001', 'bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbbb'), -- Feature
('c0000002-0000-0000-0000-000000000002', 'bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbbb'), -- Feature
('c0000003-0000-0000-0000-000000000003', 'dddddddd-dddd-dddd-dddd-dddddddddddd'), -- Enhancement
('c0000004-0000-0000-0000-000000000004', 'bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbbb'), -- Feature
('c0000005-0000-0000-0000-000000000005', 'bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbbb'), -- Feature
('c0000006-0000-0000-0000-000000000006', 'bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbbb'), -- Feature
('c0000007-0000-0000-0000-000000000007', 'bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbbb'), -- Feature
('c0000008-0000-0000-0000-000000000008', 'dddddddd-dddd-dddd-dddd-dddddddddddd'), -- Enhancement
('c0000009-0000-0000-0000-000000000009', 'dddddddd-dddd-dddd-dddd-dddddddddddd'), -- Enhancement
('c0000010-0000-0000-0000-000000000010', 'cccccccc-cccc-cccc-cccc-cccccccccccc'); -- Documentation

-- Assign users to cards
INSERT INTO card_assignees (card_id, user_id) VALUES 
('c0000001-0000-0000-0000-000000000001', '22222222-2222-2222-2222-222222222222'),
('c0000002-0000-0000-0000-000000000002', '22222222-2222-2222-2222-222222222222'),
('c0000003-0000-0000-0000-000000000003', '33333333-3333-3333-3333-333333333333'),
('c0000004-0000-0000-0000-000000000004', '33333333-3333-3333-3333-333333333333'),
('c0000005-0000-0000-0000-000000000005', '44444444-4444-4444-4444-444444444444'),
('c0000006-0000-0000-0000-000000000006', '33333333-3333-3333-3333-333333333333'),
('c0000007-0000-0000-0000-000000000007', '44444444-4444-4444-4444-444444444444'),
('c0000008-0000-0000-0000-000000000008', '22222222-2222-2222-2222-222222222222'),
('c0000009-0000-0000-0000-000000000009', '22222222-2222-2222-2222-222222222222'),
('c0000010-0000-0000-0000-000000000010', '33333333-3333-3333-3333-333333333333');

-- Add some comments
INSERT INTO comments (id, card_id, user_id, content) VALUES
('e0000001-0000-0000-0000-000000000001', 'c0000004-0000-0000-0000-000000000004', '22222222-2222-2222-2222-222222222222', 'Great progress on the UI! The drag-and-drop works smoothly.'),
('e0000002-0000-0000-0000-000000000002', 'c0000004-0000-0000-0000-000000000004', '33333333-3333-3333-3333-333333333333', 'Thanks! Working on the responsive design next.'),
('e0000003-0000-0000-0000-000000000003', 'c0000005-0000-0000-0000-000000000005', '33333333-3333-3333-3333-333333333333', 'WebSocket connection is stable. Testing with multiple users now.'),
('e0000004-0000-0000-0000-000000000004', 'c0000006-0000-0000-0000-000000000006', '22222222-2222-2222-2222-222222222222', 'Looks good! Just need to add markdown support for comments.'),
('e0000005-0000-0000-0000-000000000005', 'c0000008-0000-0000-0000-000000000008', '33333333-3333-3333-3333-333333333333', 'Project structure looks clean and well-organized!');