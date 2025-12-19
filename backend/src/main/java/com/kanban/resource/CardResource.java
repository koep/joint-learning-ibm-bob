package com.kanban.resource;

import com.kanban.model.*;
import jakarta.transaction.Transactional;
import jakarta.ws.rs.*;
import jakarta.ws.rs.core.MediaType;
import jakarta.ws.rs.core.Response;
import java.time.Instant;
import java.util.*;

@Path("/api/cards")
@Produces(MediaType.APPLICATION_JSON)
@Consumes(MediaType.APPLICATION_JSON)
public class CardResource {
    
    @GET
    public List<Card> listCards() {
        return Card.listAll();
    }
    
    @GET
    @Path("/{id}")
    public Response getCard(@PathParam("id") UUID id) {
        Card card = Card.findById(id);
        if (card == null) return Response.status(404).build();
        
        List<Comment> comments = Comment.find("cardId", id).list();
        
        Map<String, Object> response = new HashMap<>();
        response.put("card", card);
        response.put("comments", comments);
        
        return Response.ok(response).build();
    }
    
    @POST
    @Transactional
    public Response createCard(Card card) {
        card.createdAt = Instant.now();
        card.updatedAt = Instant.now();
        card.persist();
        return Response.status(201).entity(card).build();
    }
    
    @PUT
    @Path("/{id}")
    @Transactional
    public Response updateCard(@PathParam("id") UUID id, Card updatedCard) {
        Card card = Card.findById(id);
        if (card == null) return Response.status(404).build();
        
        card.title = updatedCard.title;
        card.description = updatedCard.description;
        card.columnId = updatedCard.columnId;
        card.position = updatedCard.position;
        card.priority = updatedCard.priority;
        card.updatedAt = Instant.now();
        
        return Response.ok(card).build();
    }
    
    @DELETE
    @Path("/{id}")
    @Transactional
    public Response deleteCard(@PathParam("id") UUID id) {
        Card card = Card.findById(id);
        if (card == null) return Response.status(404).build();
        
        card.delete();
        return Response.noContent().build();
    }
    
    @POST
    @Path("/{id}/comments")
    @Transactional
    public Response addComment(@PathParam("id") UUID id, Comment comment) {
        Card card = Card.findById(id);
        if (card == null) return Response.status(404).build();
        
        comment.cardId = id;
        comment.createdAt = Instant.now();
        comment.persist();
        
        return Response.status(201).entity(comment).build();
    }
}
