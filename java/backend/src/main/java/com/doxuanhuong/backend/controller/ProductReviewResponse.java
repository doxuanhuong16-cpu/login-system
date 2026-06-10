package com.doxuanhuong.backend.controller;

import com.doxuanhuong.backend.entity.ProductReview;
import java.util.ArrayList;
import java.time.OffsetDateTime;
import java.util.Arrays;
import java.util.List;
import java.util.UUID;
import org.springframework.web.servlet.support.ServletUriComponentsBuilder;

public record ProductReviewResponse(
        UUID id,
        UUID productId,
        UUID userId,
        String authorName,
        String avatarUrl,
        Integer rating,
        String comment,
        OffsetDateTime createdAt,
        List<String> photoUrls,
        Boolean withPhoto,
        Integer helpfulCount
) {

    public static ProductReviewResponse from(ProductReview review) {
        return new ProductReviewResponse(
                review.getId(),
                review.getProduct().getId(),
                review.getUser() == null ? null : review.getUser().getId(),
                review.getAuthorName(),
                resolveImageUrl(review.getAvatarUrl()),
                review.getRating(),
                review.getComment(),
                review.getCreatedAt(),
                splitPhotoUrls(review.getPhotoUrls()).stream()
                        .map(ProductReviewResponse::resolveImageUrl)
                        .toList(),
                review.getWithPhoto(),
                review.getHelpfulCount()
        );
    }

    private static List<String> splitPhotoUrls(String value) {
        if (value == null || value.isBlank()) {
            return List.of();
        }

        String trimmed = value.trim();
        if (trimmed.startsWith("[")) {
            return parseJsonStringArray(trimmed);
        }

        if (trimmed.contains("\n")) {
            return Arrays.stream(trimmed.split("\\R"))
                    .map(String::trim)
                    .filter(part -> !part.isBlank())
                    .toList();
        }

        return Arrays.stream(value.split(","))
                .map(String::trim)
                .filter(part -> !part.isBlank())
                .toList();
    }

    private static List<String> parseJsonStringArray(String value) {
        List<String> result = new ArrayList<>();
        StringBuilder current = new StringBuilder();
        boolean inString = false;
        boolean escaping = false;

        for (int index = 0; index < value.length(); index++) {
            char character = value.charAt(index);
            if (!inString) {
                if (character == '"') {
                    inString = true;
                }
                continue;
            }

            if (escaping) {
                current.append(switch (character) {
                    case 'n' -> '\n';
                    case 'r' -> '\r';
                    case 't' -> '\t';
                    case 'b' -> '\b';
                    case 'f' -> '\f';
                    default -> character;
                });
                escaping = false;
                continue;
            }

            if (character == '\\') {
                escaping = true;
                continue;
            }
            if (character == '"') {
                String item = current.toString().trim();
                if (!item.isBlank()) {
                    result.add(item);
                }
                current.setLength(0);
                inString = false;
                continue;
            }
            current.append(character);
        }

        return result;
    }

    private static String resolveImageUrl(String value) {
        if (value == null || value.isBlank()) {
            return value;
        }
        if (value.startsWith("http://") || value.startsWith("https://") || value.startsWith("data:")) {
            return value;
        }
        if (!value.startsWith("/")) {
            value = "/" + value;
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

