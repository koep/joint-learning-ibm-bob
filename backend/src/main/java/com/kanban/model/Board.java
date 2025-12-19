package com.kanban.model;

import io.quarkus.hibernate.orm.panache.PanacheEntityBase;
import jakarta.persistence.*;
import java.time.Instant;
import java.util.UUID;

@Entity
@Table(name = "boards")
public class Board extends PanacheEntityBase {
    
    @Id
    @GeneratedValue
    public UUID id;
    
    @Column(name = "organization_id")
    public UUID organizationId;
    
    public String name;
    
    public String description;
    
    @Column(name = "created_by")
    public UUID createdBy;
    
    @Column(name = "created_at")
    public Instant createdAt = Instant.now();
    
    @Column(name = "updated_at")
    public Instant updatedAt = Instant.now();
    
    @PreUpdate
    public void preUpdate() {
        updatedAt = Instant.now();
    }
}