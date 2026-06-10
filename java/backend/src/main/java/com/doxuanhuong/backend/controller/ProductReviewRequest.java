package com.doxuanhuong.backend.controller;

import jakarta.validation.constraints.Max;
import jakarta.validation.constraints.Min;
import jakarta.validation.constraints.NotBlank;
import java.util.List;
import java.util.UUID;

public record ProductReviewRequest(
        UUID productId,
        String productName,
        String brand,
        @Min(1) @Max(5) Integer rating,
        @NotBlank String comment,
        String authorName,
        String avatarUrl,
        List<String> photoUrls
) {
}

