package pe.mindcare.controller;

import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;
import pe.mindcare.dto.request.UpdateProfileRequest;
import pe.mindcare.dto.response.StatsResponse;
import pe.mindcare.dto.response.UserResponse;
import pe.mindcare.service.UserService;

@RestController
@RequestMapping("/api/users")
@RequiredArgsConstructor
public class UserController {

    private final UserService userService;

    @GetMapping("/me")
    public UserResponse me(@AuthenticationPrincipal String userId) {
        return userService.getById(userId);
    }

    @PutMapping("/me")
    public UserResponse update(@AuthenticationPrincipal String userId,
                               @Valid @RequestBody UpdateProfileRequest request) {
        return userService.updateName(userId, request);
    }

    @GetMapping("/me/stats")
    public StatsResponse stats(@AuthenticationPrincipal String userId) {
        return userService.getStats(userId);
    }
}
