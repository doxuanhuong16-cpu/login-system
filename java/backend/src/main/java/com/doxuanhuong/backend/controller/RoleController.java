package com.doxuanhuong.backend.controller;

import com.doxuanhuong.backend.controller.RoleResponse;
import com.doxuanhuong.backend.repository.RoleRepository;
import java.util.Comparator;
import java.util.List;
import lombok.RequiredArgsConstructor;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/roles")
@RequiredArgsConstructor
public class RoleController {

    private final RoleRepository roleRepository;

    @GetMapping
    public List<RoleResponse> findRoles() {
        return roleRepository.findAll().stream()
                .sorted(Comparator.comparing(role -> role.getRoleName().toLowerCase()))
                .map(RoleResponse::from)
                .toList();
    }
}

