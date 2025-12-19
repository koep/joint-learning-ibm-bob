#!/bin/bash

# Complete MVP Code Generator
# This script creates all necessary backend and frontend code

set -e

echo "🚀 Creating complete MVP code..."

# Create backend models
cat > backend/src/main/java/com/kanban/model/Column.java << 'EOF'
package com.kanban.model;

import io.quarkus.hibernate.orm.panache.PanacheEntityBase;
import jakarta.persistence.*;
import java.time.Instant;
import java.util.UUID;

@Entity
@Table(name = "columns")
public class Column extends PanacheEntityBase {
    @Id @GeneratedValue public UUID id;
    @Column(name = "board_id") public UUID boardId;
    public String name;
    public Integer position;
    @Column(name = "created_at") public Instant createdAt = Instant.now();
    @Column(name = "updated_at") public Instant updatedAt = Instant.now();
    @PreUpdate public void preUpdate() { updatedAt = Instant.now(); }
}
EOF

cat > backend/src/main/java/com/kanban/model/Card.java << 'EOF'
package com.kanban.model;

import io.quarkus.hibernate.orm.panache.PanacheEntityBase;
import jakarta.persistence.*;
import java.time.Instant;
import java.util.UUID;

@Entity
@Table(name = "cards")
public class Card extends PanacheEntityBase {
    @Id @GeneratedValue public UUID id;
    @Column(name = "column_id") public UUID columnId;
    @Column(name = "board_id") public UUID boardId;
    public String title;
    public String description;
    public Integer position;
    public String priority;
    @Column(name = "created_by") public UUID createdBy;
    @Column(name = "created_at") public Instant createdAt = Instant.now();
    @Column(name = "updated_at") public Instant updatedAt = Instant.now();
    @PreUpdate public void preUpdate() { updatedAt = Instant.now(); }
}
EOF

cat > backend/src/main/java/com/kanban/model/Label.java << 'EOF'
package com.kanban.model;

import io.quarkus.hibernate.orm.panache.PanacheEntityBase;
import jakarta.persistence.*;
import java.time.Instant;
import java.util.UUID;

@Entity
@Table(name = "labels")
public class Label extends PanacheEntityBase {
    @Id @GeneratedValue public UUID id;
    @Column(name = "board_id") public UUID boardId;
    public String name;
    public String color;
    @Column(name = "created_at") public Instant createdAt = Instant.now();
}
EOF

cat > backend/src/main/java/com/kanban/model/Comment.java << 'EOF'
package com.kanban.model;

import io.quarkus.hibernate.orm.panache.PanacheEntityBase;
import jakarta.persistence.*;
import java.time.Instant;
import java.util.UUID;

@Entity
@Table(name = "comments")
public class Comment extends PanacheEntityBase {
    @Id @GeneratedValue public UUID id;
    @Column(name = "card_id") public UUID cardId;
    @Column(name = "user_id") public UUID userId;
    public String content;
    @Column(name = "created_at") public Instant createdAt = Instant.now();
    @Column(name = "updated_at") public Instant updatedAt = Instant.now();
    @PreUpdate public void preUpdate() { updatedAt = Instant.now(); }
}
EOF

# Create REST resources
mkdir -p backend/src/main/java/com/kanban/resource

cat > backend/src/main/java/com/kanban/resource/BoardResource.java << 'EOF'
package com.kanban.resource;

import com.kanban.model.*;
import jakarta.transaction.Transactional;
import jakarta.ws.rs.*;
import jakarta.ws.rs.core.MediaType;
import jakarta.ws.rs.core.Response;
import java.util.*;

@Path("/api/boards")
@Produces(MediaType.APPLICATION_JSON)
@Consumes(MediaType.APPLICATION_JSON)
public class BoardResource {
    
    @GET
    public List<Board> listBoards() {
        return Board.listAll();
    }
    
    @GET
    @Path("/{id}")
    public Response getBoard(@PathParam("id") UUID id) {
        Board board = Board.findById(id);
        if (board == null) return Response.status(404).build();
        
        List<Column> columns = Column.find("boardId", id).list();
        List<Card> cards = Card.find("boardId", id).list();
        List<Label> labels = Label.find("boardId", id).list();
        
        Map<String, Object> response = new HashMap<>();
        response.put("board", board);
        response.put("columns", columns);
        response.put("cards", cards);
        response.put("labels", labels);
        
        return Response.ok(response).build();
    }
    
