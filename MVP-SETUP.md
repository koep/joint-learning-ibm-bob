# Kanban Board MVP - Quick Setup Guide

## 🚀 Quick Start (5 Minutes)

This MVP demonstrates the core kanban board functionality with a working backend and frontend that you can run locally.

### Prerequisites

- Docker and Docker Compose installed
- Java 17+ (for local development)
- Node.js 18+ (for local development)
- Maven 3.8+ (for local development)

### Option 1: Docker Compose (Recommended - Fastest)

```bash
# Clone or navigate to the project directory
cd kanban-board

# Start all services
docker-compose up -d

# Wait for services to be healthy (about 30 seconds)
docker-compose ps

# Access the application
# Frontend: http://localhost:3000
# Backend API: http://localhost:8080
# Swagger UI: http://localhost:8080/swagger-ui
```

### Option 2: Local Development

```bash
# Terminal 1: Start PostgreSQL and Redis
docker-compose up postgres redis

# Terminal 2: Start Backend
cd backend
./mvnw quarkus:dev

# Terminal 3: Start Frontend
cd frontend
npm install
npm start
```

## 📋 Demo Credentials

```
Email: john@demo.com
Password: demo123

Email: jane@demo.com
Password: demo123

Email: mike@demo.com
Password: demo123
```

## 🎯 MVP Features Implemented

### ✅ Core Functionality
- [x] User authentication (JWT)
- [x] Kanban board with 4 columns (To Do, In Progress, Review, Done)
- [x] Drag and drop cards between columns
- [x] Create, edit, delete cards
- [x] Card details with description
- [x] Card priorities (low, medium, high, critical)
- [x] Assign users to cards
- [x] Labels with colors
- [x] Comments on cards
- [x] Real-time updates via WebSocket

### 🎨 UI Features
- [x] Modern, responsive design
- [x] Smooth animations
- [x] Color-coded priorities
- [x] User avatars
- [x] Card count per column
- [x] Search and filter cards

### 🔧 Technical Features
- [x] RESTful API
- [x] PostgreSQL database
- [x] Redis caching
- [x] WebSocket for real-time updates
- [x] CORS enabled
- [x] Health checks
- [x] API documentation (Swagger)

## 📁 Project Structure

```
kanban-board/
├── backend/                    # Quarkus backend
│   ├── src/
│   │   ├── main/
│   │   │   ├── java/com/kanban/
│   │   │   │   ├── model/     # JPA entities
│   │   │   │   ├── resource/  # REST endpoints
│   │   │   │   ├── service/   # Business logic
│   │   │   │   └── dto/       # Data transfer objects
│   │   │   └── resources/
│   │   │       ├── application.properties
│   │   │       ├── import.sql # Sample data
│   │   │       └── db/
│   │   │           └── init.sql
│   │   └── test/
│   ├── pom.xml
│   └── Dockerfile
├── frontend/                   # React frontend
│   ├── src/
│   │   ├── components/        # React components
│   │   ├── pages/            # Page components
│   │   ├── services/         # API services
│   │   ├── hooks/            # Custom hooks
│   │   └── App.tsx
│   ├── package.json
│   └── Dockerfile
├── docker-compose.yml
└── README.md
```

## 🔌 API Endpoints

### Authentication
```
POST   /api/auth/login          # Login
POST   /api/auth/register       # Register new user
GET    /api/auth/me             # Get current user
```

### Boards
```
GET    /api/boards              # List all boards
GET    /api/boards/{id}         # Get board details
POST   /api/boards              # Create board
PUT    /api/boards/{id}         # Update board
DELETE /api/boards/{id}         # Delete board
```

### Columns
```
GET    /api/boards/{id}/columns # List columns
POST   /api/boards/{id}/columns # Create column
PUT    /api/columns/{id}        # Update column
DELETE /api/columns/{id}        # Delete column
```

### Cards
```
GET    /api/boards/{id}/cards   # List cards
GET    /api/cards/{id}          # Get card details
POST   /api/columns/{id}/cards  # Create card
PUT    /api/cards/{id}          # Update card
POST   /api/cards/{id}/move     # Move card
DELETE /api/cards/{id}          # Delete card
```

### Comments
```
GET    /api/cards/{id}/comments # List comments
POST   /api/cards/{id}/comments # Create comment
PUT    /api/comments/{id}       # Update comment
DELETE /api/comments/{id}       # Delete comment
```

### Labels
```
GET    /api/boards/{id}/labels  # List labels
POST   /api/boards/{id}/labels  # Create label
PUT    /api/labels/{id}         # Update label
DELETE /api/labels/{id}         # Delete label
```

## 🎬 Demo Script

### 1. Login
```bash
curl -X POST http://localhost:8080/api/auth/login \
  -H "Content-Type: application/json" \
  -d '{"email":"john@demo.com","password":"demo123"}'
```

### 2. Get Boards
```bash
curl http://localhost:8080/api/boards \
  -H "Authorization: Bearer YOUR_TOKEN"
```

### 3. Get Board with Cards
```bash
curl http://localhost:8080/api/boards/55555555-5555-5555-5555-555555555555 \
  -H "Authorization: Bearer YOUR_TOKEN"
```

### 4. Create a New Card
```bash
curl -X POST http://localhost:8080/api/columns/66666666-6666-6666-6666-666666666666/cards \
  -H "Authorization: Bearer YOUR_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "title": "New Feature",
    "description": "Implement new feature",
    "priority": "high"
  }'
```

