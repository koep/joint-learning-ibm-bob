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
