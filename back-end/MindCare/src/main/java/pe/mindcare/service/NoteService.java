package pe.mindcare.service;

import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import pe.mindcare.dto.request.NoteRequest;
import pe.mindcare.dto.response.NoteResponse;
import pe.mindcare.entity.Note;
import pe.mindcare.exception.NotFoundException;
import pe.mindcare.repository.NoteRepository;

import java.time.Instant;
import java.util.List;
import java.util.UUID;

@Service
@RequiredArgsConstructor
public class NoteService {

    private final NoteRepository noteRepository;

    public List<NoteResponse> findAll(String userId) {
        return noteRepository.findByUserId(userId).stream()
                .map(NoteResponse::from)
                .toList();
    }

    public NoteResponse create(String userId, NoteRequest request) {
        Instant now = Instant.now();
        Note note = Note.builder()
                .id(UUID.randomUUID().toString())
                .userId(userId)
                .text(request.getText().trim())
                .createdAt(now)
                .updatedAt(now)
                .build();

        noteRepository.save(note);
        return NoteResponse.from(note);
    }

    public NoteResponse update(String userId, String noteId, NoteRequest request) {
        Note note = findOwned(userId, noteId);
        note.setText(request.getText().trim());
        note.setUpdatedAt(Instant.now());
        noteRepository.save(note);
        return NoteResponse.from(note);
    }

    public void delete(String userId, String noteId) {
        Note note = findOwned(userId, noteId);
        noteRepository.deleteById(note.getId());
    }

    private Note findOwned(String userId, String noteId) {
        return noteRepository.findById(noteId)
                .filter(found -> found.getUserId().equals(userId))
                .orElseThrow(() -> new NotFoundException("La nota no existe."));
    }
}
