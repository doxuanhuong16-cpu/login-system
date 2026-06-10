package com.doxuanhuong.backend.service;

import com.doxuanhuong.backend.controller.AuthResponse;
import com.doxuanhuong.backend.controller.LoginRequest;
import com.doxuanhuong.backend.controller.RegisterRequest;

public interface AuthService {

    AuthResponse register(RegisterRequest request);

    AuthResponse login(LoginRequest request);
}
