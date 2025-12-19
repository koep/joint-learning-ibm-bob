package com.kanban.model;

import io.quarkus.hibernate.orm.panache.PanacheEntityBase;
import jakarta.persistence.*;
import java.time.Instant;
import java.util.UUID;

@Entity
@Table(name = "organizations")
public class Organization extends PanacheEntityBase {
    
    @Id
    @GeneratedValue
    public UUID id;
    
    @Column(nullable = false)
    public String name;
    
    @Column(nullable = false, unique = true)
    public String slug;
    
    @Column(name = "created_at")
    public Instant createdAt = Instant.now();
    
    @Column(name = "updated_at")
    public Instant updatedAt = Instant.now();
    
    @PreUpdate
    public void preUpdate() {
        updatedAt = Instant.now();
    }
}