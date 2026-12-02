package pe.mindcare.dto.response;

import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Getter;
import pe.mindcare.entity.Note;

import java.time.Instant;

@Getter
@Builder
@AllArgsConstructor
public class NoteResponse {

    private String id;
    private String text;
    private Instant createdAt;
    private Instant updatedAt;

    public static NoteResponse from(Note note) {
        return NoteResponse.builder()
                .id(note.getId())
                .text(note.getText())
                .createdAt(note.getCreatedAt())
                .updatedAt(note.getUpdatedAt())
                .build();
    }
}
