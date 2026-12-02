package pe.mindcare.dto.response;

import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Getter;

@Getter
@Builder
@AllArgsConstructor
public class StatsResponse {

    private long moodCount;
    private double averageRating;
    private long notesCount;
    private long tasksTotal;
    private long tasksDoneToday;
}
