package pe.mindcare.repository;

import com.google.cloud.firestore.DocumentSnapshot;
import com.google.cloud.firestore.Firestore;
import com.google.cloud.firestore.QuerySnapshot;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Repository;
import pe.mindcare.entity.Note;

import java.util.Comparator;
import java.util.HashMap;
import java.util.List;
import java.util.Map;
import java.util.Optional;

@Repository
@RequiredArgsConstructor
public class NoteRepository {

    private static final String COLLECTION = "notes";

    private final Firestore firestore;

    public Note save(Note note) {
        Map<String, Object> data = new HashMap<>();
        data.put("userId", note.getUserId());
        data.put("text", note.getText());
        data.put("createdAt", FirestoreSupport.toDate(note.getCreatedAt()));
        data.put("updatedAt", FirestoreSupport.toDate(note.getUpdatedAt()));

        FirestoreSupport.await(
                firestore.collection(COLLECTION).document(note.getId()).set(data));

        return note;
    }

    public Optional<Note> findById(String id) {
        DocumentSnapshot document = FirestoreSupport.await(
                firestore.collection(COLLECTION).document(id).get());
        return document.exists() ? Optional.of(toNote(document)) : Optional.empty();
    }

    public List<Note> findByUserId(String userId) {
        QuerySnapshot result = FirestoreSupport.await(
                firestore.collection(COLLECTION)
                        .whereEqualTo("userId", userId)
                        .get());

        return result.getDocuments().stream()
                .map(this::toNote)
                .sorted(Comparator.comparing(Note::getCreatedAt).reversed())
                .toList();
    }

    public void deleteById(String id) {
        FirestoreSupport.await(
                firestore.collection(COLLECTION).document(id).delete());
    }

    private Note toNote(DocumentSnapshot document) {
        return Note.builder()
                .id(document.getId())
                .userId(document.getString("userId"))
                .text(document.getString("text"))
                .createdAt(FirestoreSupport.createdAt(document))
                .updatedAt(FirestoreSupport.toInstant(document.getDate("updatedAt")))
                .build();
    }
}
