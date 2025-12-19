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
