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
        
        List<BoardColumn> columns = BoardColumn.find("boardId", id).list();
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
