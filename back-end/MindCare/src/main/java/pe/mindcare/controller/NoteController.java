package pe.mindcare.controller;

import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;
import org.springframework.http.HttpStatus;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;
import pe.mindcare.dto.request.NoteRequest;
import pe.mindcare.dto.response.NoteResponse;
import pe.mindcare.service.NoteService;

import java.util.List;

@RestController
@RequestMapping("/api/notes")
@RequiredArgsConstructor
public class NoteController {

    private final NoteService noteService;

    @GetMapping
    public List<NoteResponse> list(@AuthenticationPrincipal String userId) {
        return noteService.findAll(userId);
    }

    @PostMapping
    @ResponseStatus(HttpStatus.CREATED)
    public NoteResponse create(@AuthenticationPrincipal String userId,
                               @Valid @RequestBody NoteRequest request) {
        return noteService.create(userId, request);
    }

    @PutMapping("/{id}")
    public NoteResponse update(@AuthenticationPrincipal String userId,
                               @PathVariable String id,
                               @Valid @RequestBody NoteRequest request) {
        return noteService.update(userId, id, request);
    }

    @DeleteMapping("/{id}")
    @ResponseStatus(HttpStatus.NO_CONTENT)
    public void delete(@AuthenticationPrincipal String userId,
                       @PathVariable String id) {
        noteService.delete(userId, id);
    }
}
