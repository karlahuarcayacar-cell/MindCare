package pe.mindcare.repository;

import com.google.cloud.firestore.DocumentSnapshot;
import com.google.cloud.firestore.Firestore;
import com.google.cloud.firestore.QuerySnapshot;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Repository;
import pe.mindcare.entity.MoodEntry;

import java.util.Comparator;
import java.util.HashMap;
import java.util.List;
import java.util.Map;
import java.util.Optional;

@Repository
@RequiredArgsConstructor
public class MoodRepository {

    private static final String COLLECTION = "moods";

    private final Firestore firestore;

    public MoodEntry save(MoodEntry mood) {
        Map<String, Object> data = new HashMap<>();
        data.put("userId", mood.getUserId());
        data.put("rating", mood.getRating());
        data.put("note", mood.getNote());
        data.put("createdAt", FirestoreSupport.toDate(mood.getCreatedAt()));

        FirestoreSupport.await(
                firestore.collection(COLLECTION).document(mood.getId()).set(data));

        return mood;
    }

    public Optional<MoodEntry> findById(String id) {
        DocumentSnapshot document = FirestoreSupport.await(
                firestore.collection(COLLECTION).document(id).get());
        return document.exists() ? Optional.of(toMood(document)) : Optional.empty();
    }

    public List<MoodEntry> findByUserId(String userId) {
        QuerySnapshot result = FirestoreSupport.await(
                firestore.collection(COLLECTION)
                        .whereEqualTo("userId", userId)
                        .get());

        return result.getDocuments().stream()
                .map(this::toMood)
                .sorted(Comparator.comparing(MoodEntry::getCreatedAt).reversed())
                .toList();
    }

    public void deleteById(String id) {
        FirestoreSupport.await(
                firestore.collection(COLLECTION).document(id).delete());
    }

    private MoodEntry toMood(DocumentSnapshot document) {
        Long rating = document.getLong("rating");
        return MoodEntry.builder()
                .id(document.getId())
                .userId(document.getString("userId"))
                .rating(rating == null ? 0 : rating.intValue())
                .note(document.getString("note"))
                .createdAt(FirestoreSupport.createdAt(document))
                .build();
    }
}
