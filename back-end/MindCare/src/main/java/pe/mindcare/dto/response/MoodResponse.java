package pe.mindcare.dto.response;

import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Getter;
import pe.mindcare.entity.MoodEntry;

import java.time.Instant;

@Getter
@Builder
@AllArgsConstructor
public class MoodResponse {

    private String id;
    private int rating;
    private String note;
    private Instant createdAt;

    public static MoodResponse from(MoodEntry mood) {
        return MoodResponse.builder()
                .id(mood.getId())
                .rating(mood.getRating())
                .note(mood.getNote())
                .createdAt(mood.getCreatedAt())
                .build();
    }
}