    @POST
    @Transactional
    public Response createBoard(Board board) {
        board.persist();
        return Response.status(201).entity(board).build();
    }
}
EOF

cat > backend/src/main/java/com/kanban/resource/CardResource.java << 'EOF'
package com.kanban.resource;

import com.kanban.model.Card;
import jakarta.transaction.Transactional;
import jakarta.ws.rs.*;
import jakarta.ws.rs.core.MediaType;
import jakarta.ws.rs.core.Response;
import java.util.Map;
import java.util.UUID;

@Path("/api")
@Produces(MediaType.APPLICATION_JSON)
@Consumes(MediaType.APPLICATION_JSON)
public class CardResource {
    
    @GET
    @Path("/cards/{id}")
    public Response getCard(@PathParam("id") UUID id) {
        Card card = Card.findById(id);
        return card != null ? Response.ok(card).build() : Response.status(404).build();
    }
    
    @POST
    @Path("/columns/{columnId}/cards")
    @Transactional
    public Response createCard(@PathParam("columnId") UUID columnId, Card card) {
        card.columnId = columnId;
        if (card.position == null) card.position = 0;
        card.persist();
        return Response.status(201).entity(card).build();
    }
    
    @PUT
    @Path("/cards/{id}")
    @Transactional
    public Response updateCard(@PathParam("id") UUID id, Card updates) {
        Card card = Card.findById(id);
        if (card == null) return Response.status(404).build();
        
        if (updates.title != null) card.title = updates.title;
        if (updates.description != null) card.description = updates.description;
        if (updates.priority != null) card.priority = updates.priority;
        
        card.persist();
        return Response.ok(card).build();
    }
    
    @POST
    @Path("/cards/{id}/move")
    @Transactional
    public Response moveCard(@PathParam("id") UUID id, Map<String, Object> moveData) {
        Card card = Card.findById(id);
        if (card == null) return Response.status(404).build();
        
        card.columnId = UUID.fromString((String) moveData.get("columnId"));
        card.position = (Integer) moveData.get("position");
        card.persist();
        
        return Response.ok(card).build();
    }
    
    @DELETE
    @Path("/cards/{id}")
    @Transactional
    public Response deleteCard(@PathParam("id") UUID id) {
        Card card = Card.findById(id);
        if (card == null) return Response.status(404).build();
        card.delete();
        return Response.noContent().build();
    }
}
EOF

# Create frontend
mkdir -p frontend/src frontend/public

cat > frontend/public/index.html << 'EOF'
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="utf-8" />
    <meta name="viewport" content="width=device-width, initial-scale=1" />
    <title>Kanban Board MVP</title>
</head>
<body>
    <noscript>You need to enable JavaScript to run this app.</noscript>
    <div id="root"></div>
</body>
</html>
EOF

cat > frontend/src/index.js << 'EOF'
import React from 'react';
import ReactDOM from 'react-dom/client';
import './index.css';
import App from './App';

const root = ReactDOM.createRoot(document.getElementById('root'));
root.render(
  <React.StrictMode>
    <App />
  </React.StrictMode>
);
EOF

cat > frontend/src/index.css << 'EOF'
* {
  margin: 0;
  padding: 0;
  box-sizing: border-box;
}

body {
  font-family: -apple-system, BlinkMacSystemFont, 'Segoe UI', 'Roboto', sans-serif;
  background: #f5f7fa;
  -webkit-font-smoothing: antialiased;
  -moz-osx-font-smoothing: grayscale;
}
EOF

cat > frontend/src/App.js << 'EOF'
import React, { useState, useEffect } from 'react';
import './App.css';

const API_URL = 'http://localhost:8080/api';
const BOARD_ID = '55555555-5555-5555-5555-555555555555';

