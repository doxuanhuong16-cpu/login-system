package com.doxuanhuong.backend.controller;

import jakarta.validation.constraints.NotBlank;

public record UpdateProductTagRequest(
        @NotBlank String tag
) {
}

