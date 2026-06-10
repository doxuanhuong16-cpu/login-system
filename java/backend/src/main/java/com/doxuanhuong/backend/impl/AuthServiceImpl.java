package com.doxuanhuong.backend.impl;

import com.doxuanhuong.backend.controller.AuthResponse;
import com.doxuanhuong.backend.controller.LoginRequest;
import com.doxuanhuong.backend.controller.RegisterRequest;
import com.doxuanhuong.backend.entity.User;
import com.doxuanhuong.backend.jwt.JwtService;
import com.doxuanhuong.backend.repository.UserRepository;
import com.doxuanhuong.backend.service.AuthService;
import lombok.RequiredArgsConstructor;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.stereotype.Service;

@Service
@RequiredArgsConstructor
public class AuthServiceImpl implements AuthService {

    private final UserRepository userRepository;
    private final PasswordEncoder passwordEncoder;
    private final JwtService jwtService;

    @Override
    public AuthResponse register(RegisterRequest request) {
        String email = normalizeEmail(request.getEmail());
        String password = normalizePassword(request.getPassword());

        if (userRepository.findByEmailIgnoreCase(email).isPresent()) {
            throw new RuntimeException("Email da ton tai");
        }

        User user = User.builder()
                .email(email)
                .passwordHash(passwordEncoder.encode(password))
                .firstName(resolveFirstName(request.getFullName()))
                .lastName(resolveLastName(request.getFullName()))
                .active(true)
                .build();

        userRepository.save(user);

        String token = jwtService.generateToken(email);

        return new AuthResponse("Dang ky thanh cong", email, token);
    }

    @Override
    public AuthResponse login(LoginRequest request) {
        String email = normalizeEmail(request.getEmail());
        String password = normalizePassword(request.getPassword());

        User user = userRepository.findByEmailIgnoreCase(email)
                .orElseThrow(() -> new RuntimeException("Email khong ton tai"));

        if (user.getPassword() == null || user.getPassword().isBlank()) {
            throw new RuntimeException("Tai khoan nay dang nhap bang Google/Facebook");
        }

        if (!passwordEncoder.matches(password, user.getPassword())) {
            throw new RuntimeException("Mat khau khong dung");
        }

        String token = jwtService.generateToken(user.getEmail());

        return new AuthResponse("Dang nhap thanh cong", user.getEmail(), token);
    }

    private String normalizeEmail(String email) {
        if (email == null || email.isBlank()) {
            throw new RuntimeException("Email is required");
        }

        return email.trim().toLowerCase();
    }

    private String normalizePassword(String password) {
        if (password == null || password.isBlank()) {
            throw new RuntimeException("Password is required");
        }

        return password;
    }

    private String resolveFirstName(String fullName) {
        if (fullName == null || fullName.isBlank()) {
            return "Staff";
        }

        return fullName.trim().split("\\s+", 2)[0];
    }

    private String resolveLastName(String fullName) {
        if (fullName == null || fullName.isBlank()) {
            return "";
        }

        String[] parts = fullName.trim().split("\\s+", 2);
        return parts.length > 1 ? parts[1] : "";
    }
}

