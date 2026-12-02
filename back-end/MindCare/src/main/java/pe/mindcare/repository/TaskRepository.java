package pe.mindcare.repository;

import com.google.cloud.firestore.DocumentSnapshot;
import com.google.cloud.firestore.Firestore;
import com.google.cloud.firestore.QuerySnapshot;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Repository;
import pe.mindcare.entity.TaskItem;

import java.util.Comparator;
import java.util.HashMap;
import java.util.List;
import java.util.Map;
import java.util.Optional;

@Repository
@RequiredArgsConstructor
public class TaskRepository {

    private static final String COLLECTION = "tasks";

    private final Firestore firestore;

    public TaskItem save(TaskItem task) {
        Map<String, Object> data = new HashMap<>();
        data.put("userId", task.getUserId());
        data.put("title", task.getTitle());
        data.put("lastDone", FirestoreSupport.toDate(task.getLastDone()));
        data.put("createdAt", FirestoreSupport.toDate(task.getCreatedAt()));

        FirestoreSupport.await(
                firestore.collection(COLLECTION).document(task.getId()).set(data));

        return task;
    }

    public Optional<TaskItem> findById(String id) {
        DocumentSnapshot document = FirestoreSupport.await(
                firestore.collection(COLLECTION).document(id).get());
        return document.exists() ? Optional.of(toTask(document)) : Optional.empty();
    }

    public List<TaskItem> findByUserId(String userId) {
        QuerySnapshot result = FirestoreSupport.await(
                firestore.collection(COLLECTION)
                        .whereEqualTo("userId", userId)
                        .get());

        return result.getDocuments().stream()
                .map(this::toTask)
                .sorted(Comparator.comparing(TaskItem::getCreatedAt))
                .toList();
    }

    public void deleteById(String id) {
        FirestoreSupport.await(
                firestore.collection(COLLECTION).document(id).delete());
    }

    private TaskItem toTask(DocumentSnapshot document) {
        return TaskItem.builder()
                .id(document.getId())
                .userId(document.getString("userId"))
                .title(document.getString("title"))
                .lastDone(FirestoreSupport.toInstant(document.getDate("lastDone")))
                .createdAt(FirestoreSupport.createdAt(document))
                .build();
    }
}
