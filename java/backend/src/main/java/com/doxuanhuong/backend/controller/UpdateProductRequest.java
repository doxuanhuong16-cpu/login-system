package com.doxuanhuong.backend.controller;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import java.math.BigDecimal;
import java.util.List;

public record UpdateProductRequest(
        @NotBlank String productName,
        @NotNull BigDecimal salePrice,
        BigDecimal comparePrice,
        String image,
        String productType,
        String shortDescription,
        String productDescription,
        List<String> tags
) {
}

