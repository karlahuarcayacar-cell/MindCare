package pe.mindcare.service;

import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import pe.mindcare.dto.request.UpdateProfileRequest;
import pe.mindcare.dto.response.StatsResponse;
import pe.mindcare.dto.response.TaskResponse;
import pe.mindcare.dto.response.UserResponse;
import pe.mindcare.entity.MoodEntry;
import pe.mindcare.entity.TaskItem;
import pe.mindcare.entity.User;
import pe.mindcare.exception.NotFoundException;
import pe.mindcare.repository.MoodRepository;
import pe.mindcare.repository.NoteRepository;
import pe.mindcare.repository.TaskRepository;
import pe.mindcare.repository.UserRepository;

import java.util.List;

@Service
@RequiredArgsConstructor
public class UserService {

    private final UserRepository userRepository;
    private final MoodRepository moodRepository;
    private final NoteRepository noteRepository;
    private final TaskRepository taskRepository;

    public UserResponse getById(String userId) {
        return UserResponse.from(findUser(userId));
    }

    public UserResponse updateName(String userId, UpdateProfileRequest request) {
        User user = findUser(userId);
        user.setName(request.getName().trim());
        userRepository.save(user);
        return UserResponse.from(user);
    }

    public StatsResponse getStats(String userId) {
        List<MoodEntry> moods = moodRepository.findByUserId(userId);
        List<TaskItem> tasks = taskRepository.findByUserId(userId);

        double average = moods.stream()
                .mapToInt(MoodEntry::getRating)
                .average()
                .orElse(0.0);

        long doneToday = tasks.stream()
                .filter(TaskResponse::isDoneToday)
                .count();

        return StatsResponse.builder()
                .moodCount(moods.size())
                .averageRating(Math.round(average * 10.0) / 10.0)
                .notesCount(noteRepository.findByUserId(userId).size())
                .tasksTotal(tasks.size())
                .tasksDoneToday(doneToday)
                .build();
    }

    private User findUser(String userId) {
        return userRepository.findById(userId)
                .orElseThrow(() -> new NotFoundException("El usuario no existe."));
    }
}
