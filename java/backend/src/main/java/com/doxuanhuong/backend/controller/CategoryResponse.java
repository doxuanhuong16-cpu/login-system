package com.doxuanhuong.backend.controller;

import com.doxuanhuong.backend.entity.Category;
import java.util.UUID;
import org.springframework.web.servlet.support.ServletUriComponentsBuilder;

public record CategoryResponse(
        UUID id,
        UUID parentId,
        String categoryName,
        String categoryDescription,
        String icon,
        String image,
        String placeholder,
        Integer sortOrder,
        Boolean active
) {

    public static CategoryResponse from(Category category) {
        UUID parentId = category.getParent() == null ? null : category.getParent().getId();

        return new CategoryResponse(
                category.getId(),
                parentId,
                category.getCategoryName(),
                category.getCategoryDescription(),
                category.getIcon(),
                resolveImageUrl(category.getImage()),
                category.getPlaceholder(),
                category.getSortOrder(),
                category.getActive()
        );
    }

    private static String resolveImageUrl(String value) {
        if (value == null || value.isBlank()) {
            return value;
        }
        if (value.startsWith("http://") || value.startsWith("https://")) {
            return value;
        }
        if (!value.startsWith("/")) {
            return value;
        }

        try {
            return ServletUriComponentsBuilder
                    .fromCurrentContextPath()
                    .path(value)
                    .toUriString();
        } catch (IllegalStateException exception) {
            return value;
        }
    }
}

