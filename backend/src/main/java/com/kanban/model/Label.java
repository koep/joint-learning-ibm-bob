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
