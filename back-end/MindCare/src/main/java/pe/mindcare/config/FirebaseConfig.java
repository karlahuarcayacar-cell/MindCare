package pe.mindcare.config;

import com.google.auth.oauth2.GoogleCredentials;
import com.google.firebase.FirebaseApp;
import com.google.firebase.FirebaseOptions;
import com.google.cloud.firestore.Firestore;
import com.google.firebase.cloud.FirestoreClient;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.core.io.ClassPathResource;
import org.springframework.util.StringUtils;

import java.io.IOException;
import java.io.InputStream;
import java.nio.file.Files;
import java.nio.file.Path;

@Configuration
public class FirebaseConfig {

    @Value("${firebase.credentials}")
    private String credentialsLocation;

    @Bean
    public FirebaseApp firebaseApp() {
        if (!FirebaseApp.getApps().isEmpty()) {
            return FirebaseApp.getInstance();
        }
        try (InputStream credentialsStream = openCredentials()) {
            FirebaseOptions options = FirebaseOptions.builder()
                    .setCredentials(GoogleCredentials.fromStream(credentialsStream))
                    .build();
            return FirebaseApp.initializeApp(options);
        } catch (IOException exception) {
            throw new IllegalStateException(
                    "No se pudo inicializar Firebase con " + credentialsLocation
                            + ". Descarga la clave de servicio y colócala en esa ruta.",
                    exception);
        }
    }

    @Bean
    public Firestore firebaseFirestore(FirebaseApp firebaseApp) {
        return FirestoreClient.getFirestore(firebaseApp);
    }

    private InputStream openCredentials() throws IOException {
        if (!StringUtils.hasText(credentialsLocation)) {
            throw new IOException("La propiedad firebase.credentials está vacía.");
        }
        if (credentialsLocation.startsWith("classpath:")) {
            String resourcePath = credentialsLocation.substring("classpath:".length());
            return new ClassPathResource(resourcePath).getInputStream();
        }
        return Files.newInputStream(Path.of(credentialsLocation));
    }
}
