package com.kanban.model;

import io.quarkus.hibernate.orm.panache.PanacheEntityBase;
import jakarta.persistence.*;
import java.time.Instant;
import java.util.UUID;

@Entity
@Table(name = "columns")
public class BoardColumn extends PanacheEntityBase {
    
    @Id
    @GeneratedValue
    public UUID id;
    
    @Column(name = "board_id")
    public UUID boardId;
    
    public String name;
    
    public Integer position;
    
    @Column(name = "created_at")
    public Instant createdAt = Instant.now();
    
    @Column(name = "updated_at")
    public Instant updatedAt = Instant.now();
    
    @PreUpdate
    public void preUpdate() {
        updatedAt = Instant.now();
    }
}