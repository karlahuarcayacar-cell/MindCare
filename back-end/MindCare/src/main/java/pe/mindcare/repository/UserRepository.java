package pe.mindcare.repository;

import com.google.cloud.firestore.DocumentSnapshot;
import com.google.cloud.firestore.Firestore;
import com.google.cloud.firestore.QuerySnapshot;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Repository;
import pe.mindcare.entity.User;
import pe.mindcare.enums.Role;

import java.util.HashMap;
import java.util.Locale;
import java.util.Map;
import java.util.Optional;

@Repository
@RequiredArgsConstructor
public class UserRepository {

    private static final String COLLECTION = "users";

    private final Firestore firestore;

    public Optional<User> findById(String id) {
        DocumentSnapshot document = FirestoreSupport.await(
                firestore.collection(COLLECTION).document(id).get());
        return document.exists() ? Optional.of(toUser(document)) : Optional.empty();
    }

    public Optional<User> findByEmail(String email) {
        QuerySnapshot result = FirestoreSupport.await(
                firestore.collection(COLLECTION)
                        .whereEqualTo("email", email.trim().toLowerCase(Locale.ROOT))
                        .limit(1)
                        .get());

        if (result.getDocuments().isEmpty()) {
            return Optional.empty();
        }
        return Optional.of(toUser(result.getDocuments().get(0)));
    }

    public boolean existsByEmail(String email) {
        return findByEmail(email).isPresent();
    }

    public User save(User user) {
        Map<String, Object> data = new HashMap<>();
        data.put("name", user.getName());
        data.put("email", user.getEmail());
        data.put("passwordHash", user.getPasswordHash());
        data.put("role", user.getRole().name());
        data.put("createdAt", FirestoreSupport.toDate(user.getCreatedAt()));

        FirestoreSupport.await(
                firestore.collection(COLLECTION).document(user.getId()).set(data));

        return user;
    }

    private User toUser(DocumentSnapshot document) {
        return User.builder()
                .id(document.getId())
                .name(document.getString("name"))
                .email(document.getString("email"))
                .passwordHash(document.getString("passwordHash"))
                .role(Role.valueOf(document.getString("role")))
                .createdAt(FirestoreSupport.createdAt(document))
                .build();
    }
}