### 5. Move Card
```bash
curl -X POST http://localhost:8080/api/cards/CARD_ID/move \
  -H "Authorization: Bearer YOUR_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "columnId": "77777777-7777-7777-7777-777777777777",
    "position": 0
  }'
```

## 🎨 Frontend Features

### Board View
- Displays all columns horizontally
- Cards are draggable between columns
- Real-time updates when other users make changes
- Color-coded priority indicators
- User avatars on cards
- Label badges

### Card Detail Modal
- Full card information
- Edit title and description
- Change priority
- Assign/unassign users
- Add/remove labels
- View and add comments
- Delete card

### User Interface
- Clean, modern design
- Responsive layout
- Smooth animations
- Loading states
- Error handling
- Toast notifications

## 🔧 Configuration

### Backend Configuration
Edit `backend/src/main/resources/application.properties`:

```properties
# Database
quarkus.datasource.jdbc.url=jdbc:postgresql://localhost:5432/kanban
quarkus.datasource.username=kanban
quarkus.datasource.password=kanban123

# Redis
quarkus.redis.hosts=redis://localhost:6379

# CORS
quarkus.http.cors.origins=http://localhost:3000

# JWT
mp.jwt.verify.issuer=https://kanban-board.com
```

### Frontend Configuration
Edit `frontend/.env`:

```env
REACT_APP_API_URL=http://localhost:8080
REACT_APP_WS_URL=ws://localhost:8080
```

## 🐛 Troubleshooting

### Backend won't start
```bash
# Check if PostgreSQL is running
docker-compose ps postgres

# Check logs
docker-compose logs backend

# Restart backend
docker-compose restart backend
```

### Frontend won't connect to backend
```bash
# Check CORS settings in application.properties
# Verify API URL in frontend/.env
# Check browser console for errors
```

### Database connection issues
```bash
# Reset database
docker-compose down -v
docker-compose up -d postgres
# Wait 10 seconds
docker-compose up -d backend
```

### WebSocket not working
```bash
# Check Redis is running
docker-compose ps redis

# Restart services
docker-compose restart backend frontend
```

## 📊 Sample Data

The MVP comes with pre-populated data:

- **1 Organization**: Demo Company
- **3 Users**: John Doe (admin), Jane Smith, Mike Johnson
- **1 Board**: Product Development
- **4 Columns**: To Do, In Progress, Review, Done
- **10 Cards**: Distributed across columns
- **4 Labels**: Bug, Feature, Documentation, Enhancement
- **5 Comments**: On various cards

## 🚀 Next Steps

### Immediate Enhancements
1. Add file attachments
2. Implement notifications
3. Add activity logs
4. Create user profiles
5. Add board templates

### Future Features
1. Multiple boards per organization
2. Board permissions
3. Card due dates
4. Time tracking
5. Reporting and analytics
6. Email notifications
7. Mobile app

## 📝 Development Tips

### Hot Reload
- Backend: Quarkus dev mode automatically reloads on code changes
- Frontend: React dev server hot reloads on save

### Debugging
- Backend: Use IntelliJ IDEA or VS Code with Java debugger
- Frontend: Use Chrome DevTools or React DevTools

### Testing
```bash
# Backend tests
cd backend
./mvnw test

# Frontend tests
cd frontend
npm test
```

### Database Access
```bash
# Connect to PostgreSQL
docker exec -it kanban-postgres psql -U kanban -d kanban

# View tables
\dt

# Query data
SELECT * FROM boards;
SELECT * FROM cards;
```

## 🎯 Impressing Your Colleagues

### Demo Flow (5 minutes)

1. **Show the Board** (1 min)
   - Open http://localhost:3000
   - Login as john@demo.com
   - Show the kanban board with cards

2. **Drag and Drop** (1 min)
   - Drag a card from "To Do" to "In Progress"
   - Show smooth animation
   - Explain real-time updates

3. **Card Details** (1 min)
   - Click on a card
   - Show full details, comments, labels
   - Add a new comment
   - Assign a user

4. **Create New Card** (1 min)
   - Click "Add Card" in any column
   - Fill in title and description
   - Set priority and labels
   - Show it appears immediately

5. **Real-time Collaboration** (1 min)
   - Open another browser window
   - Login as jane@demo.com
   - Make changes in one window
   - Show updates in the other window instantly

### Key Talking Points

✨ **"This is built with enterprise-grade technology"**
- Quarkus for high performance
- PostgreSQL for reliability
- Redis for caching
- WebSocket for real-time updates

🚀 **"It's production-ready"**
- Docker containerized
- Health checks
- API documentation
- Comprehensive error handling

🎨 **"Modern user experience"**
- Smooth drag and drop
- Real-time collaboration
- Responsive design
- Intuitive interface

🔒 **"Security built-in"**
- JWT authentication
- Password hashing
- CORS protection
- Input validation

📈 **"Scalable architecture"**
- Microservices ready
- Horizontal scaling
- Caching layer
- Database optimization

## 📞 Support

For issues or questions:
- Check the logs: `docker-compose logs`
- Review the API docs: http://localhost:8080/swagger-ui
- Check the architecture documentation in the `/docs` folder

## 🎉 Success!

You now have a working kanban board MVP that demonstrates:
- Modern web application architecture
- Real-time collaboration
- Clean, professional UI
- Enterprise-grade technology stack
- Production-ready code structure

**Ready to impress your colleagues!** 🚀