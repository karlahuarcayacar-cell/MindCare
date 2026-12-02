package pe.mindcare.service;

import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import pe.mindcare.dto.request.TaskRequest;
import pe.mindcare.dto.response.TaskResponse;
import pe.mindcare.entity.TaskItem;
import pe.mindcare.exception.NotFoundException;
import pe.mindcare.repository.TaskRepository;

import java.time.Instant;
import java.util.List;
import java.util.UUID;

@Service
@RequiredArgsConstructor
public class TaskService {

    private final TaskRepository taskRepository;

    public List<TaskResponse> findAll(String userId) {
        return taskRepository.findByUserId(userId).stream()
                .map(TaskResponse::from)
                .toList();
    }

    public TaskResponse create(String userId, TaskRequest request) {
        TaskItem task = TaskItem.builder()
                .id(UUID.randomUUID().toString())
                .userId(userId)
                .title(request.getTitle().trim())
                .createdAt(Instant.now())
                .build();

        taskRepository.save(task);
        return TaskResponse.from(task);
    }

    public TaskResponse update(String userId, String taskId, TaskRequest request) {
        TaskItem task = findOwned(userId, taskId);
        task.setTitle(request.getTitle().trim());
        taskRepository.save(task);
        return TaskResponse.from(task);
    }

    public TaskResponse toggle(String userId, String taskId) {
        TaskItem task = findOwned(userId, taskId);
        task.setLastDone(TaskResponse.isDoneToday(task) ? null : Instant.now());
        taskRepository.save(task);
        return TaskResponse.from(task);
    }

    public void delete(String userId, String taskId) {
        TaskItem task = findOwned(userId, taskId);
        taskRepository.deleteById(task.getId());
    }

    private TaskItem findOwned(String userId, String taskId) {
        return taskRepository.findById(taskId)
                .filter(found -> found.getUserId().equals(userId))
                .orElseThrow(() -> new NotFoundException("La tarea no existe."));
    }
}