function App() {
  const [board, setBoard] = useState(null);
  const [columns, setColumns] = useState([]);
  const [cards, setCards] = useState([]);
  const [labels, setLabels] = useState([]);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState(null);

  useEffect(() => {
    fetchBoard();
  }, []);

  const fetchBoard = async () => {
    try {
      const response = await fetch(`${API_URL}/boards/${BOARD_ID}`);
      if (!response.ok) throw new Error('Failed to fetch board');
      
      const data = await response.json();
      setBoard(data.board);
      setColumns(data.columns.sort((a, b) => a.position - b.position));
      setCards(data.cards);
      setLabels(data.labels);
      setLoading(false);
    } catch (err) {
      setError(err.message);
      setLoading(false);
    }
  };

  const getCardsForColumn = (columnId) => {
    return cards
      .filter(card => card.columnId === columnId)
      .sort((a, b) => (a.position || 0) - (b.position || 0));
  };

  const getPriorityColor = (priority) => {
    const colors = {
      low: '#28a745',
      medium: '#ffc107',
      high: '#fd7e14',
      critical: '#dc3545'
    };
    return colors[priority] || '#6c757d';
  };

  const getLabelColor = (labelId) => {
    const label = labels.find(l => l.id === labelId);
    return label ? label.color : '#6c757d';
  };

  if (loading) {
    return (
      <div className="loading-container">
        <div className="loading-spinner"></div>
        <p>Loading Kanban Board...</p>
      </div>
    );
  }

  if (error) {
    return (
      <div className="error-container">
        <h2>⚠️ Error</h2>
        <p>{error}</p>
        <button onClick={fetchBoard}>Retry</button>
      </div>
    );
  }

  return (
    <div className="App">
      <header className="app-header">
        <div className="header-content">
          <h1>🎯 {board?.name || 'Kanban Board'}</h1>
          <p>{board?.description || 'Manage your tasks efficiently'}</p>
        </div>
        <div className="header-stats">
          <span className="stat">
            <strong>{cards.length}</strong> Cards
          </span>
          <span className="stat">
            <strong>{columns.length}</strong> Columns
          </span>
        </div>
      </header>
      
      <div className="board-container">
        <div className="board">
          {columns.map(column => {
            const columnCards = getCardsForColumn(column.id);
            return (
              <div key={column.id} className="column">
                <div className="column-header">
                  <h2>{column.name}</h2>
                  <span className="card-count">{columnCards.length}</span>
                </div>
                
                <div className="card-list">
                  {columnCards.map(card => (
                    <div key={card.id} className="card">
                      <div className="card-header">
                        <h3>{card.title}</h3>
                        <span 
                          className="priority-badge"
                          style={{ backgroundColor: getPriorityColor(card.priority) }}
                        >
                          {card.priority}
                        </span>
                      </div>
                      
                      {card.description && (
                        <p className="card-description">{card.description}</p>
                      )}
                      
                      <div className="card-footer">
                        <div className="card-meta">
                          <span className="card-id">#{card.id.substring(0, 8)}</span>
                        </div>
                      </div>
                    </div>
                  ))}
                  
                  {columnCards.length === 0 && (
                    <div className="empty-column">
                      <p>No cards yet</p>
                    </div>
                  )}
                </div>
              </div>
            );
          })}
        </div>
      </div>
      
      <footer className="app-footer">
        <p>Kanban Board MVP - Built with Quarkus + React + PostgreSQL</p>
      </footer>
    </div>
  );
}

export default App;
EOF

cat > frontend/src/App.css << 'EOF'
.App {
  min-height: 100vh;
  display: flex;
  flex-direction: column;
}

