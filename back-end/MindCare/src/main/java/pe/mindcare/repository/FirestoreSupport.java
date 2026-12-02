package pe.mindcare.repository;

import com.google.api.core.ApiFuture;
import com.google.cloud.firestore.DocumentSnapshot;

import java.time.Instant;
import java.util.Date;
import java.util.concurrent.ExecutionException;

final class FirestoreSupport {

    private FirestoreSupport() {
    }

    static <T> T await(ApiFuture<T> future) {
        try {
            return future.get();
        } catch (InterruptedException exception) {
            Thread.currentThread().interrupt();
            throw new IllegalStateException("La operación con Firestore fue interrumpida.", exception);
        } catch (ExecutionException exception) {
            throw new IllegalStateException("Error al comunicarse con Firestore.", exception.getCause());
        }
    }

    static Date toDate(Instant instant) {
        return instant == null ? null : Date.from(instant);
    }

    static Instant toInstant(Date date) {
        return date == null ? null : date.toInstant();
    }

    static Instant createdAt(DocumentSnapshot document) {
        return toInstant(document.getDate("createdAt"));
    }
}
