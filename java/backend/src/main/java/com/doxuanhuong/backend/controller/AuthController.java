package com.doxuanhuong.backend.controller;

import com.doxuanhuong.backend.controller.AuthResponse;
import com.doxuanhuong.backend.controller.LoginRequest;
import com.doxuanhuong.backend.controller.RegisterRequest;
import com.doxuanhuong.backend.config.SecurityConfig;
import com.doxuanhuong.backend.service.AuthService;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import java.io.IOException;
import lombok.RequiredArgsConstructor;
import org.springframework.web.bind.annotation.*;

@RestController
@RequestMapping("/api/auth")
@RequiredArgsConstructor
public class AuthController {

    private final AuthService authService;

    @PostMapping("/register")
    public AuthResponse register(@RequestBody RegisterRequest request) {
        return authService.register(request);
    }

    @PostMapping("/login")
    public AuthResponse login(@RequestBody LoginRequest request) {
        return authService.login(request);
    }

    @GetMapping("/oauth2/signup/{registrationId}")
    public void signupWithOAuth2(
            @PathVariable String registrationId,
            HttpServletRequest request,
            HttpServletResponse response
    ) throws IOException {
        request.getSession().setAttribute(SecurityConfig.OAUTH2_MODE_SESSION_PREFIX + registrationId, "signup");
        response.sendRedirect("/oauth2/authorization/" + registrationId + "?mode=signup");
    }
}

