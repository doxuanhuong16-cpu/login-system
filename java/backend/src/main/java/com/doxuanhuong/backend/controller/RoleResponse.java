package com.doxuanhuong.backend.controller;

import com.doxuanhuong.backend.entity.Role;

public record RoleResponse(
        Integer id,
        String roleName,
        String privileges
) {

    public static RoleResponse from(Role role) {
        return new RoleResponse(
                role.getId(),
                role.getRoleName(),
                role.getPrivileges()
        );
    }
}

