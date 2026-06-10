package com.doxuanhuong.backend.controller;

import jakarta.validation.constraints.NotBlank;

public record UpdateProductTypeRequest(
        @NotBlank String productType
) {
}

