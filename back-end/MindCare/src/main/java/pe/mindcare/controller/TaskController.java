package pe.mindcare.controller;

import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;
import org.springframework.http.HttpStatus;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PatchMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;
import pe.mindcare.dto.request.TaskRequest;
import pe.mindcare.dto.response.TaskResponse;
import pe.mindcare.service.TaskService;

import java.util.List;

@RestController
@RequestMapping("/api/tasks")
@RequiredArgsConstructor
public class TaskController {

    private final TaskService taskService;

    @GetMapping
    public List<TaskResponse> list(@AuthenticationPrincipal String userId) {
        return taskService.findAll(userId);
    }

    @PostMapping
    @ResponseStatus(HttpStatus.CREATED)
    public TaskResponse create(@AuthenticationPrincipal String userId,
                               @Valid @RequestBody TaskRequest request) {
        return taskService.create(userId, request);
    }

    @PutMapping("/{id}")
    public TaskResponse update(@AuthenticationPrincipal String userId,
                               @PathVariable String id,
                               @Valid @RequestBody TaskRequest request) {
        return taskService.update(userId, id, request);
    }

    @PatchMapping("/{id}/toggle")
    public TaskResponse toggle(@AuthenticationPrincipal String userId,
                               @PathVariable String id) {
        return taskService.toggle(userId, id);
    }

    @DeleteMapping("/{id}")
    @ResponseStatus(HttpStatus.NO_CONTENT)
    public void delete(@AuthenticationPrincipal String userId,
                       @PathVariable String id) {
        taskService.delete(userId, id);
    }
}
