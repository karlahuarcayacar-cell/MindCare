package pe.mindcare.service;

import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import pe.mindcare.dto.request.MoodRequest;
import pe.mindcare.dto.response.MoodResponse;
import pe.mindcare.entity.MoodEntry;
import pe.mindcare.exception.NotFoundException;
import pe.mindcare.repository.MoodRepository;

import java.time.Instant;
import java.util.List;
import java.util.UUID;

@Service
@RequiredArgsConstructor
public class MoodService {

    private final MoodRepository moodRepository;

    public List<MoodResponse> findAll(String userId) {
        return moodRepository.findByUserId(userId).stream()
                .map(MoodResponse::from)
                .toList();
    }

    public MoodResponse create(String userId, MoodRequest request) {
        MoodEntry mood = MoodEntry.builder()
                .id(UUID.randomUUID().toString())
                .userId(userId)
                .rating(request.getRating())
                .note(normalizeNote(request.getNote()))
                .createdAt(Instant.now())
                .build();

        moodRepository.save(mood);
        return MoodResponse.from(mood);
    }

    public void delete(String userId, String moodId) {
        MoodEntry mood = moodRepository.findById(moodId)
                .filter(found -> found.getUserId().equals(userId))
                .orElseThrow(() -> new NotFoundException("El registro de ánimo no existe."));

        moodRepository.deleteById(mood.getId());
    }

    private String normalizeNote(String note) {
        if (note == null) {
            return null;
        }
        String trimmed = note.trim();
        return trimmed.isEmpty() ? null : trimmed;
    }
}