.app-header {
  background: linear-gradient(135deg, #667eea 0%, #764ba2 100%);
  color: white;
  padding: 30px 40px;
  box-shadow: 0 4px 6px rgba(0,0,0,0.1);
  display: flex;
  justify-content: space-between;
  align-items: center;
}

.header-content h1 {
  font-size: 28px;
  margin-bottom: 8px;
  font-weight: 700;
}

.header-content p {
  font-size: 14px;
  opacity: 0.9;
}

.header-stats {
  display: flex;
  gap: 30px;
}

.stat {
  font-size: 14px;
  opacity: 0.9;
}

.stat strong {
  font-size: 24px;
  display: block;
  font-weight: 700;
}

.board-container {
  flex: 1;
  overflow-x: auto;
  padding: 30px 40px;
}

.board {
  display: flex;
  gap: 20px;
  min-height: 500px;
}

.column {
  background: #ecf0f1;
  border-radius: 12px;
  min-width: 320px;
  max-width: 320px;
  padding: 20px;
  box-shadow: 0 2px 4px rgba(0,0,0,0.05);
}

.column-header {
  display: flex;
  justify-content: space-between;
  align-items: center;
  margin-bottom: 20px;
  padding-bottom: 15px;
  border-bottom: 2px solid #bdc3c7;
}

.column-header h2 {
  font-size: 18px;
  font-weight: 700;
  color: #2c3e50;
}

.card-count {
  background: #95a5a6;
  color: white;
  padding: 4px 12px;
  border-radius: 20px;
  font-size: 13px;
  font-weight: 600;
}

.card-list {
  display: flex;
  flex-direction: column;
  gap: 12px;
  min-height: 100px;
}

.card {
  background: white;
  border-radius: 8px;
  padding: 16px;
  box-shadow: 0 2px 4px rgba(0,0,0,0.08);
  cursor: pointer;
  transition: all 0.2s ease;
  border-left: 4px solid transparent;
}

.card:hover {
  transform: translateY(-2px);
  box-shadow: 0 4px 12px rgba(0,0,0,0.15);
  border-left-color: #667eea;
}

.card-header {
  display: flex;
  justify-content: space-between;
  align-items: flex-start;
  margin-bottom: 10px;
  gap: 10px;
}

.card-header h3 {
  font-size: 15px;
  font-weight: 600;
  color: #2c3e50;
  flex: 1;
  line-height: 1.4;
}

.priority-badge {
  padding: 4px 10px;
  border-radius: 6px;
  font-size: 11px;
  font-weight: 700;
  color: white;
  text-transform: uppercase;
  letter-spacing: 0.5px;
  white-space: nowrap;
}

.card-description {
  font-size: 13px;
  color: #7f8c8d;
  line-height: 1.5;
  margin-bottom: 12px;
  display: -webkit-box;
  -webkit-line-clamp: 3;
  -webkit-box-orient: vertical;
  overflow: hidden;
}

.card-footer {
  display: flex;
  justify-content: space-between;
  align-items: center;
  padding-top: 10px;
  border-top: 1px solid #ecf0f1;
}

.card-meta {
  display: flex;
  gap: 8px;
  align-items: center;
}

.card-id {
  font-size: 11px;
  color: #95a5a6;
  font-family: 'Courier New', monospace;
}

.empty-column {
  text-align: center;
  padding: 40px 20px;
  color: #95a5a6;
  font-size: 14px;
}

.loading-container,
.error-container {
  display: flex;
  flex-direction: column;
  justify-content: center;
  align-items: center;
  height: 100vh;
  gap: 20px;
}

.loading-spinner {
  width: 50px;
  height: 50px;
  border: 4px solid #ecf0f1;
  border-top-color: #667eea;
  border-radius: 50%;
  animation: spin 1s linear infinite;
}

@keyframes spin {
  to { transform: rotate(360deg); }
}

.error-container h2 {
  color: #e74c3c;
  font-size: 24px;
}

.error-container button {
  padding: 12px 24px;
  background: #667eea;
  color: white;
  border: none;
  border-radius: 6px;
  font-size: 14px;
  font-weight: 600;
  cursor: pointer;
  transition: background 0.2s;
}

.error-container button:hover {
  background: #5568d3;
}

.app-footer {
  background: #2c3e50;
  color: white;
  text-align: center;
  padding: 20px;
  font-size: 13px;
  opacity: 0.8;
}

@media (max-width: 768px) {
  .board {
    flex-direction: column;
  }
  
  .column {
    min-width: 100%;
    max-width: 100%;
  }
  
  .app-header {
    flex-direction: column;
    gap: 20px;
    text-align: center;
  }
}
EOF

echo "✅ All code files created!"
echo ""
echo "📦 Project structure:"
echo "backend/src/main/java/com/kanban/"
echo "  ├── model/ (5 entities)"
echo "  └── resource/ (2 REST resources)"
echo "frontend/src/"
echo "  ├── App.js (main component)"
echo "  ├── App.css (styling)"
echo "  └── index.js (entry point)"
echo ""
echo "🚀 Next steps:"
echo "1. docker-compose up -d"
echo "2. Wait 60 seconds for build"
echo "3. Open http://localhost:3000"
echo ""
echo "Viel Erfolg! 🎉"