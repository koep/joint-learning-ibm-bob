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
