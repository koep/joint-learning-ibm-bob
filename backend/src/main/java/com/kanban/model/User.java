package com.kanban.model;

import io.quarkus.hibernate.orm.panache.PanacheEntityBase;
import jakarta.persistence.*;
import java.time.Instant;
import java.util.UUID;

@Entity
@Table(name = "users")
public class User extends PanacheEntityBase {
    
    @Id
    @GeneratedValue
    public UUID id;
    
    @Column(name = "organization_id")
    public UUID organizationId;
    
    public String email;
    
    @Column(name = "password_hash")
    public String passwordHash;
    
    @Column(name = "first_name")
    public String firstName;
    
    @Column(name = "last_name")
    public String lastName;
    
    public String role;
    
    @Column(name = "is_active")
    public Boolean isActive = true;
    
    @Column(name = "created_at")
    public Instant createdAt = Instant.now();
    
    @Column(name = "updated_at")
    public Instant updatedAt = Instant.now();
    
    @PreUpdate
    public void preUpdate() {
        updatedAt = Instant.now();
    }
}