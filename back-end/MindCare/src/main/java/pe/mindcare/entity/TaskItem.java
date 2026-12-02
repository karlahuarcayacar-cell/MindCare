package pe.mindcare.entity;

import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Getter;
import lombok.NoArgsConstructor;
import lombok.Setter;

import java.time.Instant;

@Getter
@Setter
@Builder
@NoArgsConstructor
@AllArgsConstructor
public class TaskItem {

    private String id;
    private String userId;
    private String title;
    private Instant lastDone;
    private Instant createdAt;
}
