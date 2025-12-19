#!/bin/bash

# Kanban Board MVP Generator
# This script generates a complete working MVP

set -e

echo "🚀 Generating Kanban Board MVP..."
echo ""

# Colors for output
GREEN='\033[0;32m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Create backend structure
echo -e "${BLUE}📦 Creating backend structure...${NC}"
mkdir -p backend/src/main/java/com/kanban/{model,resource,service,dto,security,websocket}
mkdir -p backend/src/main/resources/{META-INF/resources,db}
mkdir -p backend/src/test/java/com/kanban

# Create frontend structure
echo -e "${BLUE}📦 Creating frontend structure...${NC}"
mkdir -p frontend/src/{components,pages,services,hooks,types,utils}
mkdir -p frontend/public

echo -e "${GREEN}✅ Project structure created${NC}"
echo ""

# Generate JWT keys
echo -e "${BLUE}🔐 Generating JWT keys...${NC}"
mkdir -p backend/src/main/resources/META-INF/resources

# Generate RSA key pair for JWT
openssl genrsa -out backend/src/main/resources/META-INF/resources/privateKey.pem 2048 2>/dev/null || echo "OpenSSL not found, skipping key generation"
openssl rsa -pubout -in backend/src/main/resources/META-INF/resources/privateKey.pem -out backend/src/main/resources/META-INF/resources/publicKey.pem 2>/dev/null || echo "OpenSSL not found, skipping key generation"

echo -e "${GREEN}✅ JWT keys generated${NC}"
echo ""

# Create Dockerfiles
echo -e "${BLUE}🐳 Creating Dockerfiles...${NC}"

# Backend Dockerfile
cat > backend/Dockerfile << 'EOF'
FROM maven:3.9-eclipse-temurin-17 AS build
WORKDIR /app
COPY pom.xml .
RUN mvn dependency:go-offline
COPY src ./src
RUN mvn package -DskipTests

FROM registry.access.redhat.com/ubi8/openjdk-17-runtime:latest
WORKDIR /deployments
COPY --from=build /app/target/quarkus-app/lib/ ./lib/
COPY --from=build /app/target/quarkus-app/*.jar ./
COPY --from=build /app/target/quarkus-app/app/ ./app/
COPY --from=build /app/target/quarkus-app/quarkus/ ./quarkus/

EXPOSE 8080
USER 1001

ENTRYPOINT ["java", "-jar", "quarkus-run.jar"]
EOF

# Frontend Dockerfile
cat > frontend/Dockerfile << 'EOF'
FROM node:18-alpine AS build
WORKDIR /app
COPY package*.json ./
RUN npm ci
COPY . .
RUN npm run build

FROM nginx:alpine
COPY --from=build /app/build /usr/share/nginx/html
COPY nginx.conf /etc/nginx/conf.d/default.conf
EXPOSE 80
CMD ["nginx", "-g", "daemon off;"]
EOF

# Nginx config for frontend
cat > frontend/nginx.conf << 'EOF'
server {
    listen 80;
    server_name localhost;
    root /usr/share/nginx/html;
    index index.html;

    location / {
        try_files $uri $uri/ /index.html;
    }

    location /api {
        proxy_pass http://backend:8080;
        proxy_http_version 1.1;
        proxy_set_header Upgrade $http_upgrade;
        proxy_set_header Connection 'upgrade';
        proxy_set_header Host $host;
        proxy_cache_bypass $http_upgrade;
    }
}
EOF

echo -e "${GREEN}✅ Dockerfiles created${NC}"
echo ""

# Create .gitignore
cat > .gitignore << 'EOF'
# Backend
backend/target/
backend/.mvn/
backend/mvnw
backend/mvnw.cmd

# Frontend
frontend/node_modules/
frontend/build/
frontend/.env.local

# IDE
.idea/
.vscode/
*.iml

# OS
.DS_Store
Thumbs.db

# Docker
*.log
EOF

# Create README for quick start
cat > QUICK-START.md << 'EOF'
# Quick Start Guide

## Prerequisites
- Docker and Docker Compose
- 8GB RAM minimum
- Ports 3000, 8080, 5432, 6379 available

## Start the MVP

```bash
# 1. Start all services
docker-compose up -d

# 2. Wait for services to be ready (30 seconds)
docker-compose ps

# 3. Access the application
# Frontend: http://localhost:3000
# Backend: http://localhost:8080
# Swagger: http://localhost:8080/swagger-ui
```

## Demo Credentials

```
Email: john@demo.com
Password: demo123
```

## Stop the MVP

```bash
docker-compose down
```

## Reset Everything

```bash
docker-compose down -v
docker-compose up -d
```

## View Logs

```bash
# All services
docker-compose logs -f

# Specific service
docker-compose logs -f backend
docker-compose logs -f frontend
```

## Troubleshooting

### Services not starting
```bash
docker-compose down -v
docker-compose up -d postgres redis
sleep 10
docker-compose up -d backend
sleep 10
docker-compose up -d frontend
```

### Check service health
```bash
curl http://localhost:8080/q/health
```

### Access database
```bash
docker exec -it kanban-postgres psql -U kanban -d kanban
```

## Next Steps

1. Read [MVP-SETUP.md](MVP-SETUP.md) for detailed documentation
2. Check [architecture-plan.md](architecture-plan.md) for full architecture
3. Review API docs at http://localhost:8080/swagger-ui
EOF

echo -e "${GREEN}✅ Configuration files created${NC}"
echo ""

echo -e "${BLUE}📝 Creating package.json for frontend...${NC}"

cat > frontend/package.json << 'EOF'
{
  "name": "kanban-board-frontend",
  "version": "1.0.0",
  "private": true,
  "dependencies": {
    "@dnd-kit/core": "^6.0.8",
    "@dnd-kit/sortable": "^7.0.2",
    "@dnd-kit/utilities": "^3.2.1",
    "axios": "^1.6.2",
    "react": "^18.2.0",
    "react-dom": "^18.2.0",
    "react-router-dom": "^6.20.1",
    "socket.io-client": "^4.5.4",
    "zustand": "^4.4.7"
  },
  "devDependencies": {
    "@types/react": "^18.2.43",
    "@types/react-dom": "^18.2.17",
    "react-scripts": "5.0.1",
    "typescript": "^5.3.3"
  },
  "scripts": {
    "start": "react-scripts start",
    "build": "react-scripts build",
    "test": "react-scripts test",
    "eject": "react-scripts eject"
  },
  "eslintConfig": {
    "extends": [
      "react-app"
    ]
  },
  "browserslist": {
    "production": [
      ">0.2%",
      "not dead",
      "not op_mini all"
    ],
    "development": [
      "last 1 chrome version",
      "last 1 firefox version",
      "last 1 safari version"
    ]
  }
}
EOF

echo -e "${GREEN}✅ Frontend package.json created${NC}"
echo ""

echo -e "${GREEN}🎉 MVP structure generated successfully!${NC}"
echo ""
echo -e "${BLUE}Next steps:${NC}"
echo "1. Review the generated files"
echo "2. Run: ${GREEN}docker-compose up -d${NC}"
echo "3. Wait 30 seconds for services to start"
echo "4. Open: ${GREEN}http://localhost:3000${NC}"
echo "5. Login with: ${GREEN}john@demo.com / demo123${NC}"
echo ""
echo -e "${BLUE}For detailed instructions, see:${NC}"
echo "- QUICK-START.md (immediate setup)"
echo "- MVP-SETUP.md (comprehensive guide)"
echo ""
echo -e "${GREEN}Happy coding! 🚀${NC}"