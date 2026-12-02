package pe.mindcare.dto.response;

import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Getter;
import pe.mindcare.entity.TaskItem;

import java.time.Instant;
import java.time.LocalDate;
import java.time.ZoneId;

@Getter
@Builder
@AllArgsConstructor
public class TaskResponse {

    private static final ZoneId ZONE = ZoneId.of("America/Lima");

    private String id;
    private String title;
    private boolean doneToday;
    private Instant lastDone;
    private Instant createdAt;

    public static TaskResponse from(TaskItem task) {
        return TaskResponse.builder()
                .id(task.getId())
                .title(task.getTitle())
                .doneToday(isDoneToday(task))
                .lastDone(task.getLastDone())
                .createdAt(task.getCreatedAt())
                .build();
    }

    public static boolean isDoneToday(TaskItem task) {
        if (task.getLastDone() == null) {
            return false;
        }
        LocalDate lastDoneDate = task.getLastDone().atZone(ZONE).toLocalDate();
        return lastDoneDate.equals(LocalDate.now(ZONE));
    }
}
